import 'dart:async';

import 'package:fieldlog/main.dart';
import 'package:fieldlog/visits.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryStore implements VisitStore {
  final rows = <Map<String, Object>>[];
  @override
  Future<List<Visit>> load() async => rows.map(Visit.read).toList();
  @override
  Future<Visit> insert(Visit v) async {
    rows.add({...v.fields, 'id': rows.length + 1});
    return Visit.read(rows.last);
  }

  @override
  Future<void> acknowledge(int id) async {
    rows[id - 1]['synced'] = 1;
  }
}

Visit draft() => Visit('Market', Outcome.order, 'Two crates', DateTime.now());

void main() {
  testWidgets(
    'offline save survives restart and retry backs off until acknowledged',
    (tester) async {
      final store = MemoryStore();
      final original = VisitLog(store, (_) async => fail('sent while offline'));
      await original.save(draft());
      original.dispose();
      final attempts = <int>[];
      final log = VisitLog(store, (v) async {
        attempts.add(v.id!);
        if (attempts.length < 3) throw Exception('no response');
      });
      addTearDown(log.dispose);
      await log.load();
      expect(log.visits.single.note, 'Two crates');
      log.network(true);
      await tester.pump();
      expect(log.pending, 1);
      await tester.pump(const Duration(seconds: 5));
      expect(attempts, [1, 1]);
      await tester.pump(const Duration(seconds: 9));
      expect(log.pending, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(log.pending, 0);
      expect((await store.load()).single.synced, isTrue);
      await log.sync();
      expect(attempts, [1, 1, 1]);
    },
  );

  testWidgets(
    'save during upload is drained once even with duplicate sync triggers',
    (tester) async {
      final first = Completer<void>();
      final ids = <int>[];
      final log = VisitLog(MemoryStore(), (v) async {
        ids.add(v.id!);
        await first.future;
      });
      addTearDown(log.dispose);
      log.network(true);
      await log.save(draft());
      await log.save(draft());
      await log.sync();
      expect(ids, [1]);
      first.complete();
      await tester.pump();
      await tester.pump(Duration.zero);
      expect(ids, [1, 2]);
      expect(log.pending, 0);
    },
  );

  testWidgets(
    'validate and save a visit offline, hiding yesterday from the list',
    (tester) async {
      final log = VisitLog(MemoryStore(), (_) async {});
      addTearDown(log.dispose);
      final today = DateTime.now();
      await log.save(
        Visit(
          'Yesterday',
          Outcome.closed,
          '',
          today.subtract(const Duration(days: 1)),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Today(log: log, day: today),
        ),
      );
      expect(find.text('Yesterday'), findsNothing);
      await tester.tap(find.text('Log visit'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save visit'));
      await tester.tap(find.text('Save visit'));
      await tester.pumpAndSettle();
      expect(find.text('Choose an outcome'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        '  Hill Store  ',
      );
      await tester.ensureVisible(find.text('Follow up'));
      await tester.tap(find.text('Follow up'));
      await tester.enterText(find.byType(TextFormField).last, 'Call Friday');
      await tester.ensureVisible(find.text('Save visit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save visit'));
      await tester.pumpAndSettle();
      expect(find.text('Hill Store'), findsOneWidget);
      expect(find.text('Call Friday'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('2 pending'), findsOneWidget);
    },
  );
}

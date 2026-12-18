import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/visit_store.dart';
import '../models/visit.dart';

/// Coordinates local saves, queue state and a single upload worker.
class VisitLog extends ChangeNotifier {
  VisitLog(this.store, this.send);
  final VisitStore store;
  final Future<void> Function(Visit) send;
  List<Visit> visits = [];
  bool connected = false,
      simulateFailure = false,
      syncing = false,
      failed = false;
  Timer? _retry;
  int _delay = 5;
  bool _disposed = false;

  /// Include older work even when the list shows only today.
  int get pending => visits.where((v) => !v.synced).length;

  /// Restore the durable queue on launch.
  Future<void> load() async {
    visits = await store.load();
    _changed();
    unawaited(sync());
  }

  /// Wait for local storage, then let sync continue after the form closes.
  Future<void> save(Visit draft) async {
    final saved = await store.insert(draft);
    visits.insert(0, saved);
    _changed();
    unawaited(sync());
  }

  /// A reconnect can bypass the scheduled retry delay.
  void network(bool available) {
    connected = available;
    _changed();
    if (available) unawaited(sync());
  }

  /// Simulate a server outage without changing device settings.
  void toggleFailure() {
    simulateFailure = !simulateFailure;
    _changed();
    unawaited(sync());
  }

  /// Send oldest first. Ignore duplicate triggers while a batch is running.
  Future<void> sync() async {
    if (_disposed || syncing || !connected || pending == 0) return;
    _retry?.cancel();
    syncing = true;
    failed = false;
    _changed();
    // Snapshot so a save during upload cannot invalidate the iterator.
    final batch = visits.where((v) => !v.synced).toList().reversed;
    for (final visit in batch) {
      if (!connected || _disposed) break;
      try {
        if (simulateFailure) throw StateError('Stub unavailable');
        await send(visit).timeout(const Duration(seconds: 10));
        await store.acknowledge(visit.id!);
        visit.synced = true;
        _changed();
      } catch (_) {
        failed = true;
        break;
      }
    }
    syncing = false;
    // Drain new arrivals immediately or back off after an error (5 to 60 seconds).
    if (!_disposed && connected && pending > 0) {
      _retry = Timer(Duration(seconds: failed ? _delay : 0), sync);
      if (failed) _delay = (_delay * 2).clamp(5, 60);
    } else {
      _delay = 5;
    }
    _changed();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    super.dispose();
  }
}

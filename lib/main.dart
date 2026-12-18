import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import 'form.dart';
import 'street.dart';
import 'visits.dart';

const ink = Color(0xff153e36),
    green = Color(0xff006950),
    paper = Color(0xfff7f8f3),
    muted = Color(0xff586b65);
const amber = Color(0xffffc463);

void main() => runApp(const Fieldlog());

class Fieldlog extends StatelessWidget {
  const Fieldlog({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fieldlog',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
      ).copyWith(primary: green, surface: paper, onSurface: ink),
      scaffoldBackgroundColor: paper,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
    ),
    home: const Startup(),
  );
}

class Startup extends StatefulWidget {
  const Startup({super.key});
  @override
  State<Startup> createState() => _StartupState();
}

class _StartupState extends State<Startup> {
  VisitLog? log;
  bool error = false;
  StreamSubscription<List<ConnectivityResult>>? subscription;
  late final AppLifecycleListener lifecycle;
  Timer? clock;
  DateTime day = DateTime.now();

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: refresh);
    clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!DateUtils.isSameDay(day, DateTime.now())) refresh();
    });
    start();
  }

  Future<void> start() async {
    try {
      final store = await LocalStore.open();
      final controller = VisitLog(store, store.sendToStub);
      await controller.load();
      if (!mounted) return;
      setState(() => log = controller);
      subscription = Connectivity().onConnectivityChanged.listen(
        network,
        onError: (_) => controller.network(false),
      );
      refresh();
    } catch (_) {
      if (mounted) setState(() => error = true);
    }
  }

  void network(List<ConnectivityResult> results) {
    log?.network(results.any((r) => r != ConnectivityResult.none));
  }

  Future<void> refresh() async {
    setState(() => day = DateTime.now());
    try {
      network(await Connectivity().checkConnectivity());
    } catch (_) {
      log?.network(false);
    }
  }

  @override
  void dispose() {
    lifecycle.dispose();
    clock?.cancel();
    subscription?.cancel();
    log?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (log != null) return Today(log: log!, day: day);
    return Scaffold(
      body: Center(
        child: error
            ? TextButton(
                onPressed: () {
                  setState(() => error = false);
                  start();
                },
                child: const Text('Could not open visits. Tap to retry.'),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}

class Today extends StatelessWidget {
  const Today({super.key, required this.log, required this.day});
  final VisitLog log;
  final DateTime day;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: log,
    builder: (context, _) {
      final visits = log.visits
          .where((v) => DateUtils.isSameDay(v.time, day))
          .toList();
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    _header(),
                    Expanded(
                      child: CustomScrollView(
                        slivers: [
                          _summary(context, visits.length),
                          if (visits.isEmpty)
                            _empty()
                          else
                            SliverList.builder(
                              itemCount: visits.length,
                              itemBuilder: (_, i) => VisitCard(visits[i]),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => VisitForm(onSave: log.save),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 24),
                        label: const Text('Log visit'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _header() {
    final online = log.connected;
    final status = !online
        ? 'Offline'
        : log.failed
        ? 'Retry sync'
        : log.syncing
        ? 'Syncing'
        : log.pending > 0
        ? 'Sync now'
        : 'Online';
    final pending = log.pending;
    return Row(
      children: [
        const Icon(Icons.pin_drop_rounded, color: green, size: 29),
        const Text(
          'Fieldlog',
          style: TextStyle(
            fontSize: 23,
            letterSpacing: -1,
            fontWeight: FontWeight.w900,
          ),
        ),
        const Spacer(),
        PopupMenuButton<String>(
          tooltip: 'Sync options',
          onSelected: (value) {
            if (value == 'retry') {
              log.sync();
            } else {
              log.toggleFailure();
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'retry',
              enabled: online && pending > 0 && !log.syncing,
              child: const Text('Retry sync'),
            ),
            CheckedPopupMenuItem(
              value: 'fail',
              checked: log.simulateFailure,
              child: const Text('Simulate sync failure'),
            ),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: online && !log.failed
                  ? const Color(0xffdfeee5)
                  : const Color(0xffffebcb),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                Icon(
                  online ? Icons.cloud_outlined : Icons.cloud_off_outlined,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  status,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const Icon(Icons.expand_more, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _summary(BuildContext context, int count) {
    final online = log.connected;
    final pending = log.pending;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              MaterialLocalizations.of(context).formatFullDate(day),
              style: const TextStyle(color: muted, fontSize: 15),
            ),
            const Text(
              "Today's visits",
              style: TextStyle(
                fontSize: 34,
                letterSpacing: -1.4,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            _banner(count, pending),
            if (log.simulateFailure || (!online && pending > 0) || log.failed)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  log.simulateFailure
                      ? 'Sync failure simulation is on. Visits stay on this phone.'
                      : !online
                      ? 'Saved on this phone. Sync resumes when you reconnect.'
                      : 'Saved on this phone. Retrying automatically.',
                  style: const TextStyle(color: muted),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _banner(int count, int pending) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: ink,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Stack(
      children: [
        const Positioned(
          right: 0,
          bottom: 0,
          width: 172,
          height: 135,
          child: CustomPaint(painter: Street()),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 8, 19),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count',
                style: const TextStyle(
                  fontSize: 44,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                count == 1 ? 'Visit logged' : 'Visits logged',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Icon(
                    pending > 0 ? Icons.schedule : Icons.check_circle_outline,
                    size: 17,
                    color: pending > 0 ? amber : const Color(0xffa3e6c4),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      pending > 0
                          ? '$pending pending'
                          : count == 0
                          ? 'Ready offline'
                          : 'All synced',
                      style: TextStyle(
                        color: pending > 0 ? amber : const Color(0xffa3e6c4),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _empty() => const SliverFillRemaining(
    hasScrollBody: false,
    child: Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: Color(0xffe1eee4),
              child: Icon(Icons.storefront_outlined, size: 32, color: green),
            ),
            SizedBox(height: 15),
            Text(
              'No visits yet',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 6),
            Text(
              'Log your first shop visit below.\nYou can save it even without signal.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 15, height: 1.5),
            ),
          ],
        ),
      ),
    ),
  );
}

class VisitCard extends StatelessWidget {
  const VisitCard(this.visit, {super.key});
  final Visit visit;
  @override
  Widget build(BuildContext context) {
    final done = visit.synced;
    final color = done ? green : const Color(0xff945400);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffdfe6df)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  visit.shop,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 19,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                TimeOfDay.fromDateTime(visit.time).format(context),
                style: const TextStyle(color: muted),
              ),
            ],
          ),
          if (visit.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                visit.note,
                style: const TextStyle(color: muted, fontSize: 15),
              ),
            ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(outcomeIcon(visit.outcome), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    visit.outcome.label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    done ? Icons.cloud_done_outlined : Icons.schedule,
                    size: 17,
                    color: color,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    done ? 'Synced' : 'Pending',
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

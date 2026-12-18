import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../controllers/visit_log.dart';
import '../data/visit_store.dart';
import 'today_screen.dart';

/// Own the visit log and device listeners for the app's lifetime.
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
    // Update the local date when the app stays open across midnight.
    clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!DateUtils.isSameDay(day, DateTime.now())) refresh();
    });
    start();
  }

  /// Restore saved visits before listening for network changes.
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

  /// Recheck on resume because network events may be missed in the background.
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
    // Stop callbacks before disposing the controller they use.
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

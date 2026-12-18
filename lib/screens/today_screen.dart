import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../controllers/visit_log.dart';
import '../widgets/street.dart';
import '../widgets/visit_card.dart';
import 'visit_form.dart';

/// Rebuild the local day's visit list whenever storage or sync status changes.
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

  /// The status chip also opens retry and outage simulation controls.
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

  /// Keep the daily count separate from pending uploads across all dates.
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

  /// Summarize the queue beside the shop illustration.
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

  /// Explain offline saving before the first visit.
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

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/visit.dart';
import 'outcome_icon.dart';
import 'shop_photo.dart';

/// Display one visit, including its local time and individual sync state.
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
          if (visit.readPhoto != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: ShopPhoto(
                key: ValueKey(visit.id),
                readPhoto: visit.readPhoto!,
              ),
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
          // Keep the outcome and upload state separate, wrapping on narrow screens.
          Wrap(
            spacing: 12,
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

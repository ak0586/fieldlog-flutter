import 'package:flutter/material.dart';

import '../models/visit.dart';

/// Use the same symbol on the form and the saved card.
IconData outcomeIcon(Outcome value) => switch (value) {
  Outcome.order => Icons.shopping_bag_outlined,
  Outcome.followUp => Icons.event_repeat_outlined,
  Outcome.declined => Icons.remove_circle_outline,
  Outcome.closed => Icons.lock_outline_rounded,
};

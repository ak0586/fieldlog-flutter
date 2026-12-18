import 'package:flutter/material.dart';

import '../models/visit.dart';
import 'outcome_icon.dart';

/// Require a deliberate choice, switching to one column for larger text.
class OutcomeField extends StatelessWidget {
  const OutcomeField({
    super.key,
    required this.saving,
    required this.onChanged,
  });
  final bool saving;
  final ValueChanged<Outcome> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FormField<Outcome>(
      validator: (v) => v == null ? 'Choose an outcome' : null,
      builder: (field) => LayoutBuilder(
        builder: (context, box) {
          final single =
              box.maxWidth < 310 ||
              MediaQuery.textScalerOf(context).scale(14) > 16;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final item in Outcome.values)
                SizedBox(
                  width: single ? box.maxWidth : (box.maxWidth - 10) / 2,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 16,
                      ),
                      backgroundColor: field.value == item
                          ? colors.primary
                          : Colors.white,
                      foregroundColor: field.value == item
                          ? Colors.white
                          : colors.onSurface,
                      side: BorderSide(
                        color: field.value == item
                            ? colors.primary
                            : const Color(0xffccd8d0),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: saving
                        ? null
                        : () {
                            FocusScope.of(context).unfocus();
                            field.didChange(item);
                            onChanged(item);
                          },
                    icon: Icon(
                      field.value == item
                          ? Icons.check_rounded
                          : outcomeIcon(item),
                      size: 19,
                    ),
                    label: Text(item.label),
                  ),
                ),
              if (field.hasError)
                Text(field.errorText!, style: TextStyle(color: colors.error)),
            ],
          );
        },
      ),
    );
  }
}

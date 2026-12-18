import 'package:flutter/material.dart';
import 'visits.dart';

IconData outcomeIcon(Outcome value) => switch (value) {
  Outcome.order => Icons.shopping_bag_outlined,
  Outcome.followUp => Icons.event_repeat_outlined,
  Outcome.declined => Icons.remove_circle_outline,
  Outcome.closed => Icons.lock_outline_rounded,
};

class VisitForm extends StatefulWidget {
  const VisitForm({super.key, required this.onSave});
  final Future<void> Function(Visit) onSave;
  @override
  State<VisitForm> createState() => _VisitFormState();
}

class _VisitFormState extends State<VisitForm> {
  final form = GlobalKey<FormState>();
  final shop = TextEditingController(), note = TextEditingController();
  bool saving = false;
  Outcome? outcome;

  @override
  void dispose() {
    shop.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await widget.onSave(
        Visit(shop.text.trim(), outcome!, note.text.trim(), DateTime.now()),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save on this phone. Check storage and try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const edge = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(14)),
      borderSide: BorderSide(color: Color(0xffccd8d0)),
    );
    InputDecoration decoration(String hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: edge,
      enabledBorder: edge,
    );
    const label = TextStyle(fontSize: 16, fontWeight: FontWeight.bold);
    return PopScope(
      canPop: !saving,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Log visit',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Form(
                key: form,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text('Shop name', style: label),
                    const SizedBox(height: 9),
                    TextFormField(
                      controller: shop,
                      enabled: !saving,
                      textCapitalization: TextCapitalization.words,
                      decoration: decoration('Enter shop name'),
                      validator: (s) =>
                          s!.trim().isEmpty ? 'Enter the shop name' : null,
                    ),
                    const SizedBox(height: 24),
                    const Text('Outcome', style: label),
                    const SizedBox(height: 9),
                    FormField<Outcome>(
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
                                  width: single
                                      ? box.maxWidth
                                      : (box.maxWidth - 10) / 2,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 16,
                                      ),
                                      backgroundColor: outcome == item
                                          ? colors.primary
                                          : Colors.white,
                                      foregroundColor: outcome == item
                                          ? Colors.white
                                          : colors.onSurface,
                                      side: BorderSide(
                                        color: outcome == item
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
                                            setState(() => outcome = item);
                                          },
                                    icon: Icon(
                                      outcome == item
                                          ? Icons.check_rounded
                                          : outcomeIcon(item),
                                      size: 19,
                                    ),
                                    label: Text(item.label),
                                  ),
                                ),
                              if (field.hasError)
                                Text(
                                  field.errorText!,
                                  style: TextStyle(color: colors.error),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('Note (optional)', style: label),
                    const SizedBox(height: 9),
                    TextFormField(
                      controller: note,
                      enabled: !saving,
                      decoration: decoration('What happened at the shop?'),
                      minLines: 4,
                      maxLines: 8,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const SizedBox(height: 26),
                    FilledButton(
                      onPressed: saving ? null : save,
                      child: Text(saving ? 'Saving…' : 'Save visit'),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Saves on this phone first, even offline.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

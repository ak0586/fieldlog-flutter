import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/visit.dart';
import '../services/photo_picker.dart';
import '../widgets/outcome_field.dart';
import '../widgets/shop_photo.dart';

/// Collect a visit locally. The caller owns persistence and sync.
class VisitForm extends StatefulWidget {
  const VisitForm({
    super.key,
    required this.onSave,
    this.pickPhoto = pickShopPhoto,
  });
  final Future<Uint8List?> Function(ImageSource) pickPhoto;
  final Future<void> Function(Visit) onSave;
  @override
  State<VisitForm> createState() => _VisitFormState();
}

class _VisitFormState extends State<VisitForm> {
  final form = GlobalKey<FormState>();
  final shop = TextEditingController(), note = TextEditingController();
  bool saving = false;
  Outcome? outcome;
  Uint8List? photo;
  bool picking = false;

  /// A cancelled or failed picker leaves the existing photo and text intact.
  Future<void> choosePhoto(ImageSource source) async {
    FocusScope.of(context).unfocus();
    setState(() => picking = true);
    try {
      final result = await widget.pickPhoto(source);
      if (mounted && result != null) setState(() => photo = result);
    } catch (error) {
      if (!mounted) return;
      final message = error is FormatException
          ? error.message
          : 'Could not open the photo. Check permissions or try another image.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  /// Let agents attach one optional shop front, replace it or remove it.
  Widget photoField() {
    final busy = picking || saving;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Shop front (optional)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        if (photo != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: PhotoPreview(bytes: photo!),
          ),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: busy ? null : () => choosePhoto(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Camera'),
            ),
            TextButton.icon(
              onPressed: busy ? null : () => choosePhoto(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Gallery'),
            ),
            if (photo != null)
              IconButton(
                tooltip: 'Remove photo',
                onPressed: busy ? null : () => setState(() => photo = null),
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
        if (picking) const LinearProgressIndicator(),
      ],
    );
  }

  @override
  void dispose() {
    shop.dispose();
    note.dispose();
    super.dispose();
  }

  /// Prevent double saves and only close after SQLite commits successfully.
  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final selected = photo;
      await widget.onSave(
        Visit(
          shop.text.trim(),
          outcome!,
          note.text.trim(),
          DateTime.now(),
          readPhoto: selected == null ? null : () async => selected,
        ),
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
                // Keep all validators mounted even when the keyboard or photo pushes fields offscreen.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Reject blank names before constructing a visit.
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
                      OutcomeField(
                        saving: saving,
                        onChanged: (value) => outcome = value,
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
                      const SizedBox(height: 20),
                      photoField(),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: saving || picking ? null : save,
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
      ),
    );
  }
}

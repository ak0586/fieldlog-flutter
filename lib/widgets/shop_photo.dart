import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/visit.dart';

/// Keep a single SQLite read alive across sync updates for this card.
class ShopPhoto extends StatefulWidget {
  const ShopPhoto({super.key, required this.readPhoto});
  final ReadPhoto readPhoto;

  @override
  State<ShopPhoto> createState() => _ShopPhotoState();
}

class _ShopPhotoState extends State<ShopPhoto> {
  late final Future<Uint8List> bytes = widget.readPhoto();

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: bytes,
    builder: (context, result) {
      if (result.hasError) return const Text('Photo unavailable');
      if (!result.hasData) return const LinearProgressIndicator();
      return PhotoPreview(bytes: result.requireData);
    },
  );
}

/// Reuse the same thumbnail and zoomable viewer before and after saving.
class PhotoPreview extends StatelessWidget {
  const PhotoPreview({super.key, required this.bytes});
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain)),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton.filled(
                tooltip: 'Close photo',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.memory(
        bytes,
        width: double.infinity,
        height: 140,
        fit: BoxFit.cover,
        semanticLabel: 'View shop front photo',
        cacheWidth: 640,
        errorBuilder: (_, _, _) => const Text('Photo unavailable'),
      ),
    ),
  );
}

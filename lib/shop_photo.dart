import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'visit_controller.dart';

// Leave headroom for Android's SQLite cursor window even for high-detail scenes.
Future<Uint8List> readPhoto(XFile file) async {
  if (await file.length() > 1500000) throw const FormatException('Photo too large');
  final bytes = await file.readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: 96);
  try {
    final frame = await codec.getNextFrame();
    frame.image.dispose();
  } finally {
    codec.dispose();
  }
  return bytes;
}

class PhotoEditor extends StatelessWidget {
  const PhotoEditor({super.key, required this.bytes, required this.pick, required this.remove});
  final Uint8List? bytes;
  final ValueChanged<ImageSource> pick;
  final VoidCallback remove;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (bytes != null) ...[PhotoPreview(bytes: bytes!), const SizedBox(height: 8)],
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: c.primaryContainer,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              onPressed: () => pick(ImageSource.camera),
              icon: const Icon(LucideIcons.camera, size: 20),
              label: Text(bytes == null ? 'Take photo' : 'Retake'),
            ),
            TextButton.icon(
              onPressed: () => pick(ImageSource.gallery),
              icon: const Icon(LucideIcons.images, size: 19),
              label: const Text('Gallery'),
            ),
            if (bytes != null)
              IconButton(
                tooltip: 'Remove photo',
                icon: Icon(LucideIcons.trash2, color: c.error, size: 20),
                onPressed: remove,
              ),
          ],
        ),
      ],
    );
  }
}

class SavedPhoto extends StatefulWidget {
  const SavedPhoto(this.id, {super.key});
  final String id;
  @override
  State<SavedPhoto> createState() => _SavedPhotoState();
}

class _SavedPhotoState extends State<SavedPhoto> {
  late final photo = Get.find<VisitController>().store.photo(widget.id);
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: photo,
    builder: (context, snapshot) {
      if (snapshot.hasData) return PhotoPreview(bytes: snapshot.data!);
      return SizedBox(
        height: 164,
        child: Center(
          child: snapshot.connectionState == ConnectionState.done
              ? const Text('Photo unavailable')
              : const SizedBox.shrink(),
        ),
      );
    },
  );
}

class PhotoPreview extends StatelessWidget {
  const PhotoPreview({super.key, required this.bytes});
  final Uint8List bytes;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'View shop front photo',
      child: InkWell(
        borderRadius: corners,
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => Dialog.fullscreen(
            backgroundColor: c.surface,
            child: SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: CloseButton(onPressed: () => Navigator.pop(context)),
                  ),
                  Expanded(
                    child: InteractiveViewer(maxScale: 5, child: Center(child: Image.memory(bytes))),
                  ),
                ],
              ),
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: corners,
          child: Image.memory(
            bytes,
            width: double.infinity,
            height: 164,
            fit: BoxFit.cover,
            cacheWidth: 900,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const Text('Photo unavailable'),
          ),
        ),
      ),
    );
  }
}

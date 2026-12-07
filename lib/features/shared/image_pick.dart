import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import '../../core/widgets.dart';

/// Picks and compresses a photo (max 1280 px, quality 80).
Future<Uint8List?> pickImage(BuildContext context, ImageSource source) async {
  try {
    final x = await ImagePicker().pickImage(source: source, imageQuality: 80, maxWidth: 1280, maxHeight: 1280);
    return await x?.readAsBytes();
  } catch (e) {
    if (context.mounted) toast(context, errText(e), error: true);
    return null;
  }
}

/// Preview box with gallery and camera buttons.
class ImagePickField extends StatelessWidget {
  const ImagePickField({super.key, required this.bytes, this.url, required this.onPicked});
  final Uint8List? bytes;
  final String? url;
  final ValueChanged<Uint8List> onPicked;

  Future<void> _pick(BuildContext context, ImageSource s) async {
    final b = await pickImage(context, s);
    if (b != null) onPicked(b);
  }

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(foregroundColor: AppColors.orange, minimumSize: const Size(0, 44));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AspectRatio(
        aspectRatio: 16 / 9,
        child: bytes != null
            ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(bytes!, fit: BoxFit.cover))
            : NetImage(url, radius: 12, icon: Icons.add_photo_alternate_outlined),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
        OutlinedButton.icon(
          style: style,
          onPressed: () => _pick(context, ImageSource.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          label: Text('Choose from gallery'.tr),
        ),
        OutlinedButton.icon(
          style: style,
          onPressed: () => _pick(context, ImageSource.camera),
          icon: const Icon(Icons.camera_alt_outlined),
          label: Text('Open camera'.tr),
        ),
      ]),
    ]);
  }
}

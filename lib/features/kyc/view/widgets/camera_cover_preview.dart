import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

/// The camera, cropped to fill its box. CameraPreview on its own keeps the
/// sensor's shape (usually 4:3) and leaves bars at the sides.
class CameraCoverPreview extends StatelessWidget {
  const CameraCoverPreview(this.controller, {super.key});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    // Reported landscape (width > height), so swapped for a portrait phone.
    final size = controller.value.previewSize ?? const Size(4, 3);
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.height,
          height: size.width,
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}

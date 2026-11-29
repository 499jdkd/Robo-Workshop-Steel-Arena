import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flet_rive/src/robot/game_motion.dart';
import 'package:flet_rive/src/robot/cobra_motion.dart';
import 'package:flet_rive/src/robot/cobra_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'collection portrait is rendered from the current live Cobra model',
    () async {
      final recorder = ui.PictureRecorder(), canvas = Canvas(recorder);
      final bounds = const Rect.fromLTWH(0, 0, 512, 512);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bounds, const Radius.circular(42)),
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(.1, -.2),
            radius: .9,
            colors: [Color(0xFF285650), Color(0xFF101D32)],
          ).createShader(bounds),
      );
      canvas.drawOval(
        const Rect.fromLTWH(60, 428, 382, 33),
        Paint()..color = const Color(0x408FFFD2),
      );
      final pose = GamePose(0);
      applyCobraPose(pose, 'idle', 0);
      final rig = sampleCobraRig(
        pose,
        const Offset(215, 300),
        const Offset(700, 220),
        1.08,
        1,
      );
      drawCobraBody(canvas, rig, pose, behind: true);
      drawCobraBody(canvas, rig, pose, behind: false);
      drawCobraHead(canvas, rig, pose);
      final picture = recorder.endRecording(),
          rendered = await picture.toImage(512, 512);
      final file = File('../../src/assets/art/portraits/cobra.png');
      if (const bool.fromEnvironment('EXPORT_COBRA_PORTRAIT')) {
        file.writeAsBytesSync(
          (await rendered.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List(),
        );
      }
      expect(
        file.existsSync(),
        true,
        reason: 'Export the portrait after changing the live model',
      );
      final codec = await ui.instantiateImageCodec(file.readAsBytesSync()),
          saved = (await codec.getNextFrame()).image;
      expect((saved.width, saved.height), (512, 512));
      expect(
        (await saved.toByteData())!.buffer.asUint8List(),
        (await rendered.toByteData())!.buffer.asUint8List(),
        reason: 'Collection must show the actual current robot',
      );
      saved.dispose();
      codec.dispose();
      rendered.dispose();
      picture.dispose();
    },
  );
}

import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flet_rive/src/robot/game_motion.dart';
import 'package:flet_rive/src/robot/octopus_motion.dart';
import 'package:flet_rive/src/robot/octopus_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Octopus portrait is exported from its live eight-arm mechanical model',
    () async {
      final recorder = ui.PictureRecorder(), c = Canvas(recorder);
      const bounds = Rect.fromLTWH(0, 0, 512, 512);
      c.drawRRect(
        RRect.fromRectAndRadius(bounds, const Radius.circular(42)),
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0, -.25),
            radius: .9,
            colors: [Color(0xFF353453), Color(0xFF0C182C)],
          ).createShader(bounds),
      );
      final pose = GamePose(0);
      applyOctopusPose(pose, 'idle', 0);
      final unitRig = sampleOctopusRig(
        pose,
        Offset.zero,
        const Offset(800, 0),
        1,
        1,
      );
      final b = unitRig.visualBounds;
      final factor = (460 / b.width).clamp(.1, 440 / b.height);
      final origin = const Offset(256, 270) - b.center * factor;
      final rig = sampleOctopusRig(
        pose,
        origin,
        const Offset(800, 280),
        factor,
        1,
      );
      expect(rig.visualBounds.left, greaterThanOrEqualTo(25));
      expect(rig.visualBounds.right, lessThanOrEqualTo(487));
      drawOctopusArms(c, rig, pose, behind: true);
      drawOctopusBody(c, rig, pose);
      drawOctopusArms(c, rig, pose, behind: false);
      final picture = recorder.endRecording(),
          image = await picture.toImage(512, 512);
      final file = File('../../src/assets/art/portraits/octopus.png');
      if (const bool.fromEnvironment('EXPORT_OCTOPUS_PORTRAIT')) {
        file.writeAsBytesSync(
          (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List(),
        );
      }
      expect(file.existsSync(), true);
      final codec = await ui.instantiateImageCodec(file.readAsBytesSync()),
          saved = (await codec.getNextFrame()).image;
      expect((saved.width, saved.height), (512, 512));
      expect(
        (await saved.toByteData())!.buffer.asUint8List(),
        (await image.toByteData())!.buffer.asUint8List(),
      );
      expect(rig.arms.length, 8);
      expect(octopusModelCacheStats['parts'], 9);
      expect(
        octopusModelCacheStats['rasterBytes'],
        lessThan(octopusModelCacheStats['budgetBytes']!),
      );
      image.dispose();
      saved.dispose();
      codec.dispose();
      picture.dispose();
    },
  );
}

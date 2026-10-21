import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/aquascape/creatures/creature_registry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Individual Creature Kinematics & Rendering Tests', () {
    test('All registered creature definitions have valid metadata and unique IDs', () {
      final defs = CreatureRegistry.getAllDefs();
      expect(defs.isNotEmpty, isTrue);

      final seenIds = <String>{};
      for (final def in defs) {
        final item = def.item;
        expect(item.id.isNotEmpty, isTrue);
        expect(item.name.isNotEmpty, isTrue);
        expect(item.swimSpeed, greaterThanOrEqualTo(0.0));
        expect(seenIds.contains(item.id), isFalse, reason: 'Duplicate ID: ${item.id}');
        seenIds.add(item.id);
      }
    });

    test('All registered creatures compute speed safely across animation cycles', () {
      final defs = CreatureRegistry.getAllDefs();
      for (final def in defs) {
        for (double t = 0.0; t <= 10.0; t += 0.5) {
          final speed = def.computeSpeed(def.item.swimSpeed, t);
          expect(speed.isNaN, isFalse);
          expect(speed.isInfinite, isFalse);
          expect(speed, greaterThanOrEqualTo(0.0));
        }
      }
    });

    test('All registered creatures paint on Canvas without exceptions across directions', () {
      final defs = CreatureRegistry.getAllDefs();
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(120, 90);

      for (final def in defs) {
        // Test right-facing day
        def.paint(canvas, size, 1.25, isFacingLeft: false, isNightOrDeep: false);
        // Test left-facing night
        def.paint(canvas, size, 3.75, isFacingLeft: true, isNightOrDeep: true);
      }

      final picture = recorder.endRecording();
      expect(picture, isNotNull);
    });
  });
}

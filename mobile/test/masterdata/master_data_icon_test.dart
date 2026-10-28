import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/institution_model.dart';
import 'package:peggy/presentation/widgets/master_data_icon.dart';

const svg =
    '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">'
    '<g fill="none" stroke="currentColor" stroke-width="1" transform="matrix(0.5 0 0 0.5 0 0)">'
    '<path d="M1 1 L20 1 H22 V20 C20 22 18 22 16 20 S12 18 10 20 Q8 22 6 20 T2 18 A2 2 0 0 1 1 16 Z"></path>'
    '<rect x="2" y="2" width="8" height="8" rx="1"></rect>'
    '<circle cx="16" cy="8" r="3"></circle><ellipse cx="8" cy="16" rx="4" ry="2"></ellipse>'
    '<line x1="1" y1="1" x2="20" y2="20"></line>'
    '<polygon points="1 1 2 1 2 2"></polygon><polyline points="2 2 3 3"></polyline>'
    '</g></svg>';

void main() {
  test(
    'canonical SVG compiles to a nonempty 24px raster in the mobile renderer',
    () async {
      final picture = await vg.loadPicture(const SvgStringLoader(svg), null);
      final image = await picture.picture.toImage(24, 24);
      try {
        final pixels = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        expect(pixels, isNotNull);
        expect(
          List.generate(
            24 * 24,
            (index) => pixels!.getUint8(index * 4 + 3),
          ).any((alpha) => alpha > 0),
          isTrue,
        );
      } finally {
        image.dispose();
        picture.picture.dispose();
      }
    },
  );

  test('API icons survive model decode and category copy/JSON roundtrip', () {
    final category = Category.fromJson({'name': 'Food', 'svgPath': svg});
    expect(category.svgPath, svg);
    expect(category.copyWith(label: 'Lunch').svgPath, svg);
    expect(Category.fromJson(category.toJson()).svgPath, svg);
    expect(Category.fromJson({'name': 'Food', 'svg_path': svg}).svgPath, svg);
    expect(
      InstitutionModel.fromJson({
        'id': 1,
        'name': 'Bank',
        'iconLogo': svg,
      }).iconLogo,
      svg,
    );
  });

  testWidgets(
    'canonical static SVG profile compiles and paints with Flutter renderer',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MasterDataIcon(
              source: svg,
              size: 24,
              color: Colors.blue,
              fallback: Icon(Icons.error),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.byIcon(Icons.error), findsNothing);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(SvgPicture)), const Size(24, 24));
    },
  );

  testWidgets(
    'category icons use SVG while legacy categories keep Material fallback',
    (tester) async {
      final category = Category.fromJson({'name': 'Food', 'svgPath': svg});
      await tester.pumpWidget(
        MaterialApp(
          home: Row(
            children: [
              CategoryIcon(category: category),
              CategoryIcon(
                category: CategoryManager.getCategoryById('transport'),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.byType(Icon), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('unsupported or broken data uses explicit fallback', (
    tester,
  ) async {
    for (final source in [
      'javascript:invalid',
      'data:image/png;base64,invalid',
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: MasterDataIcon(
            source: source,
            fallback: const Icon(Icons.image_not_supported),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.image_not_supported), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}

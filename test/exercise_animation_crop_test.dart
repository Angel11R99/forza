import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forza/app/localization/generated/app_localizations.dart';
import 'package:forza/app/theme/app_theme.dart';
import 'package:forza/domain/models/exercise.dart';
import 'package:forza/ui/features/exercises/widgets/exercise_animation.dart';

void main() {
  test('known stray edge marks are removed from imported exercise frames', () {
    final dumbbellPress = File('assets/exercise_animations/1700_frame-00.svg')
        .readAsStringSync();
    final standingShoulderPress = File(
      'assets/exercise_animations/0426_frame-00.svg',
    ).readAsStringSync();

    expect(dumbbellPress, isNot(contains('M3370 50')));
    expect(standingShoulderPress, isNot(contains('M2367 43')));
  });

  testWidgets('SVG exercise frames stay inside evenly padded bounds', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;

    final animation = ExerciseAnimation(
      frames: const ['assets/exercise_animations/0002_frame-00.svg'],
      sequence: const [0],
      frameDuration: const Duration(milliseconds: 180),
    );

    for (final size in [
      const Size(320, 190),
      const Size(68, 68),
      const Size(220, 220),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: MediaQuery(
            data: MediaQueryData(size: size, disableAnimations: true),
            child: Scaffold(
              body: Center(
                child: SizedBox.fromSize(
                  size: size,
                  child: ExerciseAnimationView(
                    exerciseId: '0002',
                    animation: animation,
                    label: 'Ejercicio',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final svgFinder = find.byType(SvgPicture);
      expect(svgFinder, findsOneWidget);
      final picture = tester.widget<SvgPicture>(svgFinder);
      expect(picture.fit, BoxFit.contain);
      expect(picture.allowDrawingOutsideViewBox, isFalse);
      expect(picture.clipBehavior, Clip.hardEdge);

      final surfaceFinder = find.ancestor(
        of: svgFinder,
        matching: find.byType(DecoratedBox),
      );
      final surfaceRect = tester.getRect(surfaceFinder.first);
      final pictureRect = tester.getRect(svgFinder);
      expect(pictureRect.width, lessThan(surfaceRect.width));
      expect(pictureRect.height, lessThan(surfaceRect.height));
      final topInset = pictureRect.top - surfaceRect.top;
      final bottomInset = surfaceRect.bottom - pictureRect.bottom;
      expect(bottomInset, closeTo(topInset, 1));
      expect(tester.takeException(), isNull);
    }
  });
}

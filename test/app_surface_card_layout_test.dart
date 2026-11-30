import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forza/app/theme/app_theme.dart';
import 'package:forza/ui/core/widgets/app_surface_card.dart';

void main() {
  testWidgets('expanded surface cards fill a vertical list constraint', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  AppSurfaceCard(expand: true, child: Text('Short')),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(AppSurfaceCard)).width, 320);
  });

  testWidgets('compact surface cards keep their natural width by default', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [AppSurfaceCard(child: Text('Short'))],
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(AppSurfaceCard)).width, lessThan(320));
  });
}

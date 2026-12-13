import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:virgo_fitness_and_diet_tracker/core/widgets/theme_reveal_overlay.dart';

void main() {
  testWidgets(
    'ThemeRevealOverlay supports unlimited repeated theme toggles without stalling',
    (tester) async {
      final isDarkNotifier = ValueNotifier<bool>(true);

      await tester.pumpWidget(
        ValueListenableBuilder<bool>(
          valueListenable: isDarkNotifier,
          builder: (context, isDark, _) {
            return MaterialApp(
              theme: ThemeData.light(),
              darkTheme: ThemeData.dark(),
              themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
              themeAnimationDuration: Duration.zero,
              builder: (context, child) {
                return ThemeRevealOverlay(
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: Scaffold(
                body: Builder(
                  builder: (buttonContext) {
                    return Center(
                      child: ElevatedButton(
                        onPressed: () {
                          final box =
                              buttonContext.findRenderObject() as RenderBox;
                          final origin = box.localToGlobal(
                            box.size.center(Offset.zero),
                          );
                          ThemeRevealOverlay.maybeOf(buttonContext)
                              ?.triggerReveal(
                            origin: origin,
                            onSwitchTheme: () {
                              isDarkNotifier.value = !isDarkNotifier.value;
                            },
                          );
                        },
                        child: Text(isDark ? 'Dark' : 'Light'),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      );

      expect(find.text('Dark'), findsOneWidget);

      // Toggle repeatedly 4 times (Dark -> Light -> Dark -> Light -> Dark).
      for (final expectedLabel in <String>['Light', 'Dark', 'Light', 'Dark']) {
        await tester.tap(find.byType(ElevatedButton));
        await tester.pumpAndSettle();
        expect(find.text(expectedLabel), findsOneWidget);
      }
    },
  );
}

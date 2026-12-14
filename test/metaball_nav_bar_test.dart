import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:virgo_fitness_and_diet_tracker/core/theme/app_theme.dart';
import 'package:virgo_fitness_and_diet_tracker/core/widgets/metaball_nav_bar.dart';

void main() {
  const testItems = <MetaballNavItem>[
    MetaballNavItem(
      label: 'Today',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
    ),
    MetaballNavItem(
      label: 'Meals',
      icon: Icons.restaurant_menu_outlined,
      selectedIcon: Icons.restaurant_menu,
    ),
    MetaballNavItem(
      label: 'Train',
      icon: Icons.fitness_center_outlined,
      selectedIcon: Icons.fitness_center,
    ),
    MetaballNavItem(
      label: 'Stats',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights,
    ),
    MetaballNavItem(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
    ),
  ];

  Widget buildHarness({
    required int activeIndex,
    required ValueChanged<int> onTabSelected,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: const SizedBox.expand(),
        bottomNavigationBar: MetaballNavBar(
          activeIndex: activeIndex,
          items: testItems,
          onTabSelected: onTabSelected,
        ),
      ),
    );
  }

  testWidgets('tapping a tab invokes onTabSelected immediately', (
    tester,
  ) async {
    final selectedIndices = <int>[];

    await tester.pumpWidget(
      buildHarness(
        activeIndex: 0,
        onTabSelected: selectedIndices.add,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Meals'));
    await tester.pumpAndSettle();

    expect(selectedIndices, equals(<int>[1]));
  });

  testWidgets(
    'dragging horizontally moves droplet without switching page until release',
    (tester) async {
      final selectedIndices = <int>[];

      await tester.pumpWidget(
        buildHarness(
          activeIndex: 0,
          onTabSelected: selectedIndices.add,
        ),
      );
      await tester.pumpAndSettle();

      final start = tester.getCenter(find.text('Today'));
      final target = tester.getCenter(find.text('Stats'));
      final delta = target - start;

      final gesture = await tester.startGesture(start);
      // Move in increments across tabs while staying pressed down.
      for (var step = 1; step <= 5; step++) {
        await gesture.moveBy(delta / 5);
        await tester.pump(const Duration(milliseconds: 16));
        expect(
          selectedIndices,
          isEmpty,
          reason: 'Page must NOT switch while user is still dragging.',
        );
      }

      // Release finger -> now commits target tab (index 3: Summary).
      await gesture.up();
      await tester.pumpAndSettle();

      expect(selectedIndices, equals(<int>[3]));
    },
  );

  testWidgets('cancelling a horizontal drag does not switch pages', (
    tester,
  ) async {
    final selectedIndices = <int>[];

    await tester.pumpWidget(
      buildHarness(
        activeIndex: 0,
        onTabSelected: selectedIndices.add,
      ),
    );
    await tester.pumpAndSettle();

    final start = tester.getCenter(find.text('Today'));
    final gesture = await tester.startGesture(start);
    await gesture.moveBy(const Offset(140, 0));
    await tester.pump(const Duration(milliseconds: 16));
    expect(selectedIndices, isEmpty);

    await gesture.cancel();
    await tester.pumpAndSettle();

    expect(selectedIndices, isEmpty);
  });

  testWidgets('consecutive tab switches animate and settle cleanly', (
    tester,
  ) async {
    var active = 0;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Center(child: Text('Tab $active')),
              bottomNavigationBar: MetaballNavBar(
                activeIndex: active,
                items: testItems,
                onTabSelected: (next) => setState(() => active = next),
              ),
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    for (final tab in <String>['Train', 'Settings', 'Meals', 'Today']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
    }

    expect(active, equals(0));
    expect(find.text('Tab 0'), findsOneWidget);
  });

  testWidgets(
    'non-adjacent jump shrinks middle tabs mid-flight and restores all 5 tabs on settle',
    (tester) async {
      var active = 0;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: Center(child: Text('Tab $active')),
                bottomNavigationBar: MetaballNavBar(
                  activeIndex: active,
                  items: testItems,
                  onTabSelected: (next) => setState(() => active = next),
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      // Advance into mid-flight stretch/collapse phase (t ~= 0.45 of 550ms)
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 245));
      expect(active, equals(4));

      // Middle tabs ('Meals', 'Train', 'Stats') are collapsed to zero opacity mid-jump
      final middleOpacity = tester.widget<Opacity>(
        find.ancestor(
          of: find.text('Train'),
          matching: find.byType(Opacity),
        ),
      );
      expect(middleOpacity.opacity, equals(0.0));

      // Advance past midpoint snap (t ~= 0.65) and finish landing bounce
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pumpAndSettle();

      final restoredOpacity = tester.widget<Opacity>(
        find.ancestor(
          of: find.text('Train'),
          matching: find.byType(Opacity),
        ),
      );
      expect(restoredOpacity.opacity, equals(1.0));
      expect(find.text('Tab 4'), findsOneWidget);
    },
  );
}

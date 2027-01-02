import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/ui/dish_editor_screen.dart';
import 'src/ui/liquid_glass.dart';
import 'src/ui/plan_screen.dart';
import 'src/ui/recipes_screen.dart';
import 'src/ui/settings_screen.dart';
import 'src/ui/shopping_screen.dart';

void main() {
  runApp(const ProviderScope(child: HomePlateApp()));
}

class HomePlateApp extends StatelessWidget {
  const HomePlateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Home Plate',
      debugShowCheckedModeBanner: false,
      theme: LiquidGlassTheme.light(),
      darkTheme: LiquidGlassTheme.dark(),
      builder: (context, child) => LiquidGlassBackdrop(
        child: child ?? const SizedBox.shrink(),
      ),
      home: const _HomeShell(),
    );
  }
}

class _HomeShell extends ConsumerStatefulWidget {
  const _HomeShell();

  @override
  ConsumerState<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<_HomeShell> {
  int _selectedIndex = 0;

  static const _titles = ['Recipes', 'Plan', 'Shopping', 'Settings'];
  static const _pages = [
    RecipesScreen(),
    PlanScreen(),
    ShoppingScreen(),
    SettingsScreen(),
  ];
  static const _tabs = [
    LiquidGlassTabItem(
      label: 'Recipes',
      icon: Icons.menu_book_outlined,
      selectedIcon: Icons.menu_book,
    ),
    LiquidGlassTabItem(
      label: 'Plan',
      icon: Icons.calendar_today_outlined,
      selectedIcon: Icons.calendar_today,
    ),
    LiquidGlassTabItem(
      label: 'Shopping',
      icon: Icons.shopping_cart_outlined,
      selectedIcon: Icons.shopping_cart,
    ),
    LiquidGlassTabItem(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
    ),
  ];

  void _openAddDish() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const DishEditorScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final recipesUi = ref.watch(recipesUiProvider);
    final recipesUiNotifier = ref.read(recipesUiProvider.notifier);

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: ColoredBox(
              color: (isDark ? Colors.black : Colors.white).withValues(
                alpha: isDark ? 0.25 : 0.35,
              ),
            ),
          ),
        ),
        title: Text(_titles[_selectedIndex]),
        actions: [
          if (_selectedIndex == 0) ...[
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: GlassSurface(
                borderRadius: BorderRadius.circular(22),
                child: IconButton(
                  tooltip: recipesUi.selectionMode
                      ? 'Done selecting'
                      : 'Select dishes',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => recipesUiNotifier.setSelectionMode(
                    !recipesUi.selectionMode,
                  ),
                  icon: Icon(
                    recipesUi.selectionMode
                        ? Icons.close
                        : Icons.checklist_outlined,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GlassSurface(
                borderRadius: BorderRadius.circular(22),
                child: IconButton(
                  tooltip: 'Add Dish',
                  visualDensity: VisualDensity.compact,
                  onPressed: _openAddDish,
                  icon: const Icon(Icons.add),
                ),
              ),
            ),
          ],
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: (_selectedIndex == 0 && recipesUi.selectionMode)
          ? null
          : LiquidGlassTabBar(
              selectedIndex: _selectedIndex,
              onSelected: (i) => setState(() => _selectedIndex = i),
              items: _tabs,
            ),
    );
  }
}

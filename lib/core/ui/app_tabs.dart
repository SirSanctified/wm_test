import 'package:material_ui/material_ui.dart';

/// The tabs, in the order the bar shows them.
enum AppTab { home, send, activity, profile }

/// Lets a screen inside a tab switch tabs, such as Home's "See all", without
/// importing the shell: features depend on core, never on app/.
///
/// TabShell puts this above its tab Navigators, so every route pushed inside
/// a tab can reach it.
class AppTabs extends InheritedWidget {
  const AppTabs({required this.select, required super.child, super.key});

  final ValueChanged<AppTab> select;

  /// Switches to [tab]. Does nothing outside the shell (in a widget test,
  /// for example).
  static void go(BuildContext context, AppTab tab) {
    // get…, not depend…: callers only call it, so they never need rebuilding
    // when the shell rebuilds.
    context.getInheritedWidgetOfExactType<AppTabs>()?.select(tab);
  }

  @override
  bool updateShouldNotify(AppTabs oldWidget) => false;
}

/// How wide the shell's tabs are: the window less the rail beside them, and
/// less the insets each screen's SafeArea pads.
///
/// A screen that picks its layout by width reads this rather than the
/// window's width, which counts the rail too. A phone on its side is over
/// 840 dp wide but has about 750 dp beside the rail.
///
/// Read through a dependency rather than a LayoutBuilder of the screen's
/// own: a route covered by another isn't laid out, so its LayoutBuilder
/// wouldn't run when the phone rotates under an open details page. A
/// dependency still rebuilds it.
class TabAreaWidth extends InheritedWidget {
  const TabAreaWidth({required this.width, required super.child, super.key});

  final double width;

  /// The tabs' width, or the window's outside the shell (in a widget test,
  /// for example) and under the bottom bar, where the two are the same.
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabAreaWidth>()?.width ??
      MediaQuery.sizeOf(context).width;

  @override
  bool updateShouldNotify(TabAreaWidth oldWidget) => width != oldWidget.width;
}

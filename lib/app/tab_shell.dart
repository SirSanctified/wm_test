import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

import '../core/ui/app_tabs.dart';
import '../features/activity/view/activity_screen.dart';
import '../features/home/view/home_screen.dart';
import '../features/profile/view/profile_screen.dart';
import '../features/send/view/send_screen.dart';

/// The signed-in app: four tabs, each with its own Navigator, so each keeps
/// its history while you switch.
///
/// - A detail screen (a transaction from Activity) uses Navigator.of(context),
///   which is the tab's Navigator, so the bar stays visible.
/// - A full-screen flow (Send money, KYC) uses
///   Navigator.of(context, rootNavigator: true), which covers the bar.
class TabShell extends StatefulWidget {
  const TabShell({super.key});

  @override
  State<TabShell> createState() => _TabShellState();
}

class _TabShellState extends State<TabShell> {
  static final List<_Tab> _tabs = <_Tab>[
    _Tab('Home', Icons.home_outlined, Icons.home, HomeScreen()),
    _Tab(
      'Send',
      Icons.north_east_rounded,
      Icons.north_east_sharp,
      SendScreen(),
    ),
    const _Tab(
      'Activity',
      Icons.receipt_long_outlined,
      Icons.receipt_long,
      ActivityScreen(),
    ),
    const _Tab('Profile', Icons.person_outline, Icons.person, ProfileScreen()),
  ];

  // GlobalKeys must survive rebuilds, so they live in State.
  final List<GlobalKey<NavigatorState>> _navigatorKeys = List.generate(
    _tabs.length,
    (_) => GlobalKey<NavigatorState>(),
  );

  int _index = 0;

  // Tabs are built the first time they're visited, then kept alive.
  final Set<int> _visited = <int>{0};

  void _select(int index) {
    if (index == _index) {
      // Tapping the current tab again returns to its first screen.
      _navigatorKeys[index].currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  /// Back, in three steps: pop inside the tab; otherwise go to Home;
  /// otherwise leave the app.
  void _onBack(bool didPop, Object? result) {
    if (didPop) return;
    final tab = _navigatorKeys[_index].currentState;
    if (tab != null && tab.canPop()) {
      tab.pop();
    } else if (_index != 0) {
      _select(0);
    } else {
      SystemNavigator.pop(); // Android leaves the app; iOS ignores it
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = AppTabs(
      select: (tab) => _select(tab.index),
      child: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < _tabs.length; i++)
            if (_visited.contains(i))
              Navigator(
                key: _navigatorKeys[i],
                onGenerateInitialRoutes: (navigator, initialRoute) => [
                  MaterialPageRoute<void>(builder: (_) => _tabs[i].root),
                ],
              )
            else
              const SizedBox.shrink(),
        ],
      ),
    );

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: _onBack,
      child: Scaffold(
        body: tabs,
        bottomNavigationBar: _BottomBar(
          index: _index,
          tabs: _tabs,
          onSelected: _select,
        ),
      ),
    );
  }
}

class _Tab {
  const _Tab(this.label, this.icon, this.selectedIcon, this.root);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget root;
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.index,
    required this.tabs,
    required this.onSelected,
  });

  final int index;
  final List<_Tab> tabs;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // The designs draw a hairline above the bar.
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: WmTokens.of(context).line)),
      ),
      // Tab labels stop growing at 130%, so 200% text can't overflow the bar.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: onSelected,
          destinations: [
            for (final tab in tabs)
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.selectedIcon),
                label: tab.label,
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../state/app_scope.dart';
import '../widgets/app_bottom_nav.dart';
import 'convert_screen.dart';
import 'currencies_screen.dart';
import 'favorites_screen.dart';
import 'history_screen.dart';

/// The app frame: the four tabs plus the bottom navigation bar.
///
/// IndexedStack keeps every tab alive, so typed text and scroll positions
/// survive when you switch tabs.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);

    // Android back button: go back to the Convert tab before leaving the app.
    return PopScope(
      canPop: state.tabIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) state.selectTab(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: state.tabIndex,
          children: const [
            ConvertScreen(),
            HistoryScreen(),
            FavoritesScreen(),
            CurrenciesScreen(),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          currentIndex: state.tabIndex,
          onTap: state.selectTab,
        ),
      ),
    );
  }
}

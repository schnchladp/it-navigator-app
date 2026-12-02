import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/widgets.dart';
import 'analysis_screen.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// Каркас с нижним меню: Главная, Анализ, Избранное, Профиль.
class HomeShell extends StatelessWidget {
  final AppState state;

  const HomeShell({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final pages = <Widget>[
          HomeScreen(state: state),
          AnalysisScreen(state: state),
          FavoritesScreen(state: state),
          ProfileScreen(state: state, onOpenFavorites: () => state.setTab(2)),
        ];
        return AppScaffold(
          state: state,
          navIndex: state.tab,
          body: SafeArea(child: IndexedStack(index: state.tab, children: pages)),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';

import 'config.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'services/supabase_service.dart';
import 'state/app_state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.init();
  runApp(const ItNavigatorApp());
}

class ItNavigatorApp extends StatefulWidget {
  const ItNavigatorApp({super.key});

  @override
  State<ItNavigatorApp> createState() => _ItNavigatorAppState();
}

class _ItNavigatorAppState extends State<ItNavigatorApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    _state.init();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // На широком экране (Chrome, Windows) показываем приложение колонкой как на телефоне.
      builder: (context, child) {
        return ColoredBox(
          color: AppColors.outer,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
      home: ListenableBuilder(
        listenable: _state,
        builder: (context, _) {
          if (!_state.ready) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (_state.needsAuth) {
            return AuthScreen(state: _state);
          }
          return HomeShell(state: _state);
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_shell.dart';
import 'state/app_scope.dart';
import 'state/app_state.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const CurrioApp());
}

/// Root widget. Creates the AppState once and shares it with [AppScope].
class CurrioApp extends StatefulWidget {
  const CurrioApp({super.key});

  @override
  State<CurrioApp> createState() => _CurrioAppState();
}

class _CurrioAppState extends State<CurrioApp> {
  final _state = AppState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      // Light status-bar icons on our dark background.
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: AppColors.surface,
        ),
        child: MaterialApp(
          title: 'Currio',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          home: const HomeShell(),
        ),
      ),
    );
  }
}

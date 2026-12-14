import 'package:flutter/widgets.dart';

import 'app_state.dart';

/// Makes one [AppState] available to every widget below it.
///
/// This is what packages like `provider` do under the hood:
/// `InheritedNotifier` rebuilds its dependents whenever the notifier calls
/// `notifyListeners()`.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  /// Use inside `build`: the widget rebuilds when the state changes.
  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found above this widget.');
    return scope!.notifier!;
  }

  /// Use inside callbacks (onTap, onPressed): reads without rebuilding.
  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found above this widget.');
    return scope!.notifier!;
  }
}

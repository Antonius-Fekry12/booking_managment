// lib/core/presentation/bloc/app_state_blocs.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../app/theme/app_colors.dart';

// ── Events ───────────────────────────────────────────────────────────────────
abstract class LocaleAndThemeEvent {
  const LocaleAndThemeEvent();
}

class LoadLocaleAndTheme extends LocaleAndThemeEvent {}

class ChangeLocale extends LocaleAndThemeEvent {
  final Locale locale;
  const ChangeLocale(this.locale);
}

class ChangeThemeMode extends LocaleAndThemeEvent {
  final ThemeMode themeMode;
  const ChangeThemeMode(this.themeMode);
}

// ── State ────────────────────────────────────────────────────────────────────
class LocaleAndThemeState {
  final Locale locale;
  final ThemeMode themeMode;

  const LocaleAndThemeState({
    required this.locale,
    required this.themeMode,
  });

  LocaleAndThemeState copyWith({
    Locale? locale,
    ThemeMode? themeMode,
  }) {
    return LocaleAndThemeState(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}

// ── Bloc ─────────────────────────────────────────────────────────────────────
class LocaleAndThemeBloc extends Bloc<LocaleAndThemeEvent, LocaleAndThemeState> {
  static const _keyLocale = 'app_locale';
  static const _keyTheme = 'app_theme_mode';

  LocaleAndThemeBloc()
      : super(const LocaleAndThemeState(
          locale: Locale('ar'),
          themeMode: ThemeMode.light,
        )) {
    on<LoadLocaleAndTheme>(_onLoad);
    on<ChangeLocale>(_onChangeLocale);
    on<ChangeThemeMode>(_onChangeThemeMode);
  }

  Future<void> _onLoad(
    LoadLocaleAndTheme event,
    Emitter<LocaleAndThemeState> emit,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString(_keyLocale) ?? 'ar';
    final themeStr = prefs.getString(_keyTheme) ?? 'light';

    final locale = Locale(langCode);
    final themeMode = _themeModeFromString(themeStr);

    // Update global app colors flag
    _updateAppColorsFlag(themeMode);

    emit(LocaleAndThemeState(
      locale: locale,
      themeMode: themeMode,
    ));
  }

  Future<void> _onChangeLocale(
    ChangeLocale event,
    Emitter<LocaleAndThemeState> emit,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLocale, event.locale.languageCode);
    emit(state.copyWith(locale: event.locale));
  }

  Future<void> _onChangeThemeMode(
    ChangeThemeMode event,
    Emitter<LocaleAndThemeState> emit,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyTheme, _themeModeToString(event.themeMode));

    // Update global app colors flag
    _updateAppColorsFlag(event.themeMode);

    emit(state.copyWith(themeMode: event.themeMode));
  }

  ThemeMode _themeModeFromString(String val) {
    switch (val) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
      default:
        return 'light';
    }
  }

  void _updateAppColorsFlag(ThemeMode mode) {
    if (mode == ThemeMode.dark) {
      AppColors.isDarkMode = true;
    } else if (mode == ThemeMode.light) {
      AppColors.isDarkMode = false;
    } else {
      // System mode - read platform brightness
      final brightness = WidgetsBinding.instance.platformDispatcher.platformBrightness;
      AppColors.isDarkMode = brightness == Brightness.dark;
    }
  }
}

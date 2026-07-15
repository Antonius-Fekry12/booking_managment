// lib/app/app.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';
import 'theme/app_colors.dart';
import '../features/bookings/bloc/bookings_bloc.dart';
import '../features/notifications/bloc/notifications_bloc.dart';
import '../core/di/service_locator.dart';
import '../core/presentation/bloc/app_state_blocs.dart';

class TomasGalleryApp extends StatelessWidget {
  const TomasGalleryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LocaleAndThemeBloc>.value(
          value: sl<LocaleAndThemeBloc>(),
        ),
        BlocProvider<BookingsBloc>(
          create: (_) => BookingsBloc()..add(LoadAllBookings()),
        ),
        BlocProvider<NotificationsBloc>.value(
          value: sl<NotificationsBloc>(),
        ),
      ],
      child: BlocBuilder<LocaleAndThemeBloc, LocaleAndThemeState>(
        builder: (context, localeState) {
          final resolvedBrightness = localeState.themeMode == ThemeMode.system
              ? WidgetsBinding.instance.platformDispatcher.platformBrightness
              : localeState.themeMode == ThemeMode.dark
                  ? Brightness.dark
                  : Brightness.light;
          AppColors.isDarkMode = resolvedBrightness == Brightness.dark;

          final isArabic = localeState.locale.languageCode == 'ar';

          return MaterialApp.router(
            title: isArabic ? 'معرض توماس' : 'Tomas Gallery',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: localeState.themeMode,
            routerConfig: appRouter,
            locale: localeState.locale,
            supportedLocales: const [
              Locale('ar'),
              Locale('en'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) {
              return Directionality(
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
                child: child ?? const SizedBox.shrink(),
              );
            },
          );
        },
      ),
    );
  }
}

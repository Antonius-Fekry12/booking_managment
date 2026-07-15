// lib/app/router/app_router.dart
import 'package:go_router/go_router.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/di/service_locator.dart';
import '../../features/auth/auth_service.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/bookings/presentation/bookings_screen.dart';
import '../../features/bookings/presentation/create_booking_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/bookings/bloc/booking_detail_bloc.dart';
import '../../features/bookings/presentation/booking_detail_screen.dart';
import '../../features/calendar/presentation/calendar_screen.dart';
import '../../features/customers/presentation/customers_screen.dart';
import '../../features/customers/bloc/customers_bloc.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';

class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String dashboard = '/';
  static const String bookings = '/bookings';
  static const String createBooking = '/bookings/create';
  static const String bookingDetail = '/bookings/:id';
  static const String editBooking = '/bookings/:id/edit';
  static const String calendar = '/calendar';
  static const String customers = '/customers';
  static const String settings = '/settings';
  static const String reports = '/reports';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  redirect: (context, state) {
    final auth = sl<AuthService>();
    final loc = state.uri.path;
    final onPublic = loc == '/splash' || loc == '/login';
    if (!auth.isLoggedIn && !onPublic) return AppRoutes.login;
    if (auth.isLoggedIn && loc == '/login') return AppRoutes.dashboard;
    if (auth.isLoggedIn && loc == AppRoutes.reports && !auth.isAdmin) {
      return AppRoutes.dashboard;
    }
    return null;
  },
  routes: [
    // ── Public routes ──────────────────────────────────────────
    GoRoute(
      path: AppRoutes.splash,
      pageBuilder: (_, __) =>
          const NoTransitionPage(child: SplashScreen()),
    ),
    GoRoute(
      path: AppRoutes.login,
      pageBuilder: (_, __) =>
          const NoTransitionPage(child: LoginScreen()),
    ),

    // ── Full-screen booking routes (no shell / sidebar) ────────
    GoRoute(
      path: AppRoutes.createBooking,
      pageBuilder: (context, state) {
        final p = state.uri.queryParameters;
        return NoTransitionPage(
          child: CreateBookingScreen(
            prefillName: p['name'],
            prefillPhone: p['phone'],
            prefillSocial: p['social'],
            from: p['from'],
          ),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.editBooking,
      pageBuilder: (context, state) {
        final id = int.parse(state.pathParameters['id'] ?? '0');
        return NoTransitionPage(
          child: CreateBookingScreen(editBookingId: id),
        );
      },
    ),

    // ── Shell routes (sidebar) ─────────────────────────────────
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: AppRoutes.dashboard,
          pageBuilder: (_, __) =>
              const NoTransitionPage(child: DashboardScreen()),
        ),
        GoRoute(
          path: AppRoutes.bookings,
          pageBuilder: (_, __) =>
              const NoTransitionPage(child: BookingsScreen()),
        ),
        GoRoute(
          path: AppRoutes.bookingDetail,
          pageBuilder: (context, state) {
            final id = int.parse(state.pathParameters['id'] ?? '0');
            return NoTransitionPage(
              child: BlocProvider(
                create: (_) => BookingDetailBloc()..add(LoadBookingDetail(id)),
                child: BookingDetailScreen(bookingId: id),
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.calendar,
          pageBuilder: (_, __) =>
              const NoTransitionPage(child: CalendarScreen()),
        ),
        GoRoute(
          path: AppRoutes.customers,
          pageBuilder: (_, __) => NoTransitionPage(
            child: BlocProvider(
              create: (_) => CustomersBloc()..add(LoadCustomers()),
              child: const CustomersScreen(),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.reports,
          pageBuilder: (_, __) =>
              const NoTransitionPage(child: ReportsScreen()),
        ),
        GoRoute(
          path: AppRoutes.settings,
          pageBuilder: (_, __) =>
              const NoTransitionPage(child: SettingsScreen()),
        ),
      ],
    ),
  ],
);

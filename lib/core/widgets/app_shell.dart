// lib/core/widgets/app_shell.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../app/theme/app_colors.dart';
import '../../app/router/app_router.dart';
import '../localization/app_localizations.dart';
import '../presentation/bloc/app_state_blocs.dart';
import '../di/service_locator.dart';
import '../../features/auth/auth_service.dart';

class AppShell extends StatelessWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          const AppSidebar(),
          Expanded(
            child: Column(
              children: [
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AppSidebar extends StatelessWidget {
  const AppSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;
    final borderColor = theme.colorScheme.outline;

    // Listen to locale changes so sidebar labels update
    return BlocBuilder<LocaleAndThemeBloc, LocaleAndThemeState>(
      builder: (context, _) {
        return Container(
          width: 220,
          decoration: BoxDecoration(
            color: surface,
            border: Border(
              left: BorderSide(color: borderColor),
              right: BorderSide(color: borderColor),
            ),
          ),
          child: Column(
            children: [
              // Logo / Studio name
              Container(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(

                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(2.0),
                        child: SvgPicture.asset(
                          AppColors.isDarkMode
                              ? 'assets/images/logo_white.svg'
                              : 'assets/images/logo_black.svg',

                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.isArabic ? 'معرض توماس' : 'Tomas Gallery',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            context.isArabic ? 'مدير النظام' : 'System Admin',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: borderColor),
              SizedBox(height: 8),
              // Nav items
              _NavItem(
                icon: Icons.grid_view_rounded,
                label: context.tr('dashboard'),
                route: AppRoutes.dashboard,
                isActive: location == AppRoutes.dashboard,
              ),
              _NavItem(
                icon: Icons.calendar_month_rounded,
                label: context.tr('calendar'),
                route: AppRoutes.calendar,
                isActive: location.startsWith(AppRoutes.calendar),
              ),
              _NavItem(
                icon: Icons.event_note_rounded,
                label: context.tr('bookings'),
                route: AppRoutes.bookings,
                isActive: location.startsWith(AppRoutes.bookings),
              ),
              _NavItem(
                icon: Icons.people_rounded,
                label: context.tr('customers'),
                route: AppRoutes.customers,
                isActive: location.startsWith(AppRoutes.customers),
              ),
              if (sl<AuthService>().isAdmin)
                _NavItem(
                  icon: Icons.analytics_rounded,
                  label: context.tr('reports'),
                  route: AppRoutes.reports,
                  isActive: location.startsWith(AppRoutes.reports),
                ),
              _NavItem(
                icon: Icons.settings_rounded,
                label: context.tr('settings'),
                route: AppRoutes.settings,
                isActive: location.startsWith(AppRoutes.settings),
              ),
              const Spacer(),
              // New booking CTA
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => context.push(AppRoutes.createBooking),
                    icon: Icon(Icons.add_rounded, size: 18),
                    label: Text(context.tr('new_booking')),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String route;
  final bool isActive;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.route,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = AppColors.primary;
    final activeBg = theme.brightness == Brightness.dark
        ? const Color(0xFF1E3A5F)
        : AppColors.primaryLighter;
    final inactiveColor = theme.colorScheme.onSurface.withValues(alpha: 0.55);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => context.go(route),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isActive ? activeBg : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isActive ? activeColor : inactiveColor,
                ),
                SizedBox(width: 12),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 14,
                      fontWeight:
                          isActive ? FontWeight.w600 : FontWeight.w400,
                      color: isActive ? activeColor : inactiveColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isActive) ...[
                  const Spacer(),
                  Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

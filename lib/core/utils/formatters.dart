// lib/core/utils/formatters.dart
import 'package:intl/intl.dart';
import '../di/service_locator.dart';
import '../presentation/bloc/app_state_blocs.dart';

class AppFormatters {
  AppFormatters._();

  static String formatCurrency(double amount, {String? symbol}) {
    final locale = sl<LocaleAndThemeBloc>().state.locale.languageCode;
    var sym = symbol;
    sym ??= locale == 'ar' ? 'ج.م' : 'EGP';
    final formatted = NumberFormat('#,##0.00', locale).format(amount);
    return '$formatted $sym';
  }

  static String formatCurrencyCompact(double amount, {String? symbol}) {
    final locale = sl<LocaleAndThemeBloc>().state.locale.languageCode;
    var sym = symbol;
    sym ??= locale == 'ar' ? 'ج.م' : 'EGP';
    final formatted = NumberFormat('#,##0', locale).format(amount);
    return '$formatted\n$sym';
  }

  static String formatDate(DateTime date) {
    final locale = sl<LocaleAndThemeBloc>().state.locale.languageCode;
    return DateFormat('dd MMMM yyyy', locale).format(date);
  }

  static String formatDateShort(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  static String formatDateTimeShort(DateTime date) {
    return '${formatDateShort(date)} ${formatTime(date)}';
  }


  static String formatTime(DateTime date) {
    final locale = sl<LocaleAndThemeBloc>().state.locale.languageCode;
    if (locale == 'ar') {
      final hour = date.hour;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = hour >= 12 ? 'م' : 'ص';
      final h = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '$h:$minute $period';
    } else {
      final hour = date.hour;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = hour >= 12 ? 'PM' : 'AM';
      final h = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '$h:$minute $period';
    }
  }

  static String formatDateTime(DateTime date) {
    return '${formatDate(date)} - ${formatTime(date)}';
  }
}

class AppConstants {
  AppConstants._();

  static const List<Map<String, String>> eventTypes = [
    {'key': 'wedding', 'label': 'حفل زفاف'},
    {'key': 'engagement', 'label': 'خطوبة'},
    {'key': 'henna', 'label': 'حنة'},
    {'key': 'photography', 'label': 'جلسة تصوير'},
    {'key': 'portrait', 'label': 'بورتريه'},
    {'key': 'products', 'label': 'منتجات'},
    {'key': 'commercial', 'label': 'تصوير معماري'},
    {'key': 'newborn', 'label': 'أطفال'},
    {'key': 'family', 'label': 'عائلي'},
  ];

  static const List<Map<String, String>> serviceTypes = [
    {'key': 'photography', 'label': 'تصوير فوتوغرافي'},
    {'key': 'videography', 'label': 'تصوير فيديو'},
    {'key': 'drone', 'label': 'تصوير درون'},
    {'key': 'album', 'label': 'ألبوم صور'},
    {'key': 'editing', 'label': 'مونتاج احترافي'},
    {'key': '4k', 'label': 'تصوير فيديو 4K'},
    {'key': 'color_grading', 'label': 'تعديل ألوان سينمائي'},
  ];

  static const List<Map<String, String>> paymentMethods = [
    {'key': 'cash',   'label': 'كاش'},
    {'key': 'bank',   'label': 'بنك'},
    {'key': 'wallet', 'label': 'محفظة'},
  ];

  static const List<Map<String, String>> statusTypes = [
    {'key': 'confirmed', 'label': 'مؤكد'},
    {'key': 'pending', 'label': 'قيد الانتظار'},
    {'key': 'cancelled', 'label': 'ملغي'},
  ];

  static String getEventLabel(String key) {
    final locale = sl<LocaleAndThemeBloc>().state.locale.languageCode;
    if (locale == 'ar') {
      return eventTypes.firstWhere(
        (e) => e['key'] == key,
        orElse: () => {'label': key},
      )['label']!;
    } else {
      switch (key) {
        case 'wedding': return 'Wedding';
        case 'engagement': return 'Engagement';
        case 'henna': return 'Henna';
        case 'photography': return 'Photography Session';
        case 'portrait': return 'Portrait';
        case 'products': return 'Products';
        case 'commercial': return 'Commercial';
        case 'newborn': return 'Newborn / Kids';
        case 'family': return 'Family';
        default: return key;
      }
    }
  }

  static String getServiceLabel(String key) {
    final locale = sl<LocaleAndThemeBloc>().state.locale.languageCode;
    if (locale == 'ar') {
      return serviceTypes.firstWhere(
        (e) => e['key'] == key,
        orElse: () => {'label': key},
      )['label']!;
    } else {
      switch (key) {
        case 'photography': return 'Photography';
        case 'videography': return 'Videography';
        case 'drone': return 'Drone';
        case 'album': return 'Photo Album';
        case 'editing': return 'Editing';
        case '4k': return '4K Recording';
        case 'color_grading': return 'Color Grading';
        default: return key;
      }
    }
  }

  static String getStatusLabel(String key) {
    final locale = sl<LocaleAndThemeBloc>().state.locale.languageCode;
    if (locale == 'ar') {
      return statusTypes.firstWhere(
        (e) => e['key'] == key,
        orElse: () => {'label': key},
      )['label']!;
    } else {
      switch (key) {
        case 'confirmed': return 'Confirmed';
        case 'pending': return 'Pending';
        case 'cancelled': return 'Cancelled';
        default: return key;
      }
    }
  }

  static String getPaymentMethodLabel(String key) {
    final locale = sl<LocaleAndThemeBloc>().state.locale.languageCode;
    if (locale == 'ar') {
      return paymentMethods.firstWhere(
        (e) => e['key'] == key,
        orElse: () => {'label': key},
      )['label']!;
    } else {
      switch (key) {
        case 'cash':   return 'Cash';
        case 'bank':   return 'Bank';
        case 'wallet': return 'Wallet';
        default:       return key;
      }
    }
  }
}

import 'dart:io';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import '../../../database/app_database.dart';
import '../../../core/utils/formatters.dart';

class ReportExcelGenerator {
  static Future<void> exportDaily({
    required List<Booking> bookings,
    required List<Payment> payments,
    required Map<int, Customer> customers,
    required double revenue,
    required double collected,
    required int count,
  }) async {
    final excel = Excel.createExcel();
    final sheetName = excel.sheets.keys.first;
    final sheet = excel[sheetName];

    // Title / Branding
    sheet.appendRow([TextCellValue('تقرير الإيرادات اليومي')]);
    sheet.appendRow([
      TextCellValue('تاريخ التصدير:'),
      TextCellValue(AppFormatters.formatDateShort(DateTime.now())),
    ]);
    sheet.appendRow([]);

    // Summary section
    sheet.appendRow([TextCellValue('الملخص المالي اليومي')]);
    sheet.appendRow([
      TextCellValue('إجمالي إيراد الحجوزات اليوم'),
      TextCellValue('$revenue ج.م'),
    ]);
    sheet.appendRow([
      TextCellValue('إجمالي المقبوضات/المدفوعات اليوم'),
      TextCellValue('$collected ج.م'),
    ]);
    sheet.appendRow([
      TextCellValue('عدد الحجوزات اليوم'),
      IntCellValue(count),
    ]);
    sheet.appendRow([]);

    // Bookings section
    sheet.appendRow([TextCellValue('جدول الحجوزات اليومية')]);
    sheet.appendRow([
      TextCellValue('رقم الحجز'),
      TextCellValue('اسم العميل'),
      TextCellValue('المناسبة'),
      TextCellValue('المبلغ الإجمالي'),
      TextCellValue('المبلغ المدفوع'),
      TextCellValue('المبلغ المتبقي'),
    ]);
    for (final b in bookings) {
      final c = customers[b.customerId];
      sheet.appendRow([
        TextCellValue(b.bookingNumber),
        TextCellValue(c?.name ?? ''),
        TextCellValue(b.eventType),
        DoubleCellValue(b.totalAmount),
        DoubleCellValue(b.paidAmount),
        DoubleCellValue(b.remainingAmount),
      ]);
    }
    sheet.appendRow([]);

    // Payments section
    sheet.appendRow([TextCellValue('جدول المدفوعات المستلمة اليوم')]);
    sheet.appendRow([
      TextCellValue('الوقت والتاريخ'),
      TextCellValue('رقم الحجز'),
      TextCellValue('العميل'),
      TextCellValue('طريقة الدفع'),
      TextCellValue('المبلغ'),
    ]);
    for (final p in payments) {
      final booking = bookings.firstWhere(
        (b) => b.id == p.bookingId,
        orElse: () => bookings.first,
      );
      final c = customers[booking.customerId];
      sheet.appendRow([
        TextCellValue(AppFormatters.formatDateTimeShort(p.paymentDate)),
        TextCellValue(p.bookingId == booking.id ? booking.bookingNumber : 'عام'),
        TextCellValue(p.bookingId == booking.id ? (c?.name ?? '') : '-'),
        TextCellValue(p.paymentMethod),
        DoubleCellValue(p.amount),
      ]);
    }

    await _saveExcelFile(excel, 'Daily_Report');
  }

  static Future<void> exportMonthly({
    required List<Payment> payments,
    required double currentMonthRevenue,
    required double previousMonthRevenue,
    required double diffPct,
  }) async {
    final excel = Excel.createExcel();
    final sheetName = excel.sheets.keys.first;
    final sheet = excel[sheetName];

    sheet.appendRow([TextCellValue('تقرير الإيرادات الشهري')]);
    sheet.appendRow([
      TextCellValue('تاريخ التصدير:'),
      TextCellValue(AppFormatters.formatDateShort(DateTime.now())),
    ]);
    sheet.appendRow([]);

    sheet.appendRow([TextCellValue('الملخص المالي الشهري')]);
    sheet.appendRow([
      TextCellValue('إيراد الشهر الحالي (مدفوعات)'),
      TextCellValue('$currentMonthRevenue ج.م'),
    ]);
    sheet.appendRow([
      TextCellValue('إيراد الشهر السابق'),
      TextCellValue('$previousMonthRevenue ج.م'),
    ]);
    sheet.appendRow([
      TextCellValue('نسبة التغير %'),
      TextCellValue('${diffPct >= 0 ? '+' : ''}${diffPct.toStringAsFixed(1)}%'),
    ]);
    sheet.appendRow([]);

    sheet.appendRow([TextCellValue('تفاصيل المدفوعات المستلمة')]);
    sheet.appendRow([
      TextCellValue('رقم المعاملة'),
      TextCellValue('المبلغ'),
      TextCellValue('طريقة الدفع'),
      TextCellValue('التاريخ والوقت'),
    ]);
    for (final p in payments) {
      sheet.appendRow([
        IntCellValue(p.id),
        DoubleCellValue(p.amount),
        TextCellValue(p.paymentMethod),
        TextCellValue(AppFormatters.formatDateTimeShort(p.paymentDate)),
      ]);
    }

    await _saveExcelFile(excel, 'Monthly_Report');
  }

  static Future<void> exportOutstanding({
    required List<Booking> bookings,
    required Map<int, Customer> customers,
  }) async {
    final excel = Excel.createExcel();
    final sheetName = excel.sheets.keys.first;
    final sheet = excel[sheetName];

    final totalOutstanding = bookings.fold(0.0, (sum, b) => sum + b.remainingAmount);

    sheet.appendRow([TextCellValue('تقرير المبالغ المستحقة المعلقة')]);
    sheet.appendRow([
      TextCellValue('تاريخ التصدير:'),
      TextCellValue(AppFormatters.formatDateShort(DateTime.now())),
    ]);
    sheet.appendRow([
      TextCellValue('إجمالي المبالغ المستحقة المطلوبة:'),
      TextCellValue('$totalOutstanding ج.م'),
    ]);
    sheet.appendRow([]);

    sheet.appendRow([TextCellValue('قائمة الحجوزات المعلقة الدفع')]);
    sheet.appendRow([
      TextCellValue('رقم الحجز'),
      TextCellValue('اسم العميل'),
      TextCellValue('رقم الهاتف'),
      TextCellValue('المبلغ الإجمالي'),
      TextCellValue('المبلغ المدفوع'),
      TextCellValue('المبلغ المتبقي'),
    ]);
    for (final b in bookings) {
      final c = customers[b.customerId];
      sheet.appendRow([
        TextCellValue(b.bookingNumber),
        TextCellValue(c?.name ?? ''),
        TextCellValue(c?.phone ?? ''),
        DoubleCellValue(b.totalAmount),
        DoubleCellValue(b.paidAmount),
        DoubleCellValue(b.remainingAmount),
      ]);
    }

    await _saveExcelFile(excel, 'Outstanding_Payments');
  }

  static Future<void> _saveExcelFile(Excel excel, String baseName) async {
    final bytes = excel.encode();
    if (bytes == null) return;

    final todayStr = AppFormatters.formatDateShort(DateTime.now()).replaceAll('/', '_');
    final defaultFileName = '${baseName}_$todayStr.xlsx';

    final outputPath = await FilePicker.saveFile(
      dialogTitle: 'تصدير تقرير Excel',
      fileName: defaultFileName,
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );

    if (outputPath != null) {
      final file = File(outputPath);
      await file.writeAsBytes(bytes);
    }
  }
}

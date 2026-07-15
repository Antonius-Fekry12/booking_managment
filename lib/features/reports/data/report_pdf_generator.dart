import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../core/utils/formatters.dart';
import '../../../database/app_database.dart';
import '../../../core/di/service_locator.dart';

class ReportPdfGenerator {
  static const primaryColor = PdfColor.fromInt(0xFF1B4B6B);
  static const lightBg = PdfColor.fromInt(0xFFF8FAFC);
  static const borderColor = PdfColor.fromInt(0xFFE2E8F0);
  static const successColor = PdfColor.fromInt(0xFF22C55E);
  static const warningColor = PdfColor.fromInt(0xFFF59E0B);
  static const white70 = PdfColor.fromInt(0xB0FFFFFF);

  static Future<pw.Font> _loadRegularFont() async {
    final fontData = await rootBundle.load("assets/fonts/Cairo-Regular.ttf");
    return pw.Font.ttf(fontData);
  }

  static Future<pw.Font> _loadBoldFont() async {
    final fontData = await rootBundle.load("assets/fonts/Cairo-Bold.ttf");
    return pw.Font.ttf(fontData);
  }

  static Future<String> _getStudioName() async {
    return await sl<AppDatabase>().getSetting('studio_name') ?? 'Tomas Gallery';
  }

  /// Saves the PDF to `Documents/StudioReports/<fileName>`.
  /// Returns the saved file path on success, throws on failure.
  static Future<String> _savePdf(pw.Document pdf, String fileName) async {
    final bytes = await pdf.save();
    final docsDir = await getApplicationDocumentsDirectory();
    final reportsDir = Directory(p.join(docsDir.path, 'TomasGalleryReports'));
    if (!await reportsDir.exists()) {
      await reportsDir.create(recursive: true);
    }
    final filePath = p.join(reportsDir.path, fileName);
    final file = File(filePath);
    await file.writeAsBytes(bytes);
    return filePath;
  }



  // ── 1. Daily Report PDF ──────────────────────────────────────────────────
  static Future<String> generateDailyReport({
    required BuildContext context,
    required List<Booking> bookings,
    required List<Payment> payments,
    required Map<int, Customer> customers,
    required double revenue,
    required double collected,
    required int count,
  }) async {
    final ttfRegular = await _loadRegularFont();
    final ttfBold = await _loadBoldFont();
    final studioName = await _getStudioName();
    final todayStr = AppFormatters.formatDateShort(DateTime.now());

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        theme: pw.ThemeData.withFont(base: ttfRegular, bold: ttfBold),
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (pw.Context pdfContext) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildHeader(studioName, 'تقرير الإيرادات اليومي', todayStr),
            pw.SizedBox(height: 24),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildStatCard('إجمالي إيراد الحجوزات', '${revenue.toStringAsFixed(2)} ج.م', successColor),
                _buildStatCard('إجمالي المبالغ المحصلة', '${collected.toStringAsFixed(2)} ج.م', primaryColor),
                _buildStatCard('عدد حجوزات اليوم', '$count', warningColor),
              ],
            ),
            pw.SizedBox(height: 24),
            pw.Text('حجوزات اليوم:', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: primaryColor)),
            pw.SizedBox(height: 8),
            _buildBookingsTable(bookings, customers),
            pw.SizedBox(height: 24),
            pw.Text('مدفوعات اليوم:', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: primaryColor)),
            pw.SizedBox(height: 8),
            _buildPaymentsTable(payments, bookings, customers),
          ],
        ),
      ),
    );

    final todayFilename = todayStr.replaceAll('/', '_');
    return _savePdf(pdf, 'التقرير_اليومي_$todayFilename.pdf');
  }

  // ── 2. Monthly Report PDF ────────────────────────────────────────────────
  static Future<String> generateMonthlyReport({
    required BuildContext context,
    required List<Payment> payments,
    required double currentMonthRevenue,
    required double previousMonthRevenue,
    required double diffPct,
  }) async {
    final ttfRegular = await _loadRegularFont();
    final ttfBold = await _loadBoldFont();
    final studioName = await _getStudioName();
    final todayStr = AppFormatters.formatDateShort(DateTime.now());

    final now = DateTime.now();
    final monthStr = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        theme: pw.ThemeData.withFont(base: ttfRegular, bold: ttfBold),
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (pw.Context pdfContext) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildHeader(studioName, 'تقرير الإيرادات الشهري', todayStr),
            pw.SizedBox(height: 24),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildStatCard('إيراد الشهر الحالي', '${currentMonthRevenue.toStringAsFixed(2)} ج.م', successColor),
                _buildStatCard('إيراد الشهر السابق', '${previousMonthRevenue.toStringAsFixed(2)} ج.م', primaryColor),
                _buildStatCard(
                  'نسبة التغير عن الشهر السابق',
                  '${diffPct >= 0 ? '+' : ''}${diffPct.toStringAsFixed(1)}%',
                  diffPct >= 0 ? successColor : PdfColor.fromInt(0xFFEF4444),
                ),
              ],
            ),
            pw.SizedBox(height: 24),
            pw.Text('تفاصيل المدفوعات المستلمة هذا الشهر:', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: primaryColor)),
            pw.SizedBox(height: 8),
            _buildPaymentsTable(payments, [], {}),
          ],
        ),
      ),
    );

    return _savePdf(pdf, 'التقرير_الشهري_$monthStr.pdf');
  }

  // ── 3. Outstanding Payments PDF ──────────────────────────────────────────
  static Future<String> generateOutstandingReport({
    required BuildContext context,
    required List<Booking> bookings,
    required Map<int, Customer> customers,
    String facebookPage = '',
    String instagramAccount = '',
  }) async {
    final ttfRegular = await _loadRegularFont();
    final ttfBold = await _loadBoldFont();
    final studioName = await _getStudioName();
    final todayStr = AppFormatters.formatDateShort(DateTime.now());

    final totalOutstanding = bookings.fold(0.0, (sum, b) => sum + b.remainingAmount);

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        theme: pw.ThemeData.withFont(base: ttfRegular, bold: ttfBold),
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (pw.Context pdfContext) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildHeader(studioName, 'تقرير المبالغ المستحقة المعلقة', todayStr),
            pw.SizedBox(height: 24),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: lightBg,
                border: pw.Border.all(color: borderColor, width: 1),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('إجمالي المبالغ المستحقة المطلوبة:', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                  pw.Text('${totalOutstanding.toStringAsFixed(2)} ج.م', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFFEF4444))),
                ],
              ),
            ),
            pw.SizedBox(height: 24),
            pw.Text('قائمة الحجوزات المعلقة الدفع:', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: primaryColor)),
            pw.SizedBox(height: 8),
            _buildOutstandingTable(bookings, customers),
            pw.Spacer(),
            if (facebookPage.isNotEmpty || instagramAccount.isNotEmpty)
              _buildSocialFooter(facebookPage, instagramAccount),
          ],
        ),
      ),
    );

    final todayFilename = todayStr.replaceAll('/', '_');
    return _savePdf(pdf, 'تقرير_المدفوعات_المعلقة_$todayFilename.pdf');
  }

  // ── Helper UI Builders ────────────────────────────────────────────────────
  static pw.Widget _buildHeader(String studioName, String title, String dateStr) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: const pw.BoxDecoration(
        color: primaryColor,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(studioName, style: pw.TextStyle(color: PdfColors.white, fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 4),
              pw.Text(title, style: const pw.TextStyle(color: white70, fontSize: 12)),
            ],
          ),
          pw.Text('تاريخ التقارير: $dateStr', style: const pw.TextStyle(color: white70, fontSize: 11)),
        ],
      ),
    );
  }

  static pw.Widget _buildStatCard(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        margin: const pw.EdgeInsets.symmetric(horizontal: 4),
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: lightBg,
          border: pw.Border.all(color: borderColor, width: 1),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: PdfColor.fromInt(0xFF64748B))),
            pw.SizedBox(height: 4),
            pw.Text(value, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _buildBookingsTable(List<Booking> list, Map<int, Customer> customers) {
    if (list.isEmpty) {
      return pw.Text('لا توجد حجوزات مسجلة اليوم.', style: const pw.TextStyle(fontSize: 11));
    }

    final headers = ['رقم الحجز', 'العميل', 'المناسبة', 'الإجمالي', 'المدفوع', 'المتبقي'];

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: list.map((b) {
        final c = customers[b.customerId];
        return [
          b.bookingNumber,
          c?.name ?? '',
          b.eventType,
          '${b.totalAmount} ج.م',
          '${b.paidAmount} ج.م',
          '${b.remainingAmount} ج.م',
        ];
      }).toList(),
      border: pw.TableBorder.all(color: borderColor, width: 0.5),
      headerStyle: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold),
      headerDecoration: const pw.BoxDecoration(color: primaryColor),
      cellAlignment: pw.Alignment.centerRight,
      cellPadding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 8),
    );
  }

  static pw.Widget _buildPaymentsTable(List<Payment> list, List<Booking> bookings, Map<int, Customer> customers) {
    if (list.isEmpty) {
      return pw.Text('لا توجد مدفوعات مسجلة.', style: const pw.TextStyle(fontSize: 11));
    }

    final headers = ['التاريخ والوقت', 'رقم الحجز', 'اسم العميل', 'المبلغ', 'طريقة الدفع'];

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: list.map((p) {
        String bookingNum = 'حساب عام';
        String customerName = '-';

        if (bookings.isNotEmpty) {
          final booking = bookings.firstWhere((b) => b.id == p.bookingId, orElse: () => bookings.first);
          if (booking.id == p.bookingId) {
            bookingNum = booking.bookingNumber;
            final c = customers[booking.customerId];
            customerName = c?.name ?? '';
          }
        }

        return [
          AppFormatters.formatDateTimeShort(p.paymentDate),
          bookingNum,
          customerName,
          '${p.amount} ج.م',
          p.paymentMethod == 'cash'
              ? 'نقدي'
              : p.paymentMethod == 'card'
                  ? 'بطاقة'
                  : 'تحويل بنكي',
        ];
      }).toList(),
      border: pw.TableBorder.all(color: borderColor, width: 0.5),
      headerStyle: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold),
      headerDecoration: const pw.BoxDecoration(color: primaryColor),
      cellAlignment: pw.Alignment.centerRight,
      cellPadding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 8),
    );
  }

  static pw.Widget _buildOutstandingTable(List<Booking> list, Map<int, Customer> customers) {
    if (list.isEmpty) {
      return pw.Text('لا توجد حجوزات معلقة متبقية.', style: const pw.TextStyle(fontSize: 11));
    }

    final headers = ['رقم الحجز', 'اسم العميل', 'رقم الهاتف', 'الإجمالي', 'المدفوع', 'المتبقي'];

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: list.map((b) {
        final c = customers[b.customerId];
        return [
          b.bookingNumber,
          c?.name ?? '-',
          c?.phone ?? '-',
          '${b.totalAmount.toStringAsFixed(2)} ج.م',
          '${b.paidAmount.toStringAsFixed(2)} ج.م',
          '${b.remainingAmount.toStringAsFixed(2)} ج.م',
        ];
      }).toList(),
      border: pw.TableBorder.all(color: borderColor, width: 0.5),
      headerStyle: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 10),
      headerDecoration: const pw.BoxDecoration(color: primaryColor),
      cellAlignment: pw.Alignment.centerRight,
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellPadding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 6),
    );
  }

  // ── Social Footer ─────────────────────────────────────────────────────────
  static pw.Widget _buildSocialFooter(String facebookPage, String instagramAccount) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: const pw.BoxDecoration(
        color: lightBg,
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          if (facebookPage.isNotEmpty) ...[  
            pw.Text('📘 ', style: const pw.TextStyle(fontSize: 10)),
            pw.Text(facebookPage, style: const pw.TextStyle(fontSize: 10, color: PdfColor.fromInt(0xFF1877F2))),
            if (instagramAccount.isNotEmpty)
              pw.Text('   |   ', style: const pw.TextStyle(fontSize: 10, color: PdfColor.fromInt(0xFF94A3B8))),
          ],
          if (instagramAccount.isNotEmpty) ...[  
            pw.Text('📷 ', style: const pw.TextStyle(fontSize: 10)),
            pw.Text(instagramAccount, style: const pw.TextStyle(fontSize: 10, color: PdfColor.fromInt(0xFFE1306C))),
          ],
        ],
      ),
    );
  }
}

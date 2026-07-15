import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart' as mt;
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/utils/formatters.dart';
import '../../database/app_database.dart';
import '../../core/di/service_locator.dart';

class InvoiceGenerator {
  static Future<void> generate({
    required mt.BuildContext context,
    required Booking booking,
    required Customer customer,
    required List<BookingService> services,
    required List<Payment> payments,
  }) async {
    final fontData = await rootBundle.load("assets/fonts/Cairo-Regular.ttf");
    final ttfRegular = pw.Font.ttf(fontData);

    final boldFontData = await rootBundle.load("assets/fonts/Cairo-Bold.ttf");
    final ttfBold = pw.Font.ttf(boldFontData);
    final facebookBytes =
        (await rootBundle.load('assets/images/communication.png'))
            .buffer
            .asUint8List();

    final instagramBytes =
        (await rootBundle.load('assets/images/instagram.png'))
            .buffer
            .asUint8List();

    final facebookImage = pw.MemoryImage(facebookBytes);
    final instagramImage = pw.MemoryImage(instagramBytes);

    final db = sl<AppDatabase>();
    final catalog = await db.getAllServicesCatalogIncludeInactive();
    final servicePrices = {for (var item in catalog) item.name: item.price};

    // Load Studio Profile settings
    final studioName = await db.getSetting('studio_name') ?? 'Tomas Gallery';
    final ownerName = await db.getSetting('owner_name') ?? '';
    final phone = await db.getSetting('phone_number') ?? '';
    final email = await db.getSetting('email') ?? '';
    final address = await db.getSetting('address') ?? '';
    final logoPath = await db.getSetting('logo_path') ?? '';
    final facebookPage = await db.getSetting('facebook_page') ?? '';
    final instagramAccount = await db.getSetting('instagram_account') ?? '';

    pw.MemoryImage? logoImage;
    if (logoPath.isNotEmpty) {
      try {
        final logoFile = File(logoPath);
        if (await logoFile.exists()) {
          final logoBytes = await logoFile.readAsBytes();
          logoImage = pw.MemoryImage(logoBytes);
        }
      } catch (e) {
        debugPrint("Failed to load custom studio logo: $e");
      }
    }

    if (logoImage == null) {
      try {
        final logoData =
            await rootBundle.load("assets/images/logo_invoice.png");
        final logoBytes = logoData.buffer.asUint8List();
        logoImage = pw.MemoryImage(logoBytes);
      } catch (e) {
        debugPrint("Failed to load invoice logo: $e");
      }
    }

    final pdf = pw.Document();

    // Build the PDF page
    pdf.addPage(
      pw.Page(
        theme: pw.ThemeData.withFont(
          base: ttfRegular,
          bold: ttfBold,
        ),
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (context) => pw.FittedBox(
          fit: pw.BoxFit.scaleDown,
          child: pw.SizedBox(
            width: PdfPageFormat.a4.availableWidth,
            child: _buildInvoicePage(
              context,
              booking: booking,
              customer: customer,
              services: services,
              payments: payments,
              servicePrices: servicePrices,
              catalog: catalog,
              logoImage: logoImage,
              studioName: studioName,
              ownerName: ownerName,
              phone: phone,
              email: email,
              address: address,
              facebookPage: facebookPage,
              instagramAccount: instagramAccount,
              facebookImage: facebookImage,
              instagramImage: instagramImage,
            ),
          ),
        ),
      ),
    );

    // Show print preview / save dialog
    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'فاتورة_${booking.bookingNumber}',
    );
  }

  static pw.Widget _buildInvoicePage(
    pw.Context context, {
    required Booking booking,
    required Customer customer,
    required List<BookingService> services,
    required List<Payment> payments,
    required Map<String, double> servicePrices,
    required List<ServiceCatalog> catalog,
    pw.MemoryImage? logoImage,
    required String studioName,
    required String ownerName,
    required String phone,
    required String email,
    required String address,
    String facebookPage = '',
    String instagramAccount = '',
    required pw.MemoryImage facebookImage,
    required pw.MemoryImage instagramImage,
  }) {
    const primaryColor = PdfColor.fromInt(0xFF1B4B6B);
    const lightBg = PdfColor.fromInt(0xFFF8FAFC);
    const borderColor = PdfColor.fromInt(0xFFE2E8F0);
    const successColor = PdfColor.fromInt(0xFF22C55E);
    const dangerColor = PdfColor.fromInt(0xFFEF4444);
    const white70 = PdfColor.fromInt(0xB0FFFFFF);

    double getServicePrice(String serviceName) {
      if (servicePrices.containsKey(serviceName)) {
        return servicePrices[serviceName]!;
      }
      for (final item in catalog) {
        if (item.name == serviceName) {
          return item.price;
        }
      }
      final serviceTypeKey = AppConstants.serviceTypes.firstWhere(
        (element) =>
            element['key'] == serviceName || element['label'] == serviceName,
        orElse: () => <String, String>{},
      );
      if (serviceTypeKey.isNotEmpty) {
        final label = serviceTypeKey['label']!;
        if (servicePrices.containsKey(label)) {
          return servicePrices[label]!;
        }
      }
      return 0.0;
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Header
        pw.Container(
          padding: const pw.EdgeInsets.all(24),
          decoration: const pw.BoxDecoration(
            color: primaryColor,
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(12)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'فاتورة حجز',
                    style: const pw.TextStyle(
                      color: white70,
                      fontSize: 14,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    booking.bookingNumber,
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 22,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'تاريخ الفاتورة: ${AppFormatters.formatDateShort(DateTime.now())}',
                    style: const pw.TextStyle(
                      color: white70,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  if (logoImage != null) ...[
                    pw.Image(logoImage, width: 44, height: 44),
                    pw.SizedBox(height: 6),
                  ],
                  pw.Text(
                    studioName,
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 15,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (phone.isNotEmpty) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'هاتف: $phone',
                      style: const pw.TextStyle(color: white70, fontSize: 9),
                    ),
                  ],
                  if (address.isNotEmpty) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'العنوان: $address',
                      style: const pw.TextStyle(color: white70, fontSize: 9),
                    ),
                  ],
                  pw.SizedBox(height: 4),
                  if (booking.createdBy != null) ...[
                    pw.Text(
                      'تم بواسطة: ${booking.createdBy}',
                      style: const pw.TextStyle(
                        color: white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 24),

        // Customer + Booking info row
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Customer
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: lightBg,
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(8)),
                  border: pw.Border.all(color: borderColor),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('بيانات العميل',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold, fontSize: 13)),
                    pw.SizedBox(height: 8),
                    _infoRow('الاسم', customer.name),
                    pw.SizedBox(height: 4),
                    _infoRow('الهاتف', customer.phone),
                    if (customer.social != null) ...[
                      pw.SizedBox(height: 4),
                      _infoRow('التواصل', customer.social!),
                    ],
                  ],
                ),
              ),
            ),
            pw.SizedBox(width: 12),
            // Booking info
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: lightBg,
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(8)),
                  border: pw.Border.all(color: borderColor),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('تفاصيل الحجز',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold, fontSize: 13)),
                    pw.SizedBox(height: 8),
                    _infoRow('تاريخ المناسبة',
                        AppFormatters.formatDate(booking.bookingDate)),
                    pw.SizedBox(height: 4),
                    _infoRow('نوع المناسبة',
                        AppConstants.getEventLabel(booking.eventType)),
                    if (booking.venue != null) ...[
                      pw.SizedBox(height: 4),
                      _infoRow('الموقع', booking.venue!),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 20),

        // Services
        if (services.isNotEmpty) ...[
          pw.Text('الخدمات المختارة والأسعار',
              style:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)),
          pw.SizedBox(height: 8),
          pw.Container(
            decoration: pw.BoxDecoration(
              color: lightBg,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              border: pw.Border.all(color: borderColor),
            ),
            child: pw.Column(
              children: List.generate(services.length, (index) {
                final s = services[index];
                final label = AppConstants.getServiceLabel(s.serviceName);
                final price = getServicePrice(s.serviceName);
                return pw.Column(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(label,
                              style: const pw.TextStyle(fontSize: 11)),
                          pw.Text('${price.toStringAsFixed(0)} ج.م',
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 11)),
                        ],
                      ),
                    ),
                    if (index < services.length - 1)
                      pw.Divider(color: borderColor, height: 1, thickness: 0.5),
                  ],
                );
              }),
            ),
          ),
          pw.SizedBox(height: 20),
        ],

        // Payments table
        pw.Text('سجل الدفعات',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: borderColor, width: 0.5),
          columnWidths: const {
            0: pw.FlexColumnWidth(2),
            1: pw.FlexColumnWidth(2),
            2: pw.FlexColumnWidth(3),
          },
          children: [
            // Header
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: primaryColor),
              children: [
                _tableCell('المبلغ', isHeader: true),
                _tableCell('طريقة الدفع', isHeader: true),
                _tableCell('التاريخ', isHeader: true),
              ],
            ),
            // Rows
            ...payments.map(
              (p) => pw.TableRow(
                decoration: const pw.BoxDecoration(color: lightBg),
                children: [
                  _tableCell('${p.amount.toStringAsFixed(0)} ج.م'),
                  _tableCell(
                      AppConstants.getPaymentMethodLabel(p.paymentMethod)),
                  _tableCell(AppFormatters.formatDateShort(p.paymentDate)),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 20),

        // Financial summary
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            pw.Container(
              width: 280,
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: lightBg,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                border: pw.Border.all(color: borderColor),
              ),
              child: pw.Builder(builder: (context) {
                // Calculate services total from catalog prices
                final servicesTotal = services.fold<double>(
                  0.0,
                  (sum, s) => sum + getServicePrice(s.serviceName),
                );
                final adminFees = booking.adminFees;
                final discountAmount = booking.discountAmount;
                final totalPaid = payments.fold<double>(0.0, (s, p) => s + p.amount);
                final overpayment = (totalPaid - booking.totalAmount).clamp(0.0, double.infinity);
                const warningColor = PdfColor.fromInt(0xFFF59E0B);

                return pw.Column(
                  children: [
                    _summaryRow('إجمالي الخدمات',
                        '${servicesTotal.toStringAsFixed(0)} ج.م'),
                    if (adminFees > 0) ...[
                      pw.Divider(color: borderColor, height: 8),
                      _summaryRow('رسوم إدارية',
                          '+ ${adminFees.toStringAsFixed(0)} ج.م'),
                    ],
                    if (discountAmount > 0) ...[
                      pw.Divider(color: borderColor, height: 8),
                      _summaryRow('خصم',
                          '- ${discountAmount.toStringAsFixed(0)} ج.م',
                          valueColor: successColor),
                    ],
                    pw.Divider(color: borderColor, height: 12),
                    _summaryRow('الإجمالي النهائي',
                        '${booking.totalAmount.toStringAsFixed(0)} ج.م',
                        isBold: true),
                    pw.Divider(color: borderColor, height: 8),
                    _summaryRow('المدفوع',
                        '${totalPaid.toStringAsFixed(0)} ج.م',
                        valueColor: successColor),
                    pw.Divider(color: borderColor, height: 8),
                    _summaryRow('المتبقي',
                        '${booking.remainingAmount.toStringAsFixed(0)} ج.م',
                        valueColor: dangerColor, isBold: true),
                    if (overpayment > 0) ...[
                      pw.Divider(color: borderColor, height: 8),
                      _summaryRow(
                        'دفع زيادة',
                        '+ ${overpayment.toStringAsFixed(0)} ج.م',
                        valueColor: warningColor,
                        isBold: true,
                      ),
                    ],
                  ],
                );
              }),
            ),
          ],
        ),
        pw.SizedBox(height: 24),


        // Footer
        pw.Divider(color: borderColor),
        pw.SizedBox(height: 8),

        pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              if (booking.createdBy != null)
                pw.Text(
                  'الحجز تم بواسطة: ${booking.createdBy}',
                  style: const pw.TextStyle(
                      color: PdfColors.grey600, fontSize: 10),
                )
              else
                pw.SizedBox(),
              pw.Text(
                'شكراً لاختياركم $studioName • هذه الفاتورة صادرة إلكترونياً',
                style:
                    const pw.TextStyle(color: PdfColors.grey600, fontSize: 10),
              ),
            ],
          ),
        ),
        // Social media row
        if (facebookPage.isNotEmpty || instagramAccount.isNotEmpty) ...[
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              if (facebookPage.isNotEmpty) ...[
                pw.Row(
                  children: [
                    pw.Image(facebookImage, width: 20, height: 20),
                    pw.Text(
                      '  $facebookPage',
                      style: const pw.TextStyle(
                          color: PdfColor.fromInt(0xFF1877F2), fontSize: 10),
                    ),
                  ],
                ),
                if (instagramAccount.isNotEmpty)
                  pw.Text(
                    '   |   ',
                    style: const pw.TextStyle(
                        color: PdfColors.grey400, fontSize: 10),
                  ),
              ],
              if (instagramAccount.isNotEmpty)
                pw.Row(
                  children: [
                    pw.Image(instagramImage, width: 20, height: 20),
                    pw.Text(
                      '  $instagramAccount',
                      style: const pw.TextStyle(
                          color: PdfColor.fromInt(0xFFE1306C), fontSize: 10),
                    ),
                  ],
                ),
            ],
          ),
        ],
        // Developer branding — always visible
        pw.SizedBox(height: 8),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 12),
          decoration: const pw.BoxDecoration(
            color: PdfColor.fromInt(0xFFF1F5F9),
          ),
          child: pw.Directionality(
            textDirection: pw.TextDirection.ltr,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'System Developed by ',
                  style:
                      const pw.TextStyle(color: PdfColors.grey600, fontSize: 8),
                ),
                pw.Text(
                  'Y&A Digital',
                  style: pw.TextStyle(
                      color: const PdfColor.fromInt(0xFF1B4B6B),
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  '  |  01228868123',
                  style:
                      const pw.TextStyle(color: PdfColors.grey600, fontSize: 8),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _infoRow(String label, String value) {
    return pw.Row(
      children: [
        pw.Text('$label: ',
            style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 11)),
        pw.Text(value,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
      ],
    );
  }

  static pw.Widget _tableCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: isHeader ? PdfColors.white : PdfColors.black,
          fontSize: 11,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget _summaryRow(
    String label,
    String value, {
    PdfColor? valueColor,
    bool isBold = false,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label,
            style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 12)),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: isBold ? 14 : 12,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: valueColor ?? PdfColors.black,
          ),
        ),
      ],
    );
  }
}

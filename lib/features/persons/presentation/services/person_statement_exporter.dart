import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/persons/domain/entities/person_detail_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

abstract final class PersonStatementExporter {
  static Future<void> sharePdf(PersonDetailEntity detail) async {
    final bytes = await buildReportBytes(detail);
    final safeName = detail.person.name.trim().replaceAll(RegExp(r'\s+'), '_');
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'person_statement_$safeName.pdf',
    );
  }

  static Future<void> shareImage(PersonDetailEntity detail) async {
    final pdfBytes = await buildReportBytes(detail);
    final safeName = detail.person.name.trim().replaceAll(RegExp(r'\s+'), '_');
    final files = <XFile>[];
    var pageIdx = 1;
    await for (final page in Printing.raster(pdfBytes, dpi: 180)) {
      final pngBytes = await page.toPng();
      files.add(
        XFile.fromData(
          pngBytes,
          mimeType: 'image/png',
          name: 'person_statement_${safeName}_p$pageIdx.png',
        ),
      );
      pageIdx++;
    }
    if (files.isNotEmpty) {
      await Share.shareXFiles(
        files,
        text: 'صورت‌حساب دفتر معین ${detail.person.name}',
      );
    }
  }

  static Future<Uint8List> buildReportBytes(PersonDetailEntity detail) async {
    final regularData = await rootBundle.load(
      'assets/fonts/IRANSansXFaNum-Regular.ttf',
    );
    final boldData = await rootBundle.load(
      'assets/fonts/IRANSansXFaNum-Bold.ttf',
    );
    final regularFont = pw.Font.ttf(regularData);
    final boldFont = pw.Font.ttf(boldData);

    final person = detail.person;
    final today = JalaliDateUtils.todayJalali();
    final net = detail.netBalance;
    final netStatus = net > 0
        ? 'طلبکار هستید (${CurrencyFormatter.format(net)})'
        : net < 0
            ? 'بدهکار هستید (${CurrencyFormatter.format(net.abs())})'
            : 'حساب تسویه است';

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: regularFont,
        bold: boldFont,
      ),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'صورت‌حساب دفتر معین: ${person.name}',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'گروه: ${person.group.label}  •  تاریخ گزارش: ${JalaliDateUtils.formatJalali(today)}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                if (person.phone != null && person.phone!.isNotEmpty) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'شماره تماس: ${JalaliDateUtils.toPersianDigits(person.phone!)}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
                if (person.cardNumber != null &&
                    person.cardNumber!.isNotEmpty) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'شماره کارت: ${JalaliDateUtils.toPersianDigits(person.cardNumber!)}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
                if (person.iban != null && person.iban!.isNotEmpty) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'شماره شبا: ${person.iban!}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
                pw.SizedBox(height: 10),
                pw.Text(
                  'وضعیت تراز خالص دوره جاری: $netStatus',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: net > 0
                        ? PdfColors.green800
                        : net < 0
                            ? PdfColors.red800
                            : PdfColors.grey800,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'جمع بدهی‌ها: ${CurrencyFormatter.format(detail.openDebtIncreasesTotal)}  |  جمع طلب‌ها: ${CurrencyFormatter.format(detail.openCreditIncreasesTotal)}  |  تسویه‌ها: ${CurrencyFormatter.format(detail.openSettlementsTotal)}',
                  style: const pw.TextStyle(
                    fontSize: 9.5,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            'رویدادهای دوره جاری (${JalaliDateUtils.toPersianDigits(detail.openEntries.length.toString())} مورد)',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (detail.openEntries.isEmpty)
            pw.Text(
              'رویداد بازی در این دوره ثبت نشده است.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            )
          else
            _buildEntriesTable(context, detail.openEntries),
          if (detail.closedPeriods.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              'تاریخچه دوره‌های تسویه‌شده (${JalaliDateUtils.toPersianDigits(detail.closedPeriods.length.toString())} دوره)',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            for (final cp in detail.closedPeriods) ...[
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 8),
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'تسویه در تاریخ ${JalaliDateUtils.formatEpoch(cp.settledAt)} • ${JalaliDateUtils.toPersianDigits(cp.entries.length.toString())} رویداد • گردش دوره: ${CurrencyFormatter.format(cp.totalCreditTurnover)}',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (cp.note != null && cp.note!.isNotEmpty)
                      pw.Text(
                        'یادداشت: ${cp.note!}',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildEntriesTable(
    pw.Context context,
    List<PersonEntryEntity> entries,
  ) {
    return pw.TableHelper.fromTextArray(
      context: context,
      headerStyle: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        fontSize: 9.5,
      ),
      cellStyle: const pw.TextStyle(fontSize: 9),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
      cellAlignment: pw.Alignment.center,
      headers: ['تاریخ', 'عملیات', 'عنوان و اقلام', 'مبلغ (تومان)', 'کد پیگیری'],
      data: entries.map((entry) {
        final itemsText = entry.items.isEmpty
            ? ''
            : '\n${entry.items.map((i) => '• ${i.itemTitle}: ${CurrencyFormatter.format(i.itemAmount, withCurrency: false)}').join('\n')}';
        final dueText = entry.dueDate == null
            ? ''
            : '\nوعده: ${JalaliDateUtils.formatEpoch(entry.dueDate!)}';
        final sign = entry.signedAmount >= 0 ? '+' : '-';
        return [
          JalaliDateUtils.formatEpoch(entry.entryDate),
          entry.type.label,
          '${entry.title}$dueText$itemsText',
          '$sign ${CurrencyFormatter.format(entry.amount, withCurrency: false)}',
          entry.trackingCode != null && entry.trackingCode!.isNotEmpty
              ? JalaliDateUtils.toPersianDigits(entry.trackingCode!)
              : '—',
        ];
      }).toList(),
    );
  }
}

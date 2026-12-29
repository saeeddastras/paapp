import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

abstract final class InstallmentPdfExporter {
  static Future<void> sharePlanReport(
    InstallmentPlanSummaryEntity summary, {
    String? linkedPersonName,
    String? defaultAccountTitle,
  }) async {
    final bytes = await buildReportBytes(
      summary,
      linkedPersonName: linkedPersonName,
      defaultAccountTitle: defaultAccountTitle,
    );
    final safeTitle = summary.plan.title.replaceAll(RegExp(r'\s+'), '_');
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'installments_$safeTitle.pdf',
    );
  }

  static Future<Uint8List> buildReportBytes(
    InstallmentPlanSummaryEntity summary, {
    String? linkedPersonName,
    String? defaultAccountTitle,
  }) async {
    final regularData = await rootBundle.load(
      'assets/fonts/IRANSansXFaNum-Regular.ttf',
    );
    final boldData = await rootBundle.load(
      'assets/fonts/IRANSansXFaNum-Bold.ttf',
    );
    final regularFont = pw.Font.ttf(regularData);
    final boldFont = pw.Font.ttf(boldData);

    final plan = summary.plan;
    final today = JalaliDateUtils.todayJalali();
    final showSayadiCol = plan.isChequeBased ||
        summary.installments
            .any((i) => (i.chequeSayadiId ?? '').trim().isNotEmpty);

    final guaranteesText = plan.effectiveGuarantees
        .map((g) {
          final namePart =
              (g.name != null && g.name!.isNotEmpty) ? ' (${g.name})' : '';
          return '${g.guaranteeType.label}$namePart';
        })
        .join('، ');

    final realCost = plan.realFinancingCost;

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
                  'کارنامه تعهد قسطی: ${plan.title}${plan.isCancelled ? ' (لغوشده)' : ''}',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  '${plan.category.providerLabel}: ${plan.providerName}  •  دسته: ${plan.category.label} (${plan.effectiveSubType.label})',
                  style: const pw.TextStyle(fontSize: 11),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'روش پرداخت: ${plan.paymentMethod.label}${defaultAccountTitle != null ? '  •  حساب پیش‌فرض: $defaultAccountTitle' : ''}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                if (plan.effectiveSupportsReferenceCode &&
                    plan.referenceCode != null &&
                    plan.referenceCode!.isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    '${plan.effectiveReferenceCodeLabel}: ${plan.referenceCode}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
                if (linkedPersonName != null &&
                    linkedPersonName.isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'شخص مرتبط: $linkedPersonName',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
                if (guaranteesText.isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'ضمانت‌ها: $guaranteesText',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'مبلغ کل اقساط: ${CurrencyFormatter.format(plan.totalAmount)}',
                    ),
                    pw.Text(
                      'پرداخت‌شده: ${CurrencyFormatter.format(summary.totalPaid)}',
                    ),
                    pw.Text(
                      'مانده: ${CurrencyFormatter.format(summary.totalRemaining)}',
                    ),
                  ],
                ),
                if (plan.principalAmount != null ||
                    plan.downPayment != null ||
                    plan.upfrontFee != null ||
                    plan.interestRate != null ||
                    realCost != null) ...[
                  pw.SizedBox(height: 6),
                  pw.Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      if (plan.principalAmount != null)
                        pw.Text(
                          '${plan.category.principalLabel}: ${CurrencyFormatter.format(plan.principalAmount!)}',
                          style: const pw.TextStyle(fontSize: 9.5),
                        ),
                      if (plan.downPayment != null && plan.downPayment! > 0)
                        pw.Text(
                          'پیش‌پرداخت: ${CurrencyFormatter.format(plan.downPayment!)}',
                          style: const pw.TextStyle(fontSize: 9.5),
                        ),
                      if (plan.upfrontFee != null && plan.upfrontFee! > 0)
                        pw.Text(
                          'کارمزد اولیه: ${CurrencyFormatter.format(plan.upfrontFee!)}',
                          style: const pw.TextStyle(fontSize: 9.5),
                        ),
                      if (plan.interestRate != null)
                        pw.Text(
                          'نرخ سود: ${JalaliDateUtils.toPersianDigits(plan.interestRate!.toString())}%',
                          style: const pw.TextStyle(fontSize: 9.5),
                        ),
                      if (realCost != null)
                        pw.Text(
                          'بهای تمام‌شده (هزینه اعتبار): ${CurrencyFormatter.format(realCost)}',
                          style: const pw.TextStyle(fontSize: 9.5),
                        ),
                    ],
                  ),
                ],
                pw.SizedBox(height: 6),
                pw.Text(
                  'پیشرفت: ${JalaliDateUtils.toPersianDigits('${summary.paidCount} از ${summary.totalCount}')} قسط  •  تاریخ گزارش: ${JalaliDateUtils.formatJalali(today)}',
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey700,
                  ),
                ),
                if (plan.note != null && plan.note!.trim().isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'یادداشت: ${plan.note!.trim()}',
                    style: const pw.TextStyle(
                      fontSize: 9.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            context: context,
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            cellAlignment: pw.Alignment.center,
            headers: [
              'ردیف',
              'سررسید',
              'مبلغ قسط',
              'پرداخت‌شده',
              'مانده',
              if (showSayadiCol) 'شناسه صیادی',
              'وضعیت',
            ],
            data: summary.installments.map((inst) {
              final status = inst.statusAt(today);
              final sayadi = (inst.chequeSayadiId ?? '').trim();
              return [
                JalaliDateUtils.toPersianDigits(
                  inst.installmentNumber.toString(),
                ),
                JalaliDateUtils.formatEpoch(inst.dueDate),
                CurrencyFormatter.format(inst.amount, withCurrency: false),
                CurrencyFormatter.format(inst.paidAmount, withCurrency: false),
                CurrencyFormatter.format(
                  inst.remainingAmount,
                  withCurrency: false,
                ),
                if (showSayadiCol)
                  sayadi.isNotEmpty
                      ? JalaliDateUtils.toPersianDigits(sayadi)
                      : '—',
                status.label,
              ];
            }).toList(),
          ),
        ],
      ),
    );

    return pdf.save();
  }
}

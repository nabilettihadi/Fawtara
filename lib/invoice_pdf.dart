import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'format.dart';
import 'l10n.dart';
import 'models.dart';

/// Représentation PDF lisible de la facture.
///
/// Note : dans les pays à clearance (Maroc, Italie...), seul le XML transmis à
/// la plateforme fait foi ; ce PDF est une copie de lecture pour le client.
class InvoicePdf {
  static const _accent = PdfColor.fromInt(0xFF1D4E89);

  /// [appLang] : langue de l'interface. Le PDF est produit en anglais si
  /// l'interface est en anglais, sinon en français (usage courant au Maroc).
  static Future<Uint8List> build(Invoice inv, {String appLang = 'fr'}) async {
    final lang = appLang == 'en' ? 'en' : 'fr';
    String t(String k, [Map<String, Object?> p = const {}]) => translate(lang, k, p);
    // Les espaces insécables fins (U+202F) ne sont pas dans toutes les polices.
    String m(double v) => money(v, inv.currency, lang: lang).replaceAll(' ', ' ').replaceAll(' ', ' ');

    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'));
    final label = docLabelIn(lang, inv);
    final doc = pw.Document(
      title: label,
      author: inv.seller.name,
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );
    final d = DateFormat('dd/MM/yyyy');
    final title = t(inv.isCreditNote ? 'pdf.creditNote' : 'pdf.invoice');

    pw.Widget party(String heading, Party p) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(heading, style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 9)),
        pw.SizedBox(height: 4),
        pw.Text(p.name, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        if (p.street.isNotEmpty) pw.Text(p.street),
        pw.Text([p.postalCode, p.city, p.country].where((e) => e.isNotEmpty).join(' ')),
        if (p.vatId.isNotEmpty) pw.Text(t('pdf.vatId', {'v': p.vatId})),
        if (p.registrationId.isNotEmpty) pw.Text(t('pdf.regId', {'v': p.registrationId})),
      ],
    );

    const small = pw.TextStyle(fontSize: 8, color: PdfColors.grey600);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('${inv.seller.name} · $label', style: small),
            pw.Text(t('pdf.page', {'p': ctx.pageNumber, 'n': ctx.pagesCount}), style: small),
          ],
        ),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Text(
                  inv.seller.name,
                  style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _accent),
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    title,
                    style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: _accent),
                  ),
                  pw.Text(t('pdf.number', {'n': label})),
                  pw.Text(t('pdf.date', {'d': d.format(inv.issueDate)})),
                  pw.Text(t('pdf.due', {'d': d.format(inv.dueDate)})),
                  if (inv.precedingNumber.isNotEmpty) pw.Text(t('pdf.origin', {'n': inv.precedingNumber})),
                  if (inv.buyerReference.isNotEmpty) pw.Text(t('pdf.ref', {'r': inv.buyerReference})),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 24),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: party(t('pdf.seller'), inv.seller)),
              pw.SizedBox(width: 24),
              pw.Expanded(child: party(t('pdf.buyer'), inv.buyer)),
            ],
          ),
          pw.SizedBox(height: 24),
          pw.TableHelper.fromTextArray(
            headers: [t('pdf.col.desc'), t('pdf.col.qty'), t('pdf.col.price'), t('pdf.col.vat'), t('pdf.col.total')],
            data: [
              for (final l in inv.lines)
                [l.description, _qty(l.quantity), m(l.unitPrice), '${_qty(l.vatRate)} %', m(l.netAmount)],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: _accent),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignments: {
              1: pw.Alignment.centerRight,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
            columnWidths: {0: const pw.FlexColumnWidth(4)},
            border: null,
            rowDecoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.SizedBox(
              width: 260,
              child: pw.Column(
                children: [
                  for (final v in inv.vatBreakdown)
                    _totalRow(t('pdf.vatOn', {'r': _qty(v.rate), 'b': m(v.taxable)}), m(v.tax)),
                  _totalRow(t('pdf.net'), m(inv.totalNet)),
                  _totalRow(t('pdf.vat'), m(inv.totalVat)),
                  pw.Divider(color: _accent),
                  _totalRow(t(inv.isCreditNote ? 'pdf.creditTotal' : 'pdf.payable'), m(inv.totalGross), bold: true),
                ],
              ),
            ),
          ),
          if (inv.seller.iban.isNotEmpty && !inv.isCreditNote) ...[
            pw.SizedBox(height: 24),
            pw.Text(t('pdf.transfer'), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text(
              t('pdf.iban', {'v': inv.seller.iban}) + (inv.seller.bic.isNotEmpty ? '   BIC : ${inv.seller.bic}' : ''),
            ),
            pw.Text(t('pdf.payRef', {'v': label})),
          ],
          if (inv.note.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text(inv.note, style: const pw.TextStyle(fontSize: 9)),
          ],
        ],
      ),
    );
    return doc.save();
  }

  static String _qty(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  static pw.Widget _totalRow(String k, String v, {bool bold = false}) {
    final style = pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, fontSize: bold ? 12 : 10);
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(k, style: style),
          pw.Text(v, style: style),
        ],
      ),
    );
  }
}

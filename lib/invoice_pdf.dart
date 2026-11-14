import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'format.dart';
import 'models.dart';

/// Représentation PDF lisible de la facture.
///
/// Note : dans les pays à clearance (Maroc, Italie...), seul le XML transmis à
/// la plateforme fait foi ; ce PDF est une copie de lecture pour le client.
class InvoicePdf {
  static const _accent = PdfColor.fromInt(0xFF1D4E89);

  static String _m(double v, String cur) =>
      // Remplace les espaces insécables (non présents dans toutes les polices).
      money(v, cur).replaceAll(' ', ' ').replaceAll(' ', ' ');

  static Future<Uint8List> build(Invoice inv) async {
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'));
    final doc = pw.Document(
      title: docLabel(inv),
      author: inv.seller.name,
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );
    final cur = inv.currency;
    final d = DateFormat('dd/MM/yyyy');
    final title = inv.isCreditNote ? 'AVOIR' : 'FACTURE';

    pw.Widget party(String label, Party p) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 9)),
        pw.SizedBox(height: 4),
        pw.Text(p.name, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        if (p.street.isNotEmpty) pw.Text(p.street),
        pw.Text([p.postalCode, p.city, p.country].where((e) => e.isNotEmpty).join(' ')),
        if (p.vatId.isNotEmpty) pw.Text('TVA / ICE : ${p.vatId}'),
        if (p.registrationId.isNotEmpty) pw.Text('Immatriculation : ${p.registrationId}'),
      ],
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              '${inv.seller.name} · ${docLabel(inv)}',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
            pw.Text(
              'Page ${ctx.pageNumber}/${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
          ],
        ),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                inv.seller.name,
                style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _accent),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    title,
                    style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: _accent),
                  ),
                  pw.Text('N° ${docLabel(inv)}'),
                  pw.Text('Date : ${d.format(inv.issueDate)}'),
                  pw.Text('Échéance : ${d.format(inv.dueDate)}'),
                  if (inv.precedingNumber.isNotEmpty) pw.Text('Facture d\'origine : ${inv.precedingNumber}'),
                  if (inv.buyerReference.isNotEmpty) pw.Text('Réf. client : ${inv.buyerReference}'),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 24),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: party('ÉMETTEUR', inv.seller)),
              pw.SizedBox(width: 24),
              pw.Expanded(child: party('CLIENT', inv.buyer)),
            ],
          ),
          pw.SizedBox(height: 24),
          pw.TableHelper.fromTextArray(
            headers: ['Désignation', 'Qté', 'Prix unit. HT', 'TVA', 'Total HT'],
            data: [
              for (final l in inv.lines)
                [l.description, _qty(l.quantity), _m(l.unitPrice, cur), '${_qty(l.vatRate)} %', _m(l.netAmount, cur)],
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
              width: 240,
              child: pw.Column(
                children: [
                  for (final v in inv.vatBreakdown)
                    _totalRow('TVA ${_qty(v.rate)} % sur ${_m(v.taxable, cur)}', _m(v.tax, cur)),
                  _totalRow('Total HT', _m(inv.totalNet, cur)),
                  _totalRow('Total TVA', _m(inv.totalVat, cur)),
                  pw.Divider(color: _accent),
                  _totalRow(
                    inv.isCreditNote ? 'Total avoir TTC' : 'Net à payer TTC',
                    _m(inv.totalGross, cur),
                    bold: true,
                  ),
                ],
              ),
            ),
          ),
          if (inv.seller.iban.isNotEmpty && !inv.isCreditNote) ...[
            pw.SizedBox(height: 24),
            pw.Text('Paiement par virement', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text('IBAN / RIB : ${inv.seller.iban}${inv.seller.bic.isNotEmpty ? '   BIC : ${inv.seller.bic}' : ''}'),
            pw.Text('Référence à indiquer : ${docLabel(inv)}'),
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

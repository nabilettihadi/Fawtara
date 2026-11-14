import 'dart:convert';

import 'package:intl/intl.dart';

import 'models.dart';

/// Type d'opération soumis à e-reporting (ex : France — B2C et international).
enum ReportCategory { domesticB2B, b2c, crossBorderB2B }

ReportCategory categorize(Invoice inv) {
  if (!inv.buyer.isBusiness) return ReportCategory.b2c;
  if (inv.isCrossBorder) return ReportCategory.crossBorderB2B;
  return ReportCategory.domesticB2B;
}

String categoryLabel(ReportCategory c) => switch (c) {
  ReportCategory.domesticB2B => 'B2B domestique (e-invoicing)',
  ReportCategory.b2c => 'B2C (e-reporting)',
  ReportCategory.crossBorderB2B => 'B2B international (e-reporting)',
};

class ReportLine {
  final ReportCategory category;
  final double vatRate;
  int count = 0;
  double net = 0;
  double vat = 0;
  ReportLine(this.category, this.vatRate);
}

/// Agrège les factures émises d'une période en données de transaction
/// (montants HT et TVA par catégorie et par taux), base de l'e-reporting.
class EReport {
  final DateTime from;
  final DateTime to;
  final List<ReportLine> lines;
  EReport(this.from, this.to, this.lines);

  static EReport build(List<Invoice> invoices, DateTime from, DateTime to) {
    final map = <String, ReportLine>{};
    for (final inv in invoices) {
      if (inv.status == InvoiceStatus.draft) continue;
      if (inv.issueDate.isBefore(from) || inv.issueDate.isAfter(to)) continue;
      final cat = categorize(inv);
      for (final b in inv.vatBreakdown) {
        final line = map.putIfAbsent('${cat.name}|${b.rate}', () => ReportLine(cat, b.rate));
        line.count++;
        line.net = round2(line.net + inv.sign * b.taxable);
        line.vat = round2(line.vat + inv.sign * b.tax);
      }
    }
    final lines = map.values.toList()
      ..sort(
        (a, b) => a.category.index != b.category.index
            ? a.category.index.compareTo(b.category.index)
            : b.vatRate.compareTo(a.vatRate),
      );
    return EReport(from, to, lines);
  }

  /// Lignes soumises à e-reporting (hors B2B domestique, déjà couvert par l'e-invoicing).
  List<ReportLine> get reportable => lines.where((l) => l.category != ReportCategory.domesticB2B).toList();

  String toJson() {
    final d = DateFormat('yyyy-MM-dd');
    return const JsonEncoder.withIndent('  ').convert({
      'periode': {'debut': d.format(from), 'fin': d.format(to)},
      'transactions': reportable
          .map(
            (l) => {
              'categorie': l.category.name,
              'tauxTva': l.vatRate,
              'nombreFactures': l.count,
              'montantHt': l.net,
              'montantTva': l.vat,
            },
          )
          .toList(),
    });
  }
}

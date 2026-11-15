import 'models.dart';

class ValidationIssue {
  /// Identifiant de la règle (EN 16931 BR-xx, Peppol...). Sert aussi de clé de traduction `val.<rule>`.
  final String rule;
  final Map<String, Object> params;
  final bool blocking;
  const ValidationIssue(this.rule, {this.params = const {}, this.blocking = true});

  String get messageKey => 'val.$rule';
}

/// Sous-ensemble des règles métier EN 16931 (BR-xx) et Peppol (PEPPOL-xx),
/// vérifiées avant l'émission. Une validation complète (Schematron officiel)
/// reste nécessaire côté plateforme / point d'accès.
List<ValidationIssue> validateInvoice(Invoice inv) {
  final issues = <ValidationIssue>[];
  void err(String rule, [Map<String, Object> p = const {}]) => issues.add(ValidationIssue(rule, params: p));
  void warn(String rule) => issues.add(ValidationIssue(rule, blocking: false));

  if (inv.number.trim().isEmpty && inv.status != InvoiceStatus.draft) err('BR-02');
  if (inv.currency.length != 3) err('BR-05');
  if (inv.dueDate.isBefore(DateTime(inv.issueDate.year, inv.issueDate.month, inv.issueDate.day))) {
    warn('DUE');
  }

  if (inv.seller.name.trim().isEmpty) err('BR-06');
  if (inv.seller.country.length != 2) err('BR-09');
  if (inv.seller.vatId.trim().isEmpty) err('BR-S-02');
  if (inv.seller.endpointId.isEmpty && inv.seller.email.isEmpty) err('PEPPOL-R020');

  if (inv.buyer.name.trim().isEmpty) err('BR-07');
  if (inv.buyer.country.length != 2) err('BR-11');
  if (inv.buyer.isBusiness && inv.buyer.endpointId.isEmpty && inv.buyer.email.isEmpty) err('PEPPOL-R010');
  if (inv.isCrossBorder && !inv.buyer.isBusiness) warn('XB');

  if (inv.lines.isEmpty) err('BR-16');
  for (var i = 0; i < inv.lines.length; i++) {
    final l = inv.lines[i];
    final n = {'n': i + 1};
    if (l.description.trim().isEmpty) err('BR-25', n);
    if (l.quantity == 0) err('BR-22', n);
    if (l.unitPrice < 0) err('BR-27', n);
    if (l.vatRate < 0 || l.vatRate > 100) err('BR-S-05', n);
  }
  if (inv.totalGross < 0) err('BR-CO');
  if (inv.isCreditNote && inv.precedingNumber.trim().isEmpty) err('BR-55');

  final iban = inv.seller.iban.replaceAll(' ', '');
  if (iban.isNotEmpty && RegExp(r'^[A-Z]{2}').hasMatch(iban) && !ibanIsValid(iban)) err('IBAN');
  if (iban.isEmpty && !inv.isCreditNote) warn('BT-84');
  return issues;
}

bool canIssue(Invoice inv) => !validateInvoice(inv).any((i) => i.blocking);

/// Contrôle de la clé IBAN (ISO 13616, modulo 97).
bool ibanIsValid(String raw) {
  final iban = raw.replaceAll(' ', '').toUpperCase();
  if (!RegExp(r'^[A-Z]{2}\d{2}[A-Z0-9]{10,30}$').hasMatch(iban)) return false;
  final rearranged = iban.substring(4) + iban.substring(0, 4);
  var rem = 0;
  for (final ch in rearranged.codeUnits) {
    final v = ch >= 65 ? ch - 55 : ch - 48;
    for (final d in v.toString().codeUnits) {
      rem = (rem * 10 + d - 48) % 97;
    }
  }
  return rem == 1;
}

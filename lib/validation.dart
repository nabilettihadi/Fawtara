import 'models.dart';

class ValidationIssue {
  final String rule;
  final String message;
  final bool blocking;
  const ValidationIssue(this.rule, this.message, {this.blocking = true});
}

/// Sous-ensemble des règles métier EN 16931 (BR-xx) et Peppol (PEPPOL-xx),
/// vérifiées avant l'émission. Une validation complète (Schematron officiel)
/// reste nécessaire côté plateforme / point d'accès.
List<ValidationIssue> validateInvoice(Invoice inv) {
  final issues = <ValidationIssue>[];
  void err(String rule, String msg) => issues.add(ValidationIssue(rule, msg));
  void warn(String rule, String msg) => issues.add(ValidationIssue(rule, msg, blocking: false));

  if (inv.number.trim().isEmpty) err('BR-02', 'Numéro de facture obligatoire.');
  if (inv.currency.length != 3) err('BR-05', 'Code devise ISO 4217 invalide.');
  if (inv.dueDate.isBefore(DateTime(inv.issueDate.year, inv.issueDate.month, inv.issueDate.day))) {
    warn('DUE', 'L\'échéance est antérieure à la date d\'émission.');
  }

  if (inv.seller.name.trim().isEmpty) err('BR-06', 'Raison sociale du vendeur obligatoire.');
  if (inv.seller.country.length != 2) err('BR-09', 'Pays du vendeur obligatoire (code ISO à 2 lettres).');
  if (inv.seller.vatId.trim().isEmpty) {
    err('BR-S-02', 'N° TVA / ICE du vendeur obligatoire pour une facture avec TVA.');
  }
  if (inv.seller.endpointId.isEmpty && inv.seller.email.isEmpty) {
    err('PEPPOL-R020', 'Adresse électronique du vendeur (EndpointID) obligatoire.');
  }

  if (inv.buyer.name.trim().isEmpty) err('BR-07', 'Nom du client obligatoire.');
  if (inv.buyer.country.length != 2) err('BR-11', 'Pays du client obligatoire (code ISO à 2 lettres).');
  if (inv.buyer.isBusiness && inv.buyer.endpointId.isEmpty && inv.buyer.email.isEmpty) {
    err('PEPPOL-R010', 'Adresse électronique du client (EndpointID) obligatoire en B2B.');
  }
  if (inv.isCrossBorder && !inv.buyer.isBusiness) {
    warn('XB', 'Vente B2C internationale : à déclarer en e-reporting dans certains pays.');
  }

  if (inv.lines.isEmpty) err('BR-16', 'Au moins une ligne de facture est requise.');
  for (var i = 0; i < inv.lines.length; i++) {
    final l = inv.lines[i];
    final n = i + 1;
    if (l.description.trim().isEmpty) err('BR-25', 'Ligne $n : désignation obligatoire.');
    if (l.quantity == 0) err('BR-22', 'Ligne $n : quantité obligatoire.');
    if (l.unitPrice < 0) err('BR-27', 'Ligne $n : le prix unitaire ne peut pas être négatif.');
    if (l.vatRate < 0 || l.vatRate > 100) err('BR-S-05', 'Ligne $n : taux de TVA invalide.');
  }
  if (inv.totalGross < 0) err('BR-CO', 'Le total TTC est négatif : utilisez un avoir.');
  if (inv.isCreditNote && inv.precedingNumber.trim().isEmpty) {
    err('BR-55', 'Un avoir doit référencer la facture d\'origine.');
  }
  final iban = inv.seller.iban.replaceAll(' ', '');
  if (iban.isNotEmpty && RegExp(r'^[A-Z]{2}').hasMatch(iban) && !ibanIsValid(iban)) {
    err('IBAN', 'L\'IBAN du vendeur est invalide (clé de contrôle).');
  }
  if (iban.isEmpty && !inv.isCreditNote) {
    warn('BT-84', 'Aucun IBAN / RIB : ajoutez-le dans Société pour faciliter le paiement.');
  }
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

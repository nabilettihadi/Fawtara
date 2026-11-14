import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Stockage local (MVP). À remplacer par une base serveur pour l'archivage
/// légal (10 ans en France / Maroc) et la synchronisation multi-appareils.
class Store extends ChangeNotifier {
  Store._();
  static final Store instance = Store._();

  late SharedPreferences _prefs;
  Party seller = Party();
  List<Party> customers = [];
  List<Invoice> invoices = [];
  int _sequence = 0;
  int _creditSequence = 0;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final s = _prefs.getString('seller');
    if (s != null) seller = Party.fromJson(jsonDecode(s));
    customers = (jsonDecode(_prefs.getString('customers') ?? '[]') as List)
        .map((e) => Party.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    invoices = (jsonDecode(_prefs.getString('invoices') ?? '[]') as List)
        .map((e) => Invoice.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    _sequence = _prefs.getInt('sequence') ?? 0;
    _creditSequence = _prefs.getInt('creditSequence') ?? 0;
  }

  Future<void> _save() async {
    await _prefs.setString('seller', jsonEncode(seller.toJson()));
    await _prefs.setString('customers', jsonEncode(customers.map((c) => c.toJson()).toList()));
    await _prefs.setString('invoices', jsonEncode(invoices.map((i) => i.toJson()).toList()));
    await _prefs.setInt('sequence', _sequence);
    await _prefs.setInt('creditSequence', _creditSequence);
    notifyListeners();
  }

  Future<void> saveSeller(Party p) async {
    seller = p;
    await _save();
  }

  Future<void> saveCustomer(Party p, {int? index}) async {
    if (index == null) {
      customers.add(p);
    } else {
      customers[index] = p;
    }
    await _save();
  }

  Future<void> deleteCustomer(int index) async {
    customers.removeAt(index);
    await _save();
  }

  /// Numérotation chronologique et continue, sans trou (exigence légale).
  /// Le numéro n'est attribué qu'à l'émission, jamais aux brouillons.
  /// Les avoirs ont leur propre séquence (AV).
  String _nextNumber(Invoice inv) {
    if (inv.isCreditNote) {
      _creditSequence++;
      return 'AV${inv.issueDate.year}-${_creditSequence.toString().padLeft(5, '0')}';
    }
    _sequence++;
    return 'F${inv.issueDate.year}-${_sequence.toString().padLeft(5, '0')}';
  }

  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  /// Avoirs déjà émis pour une facture.
  List<Invoice> creditNotesFor(Invoice inv) => invoices
      .where((i) => i.isCreditNote && i.precedingNumber == inv.number && i.status != InvoiceStatus.draft)
      .toList();

  /// Reste à encaisser : TTC de la facture moins les avoirs émis sur celle-ci.
  double outstanding(Invoice inv) {
    if (!inv.isUnpaid) return 0;
    final credited = creditNotesFor(inv).fold(0.0, (s, c) => s + c.totalGross);
    final rest = round2(inv.totalGross - credited);
    return rest > 0 ? rest : 0;
  }

  Future<void> saveDraft(Invoice inv) async {
    final i = invoices.indexWhere((e) => e.id == inv.id);
    if (i >= 0) {
      invoices[i] = inv;
    } else {
      invoices.insert(0, inv);
    }
    await _save();
  }

  /// Émet la facture : attribue le numéro définitif et la fige.
  Future<void> issue(Invoice inv) async {
    if (inv.status != InvoiceStatus.draft) return;
    inv.number = _nextNumber(inv);
    inv.status = InvoiceStatus.issued;
    await saveDraft(inv);
  }

  Future<void> setStatus(Invoice inv, InvoiceStatus s) async {
    inv.status = s;
    await saveDraft(inv);
  }

  /// Seuls les brouillons peuvent être supprimés ; une facture émise se corrige par un avoir.
  Future<void> deleteDraft(Invoice inv) async {
    if (inv.status != InvoiceStatus.draft) return;
    invoices.removeWhere((e) => e.id == inv.id);
    await _save();
  }
}

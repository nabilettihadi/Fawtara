import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Stockage local. Pour l'archivage légal (10 ans en France / au Maroc) et la
/// synchronisation multi-appareils, exportez régulièrement une sauvegarde ou
/// branchez une base serveur.
class Store extends ChangeNotifier {
  Store._();
  static final Store instance = Store._();

  static const backupVersion = 1;

  late SharedPreferences _prefs;
  Party seller = Party();
  List<Party> customers = [];
  List<Product> products = [];
  List<Invoice> invoices = [];
  int _sequence = 0;
  int _creditSequence = 0;

  static List<T> _list<T>(Object? raw, T Function(Map<String, dynamic>) f) =>
      ((raw as List?) ?? const []).map((e) => f(Map<String, dynamic>.from(e as Map))).toList();

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final s = _prefs.getString('seller');
    seller = s != null ? Party.fromJson(jsonDecode(s)) : Party();
    customers = _list(jsonDecode(_prefs.getString('customers') ?? '[]'), Party.fromJson);
    products = _list(jsonDecode(_prefs.getString('products') ?? '[]'), Product.fromJson);
    invoices = _list(jsonDecode(_prefs.getString('invoices') ?? '[]'), Invoice.fromJson);
    _sequence = _prefs.getInt('sequence') ?? 0;
    _creditSequence = _prefs.getInt('creditSequence') ?? 0;
  }

  Future<void> _save() async {
    await _prefs.setString('seller', jsonEncode(seller.toJson()));
    await _prefs.setString('customers', jsonEncode(customers.map((c) => c.toJson()).toList()));
    await _prefs.setString('products', jsonEncode(products.map((p) => p.toJson()).toList()));
    await _prefs.setString('invoices', jsonEncode(invoices.map((i) => i.toJson()).toList()));
    await _prefs.setInt('sequence', _sequence);
    await _prefs.setInt('creditSequence', _creditSequence);
    notifyListeners();
  }

  bool get companyReady => seller.name.isNotEmpty && seller.vatId.isNotEmpty;

  // ---- Société et clients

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

  /// Total restant dû par un client (factures non payées, avoirs déduits).
  double outstandingForCustomer(Party c) => round2(
    invoices.where((i) => i.buyer.name == c.name && i.buyer.vatId == c.vatId).fold(0.0, (s, i) => s + outstanding(i)),
  );

  // ---- Catalogue

  Future<void> saveProduct(Product p) async {
    final i = products.indexWhere((e) => e.id == p.id);
    if (i >= 0) {
      products[i] = p;
    } else {
      products.add(p);
    }
    products.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    await _save();
  }

  Future<void> deleteProduct(Product p) async {
    products.removeWhere((e) => e.id == p.id);
    await _save();
  }

  // ---- Factures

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

  // ---- Sauvegarde

  String exportBackup() => const JsonEncoder.withIndent('  ').convert({
    'app': 'fawtara',
    'version': backupVersion,
    'exportedAt': DateTime.now().toIso8601String(),
    'seller': seller.toJson(),
    'customers': customers.map((c) => c.toJson()).toList(),
    'products': products.map((p) => p.toJson()).toList(),
    'invoices': invoices.map((i) => i.toJson()).toList(),
    'sequence': _sequence,
    'creditSequence': _creditSequence,
  });

  /// Remplace toutes les données. Lève [FormatException] si le contenu est invalide ;
  /// dans ce cas rien n'est modifié.
  Future<void> importBackup(String raw) async {
    final Map<String, dynamic> j;
    try {
      j = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      throw const FormatException('not json');
    }
    if (j['app'] != 'fawtara' || (j['version'] as int? ?? 0) > backupVersion) {
      throw const FormatException('not a fawtara backup');
    }
    try {
      final newSeller = Party.fromJson(Map<String, dynamic>.from(j['seller'] as Map));
      final newCustomers = _list(j['customers'], Party.fromJson);
      final newProducts = _list(j['products'], Product.fromJson);
      final newInvoices = _list(j['invoices'], Invoice.fromJson);
      seller = newSeller;
      customers = newCustomers;
      products = newProducts;
      invoices = newInvoices;
      _sequence = j['sequence'] as int? ?? 0;
      _creditSequence = j['creditSequence'] as int? ?? 0;
    } catch (_) {
      throw const FormatException('invalid content');
    }
    await _save();
  }
}

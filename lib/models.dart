/// Modèle de données aligné sur la norme européenne EN 16931
/// (utilisée par Peppol BIS 3.0, Factur-X, XRechnung, UBL Maroc...).
library;

/// Arrondi monétaire à 2 décimales (évite les erreurs de virgule flottante).
double round2(double v) => (v * 100).roundToDouble() / 100;

class Party {
  String name;
  String vatId; // N° TVA / ICE / NIF
  String registrationId; // RC, SIREN, ICE...
  String street;
  String city;
  String postalCode;
  String country; // ISO 3166-1 alpha-2 : MA, FR, BE...
  String email;
  String endpointId; // Identifiant de réception (Peppol, adresse PA...)
  String endpointScheme; // Code EAS (ex : 0009 SIRET, 0208 BE, EM email)
  String iban; // IBAN ou RIB pour le paiement par virement
  String bic;

  Party({
    this.name = '',
    this.vatId = '',
    this.registrationId = '',
    this.street = '',
    this.city = '',
    this.postalCode = '',
    this.country = 'MA',
    this.email = '',
    this.endpointId = '',
    this.endpointScheme = 'EM',
    this.iban = '',
    this.bic = '',
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'vatId': vatId,
    'registrationId': registrationId,
    'street': street,
    'city': city,
    'postalCode': postalCode,
    'country': country,
    'email': email,
    'endpointId': endpointId,
    'endpointScheme': endpointScheme,
    'iban': iban,
    'bic': bic,
  };

  factory Party.fromJson(Map<String, dynamic> j) => Party(
    name: j['name'] ?? '',
    vatId: j['vatId'] ?? '',
    registrationId: j['registrationId'] ?? '',
    street: j['street'] ?? '',
    city: j['city'] ?? '',
    postalCode: j['postalCode'] ?? '',
    country: j['country'] ?? 'MA',
    email: j['email'] ?? '',
    endpointId: j['endpointId'] ?? '',
    endpointScheme: j['endpointScheme'] ?? 'EM',
    iban: j['iban'] ?? '',
    bic: j['bic'] ?? '',
  );

  Party copy() => Party.fromJson(toJson());

  /// Client particulier (B2C) : pas de numéro de TVA.
  bool get isBusiness => vatId.trim().isNotEmpty;
}

class InvoiceLine {
  String description;
  double quantity;
  String unitCode; // UN/ECE Rec 20 : C62 = unité, HUR = heure, KGM = kg
  double unitPrice;
  double vatRate; // en %

  InvoiceLine({this.description = '', this.quantity = 1, this.unitCode = 'C62', this.unitPrice = 0, this.vatRate = 20});

  double get netAmount => round2(quantity * unitPrice);

  /// Catégorie TVA EN 16931 : S = taux normal, Z = taux zéro.
  String get vatCategory => vatRate > 0 ? 'S' : 'Z';

  Map<String, dynamic> toJson() => {
    'description': description,
    'quantity': quantity,
    'unitCode': unitCode,
    'unitPrice': unitPrice,
    'vatRate': vatRate,
  };

  factory InvoiceLine.fromJson(Map<String, dynamic> j) => InvoiceLine(
    description: j['description'] ?? '',
    quantity: (j['quantity'] as num?)?.toDouble() ?? 1,
    unitCode: j['unitCode'] ?? 'C62',
    unitPrice: (j['unitPrice'] as num?)?.toDouble() ?? 0,
    vatRate: (j['vatRate'] as num?)?.toDouble() ?? 0,
  );
}

class VatBreakdown {
  final String category;
  final double rate;
  final double taxable;
  final double tax;
  VatBreakdown(this.category, this.rate, this.taxable, this.tax);
}

enum InvoiceStatus { draft, issued, sent, rejected, paid }

/// 380 = facture commerciale, 381 = avoir (UNTDID 1001).
enum DocType { invoice, creditNote }

class Invoice {
  String id;
  String number;
  DateTime issueDate;
  DateTime dueDate;
  String currency;
  Party seller;
  Party buyer;
  List<InvoiceLine> lines;
  String buyerReference;
  String note;
  InvoiceStatus status;
  DocType type;
  String precedingNumber; // Facture d'origine d'un avoir (BT-25)
  DateTime? precedingDate; // BT-26

  Invoice({
    required this.id,
    this.number = '',
    required this.issueDate,
    required this.dueDate,
    this.currency = 'MAD',
    required this.seller,
    required this.buyer,
    List<InvoiceLine>? lines,
    this.buyerReference = '',
    this.note = '',
    this.status = InvoiceStatus.draft,
    this.type = DocType.invoice,
    this.precedingNumber = '',
    this.precedingDate,
  }) : lines = lines ?? [];

  bool get isCreditNote => type == DocType.creditNote;

  /// Signe à appliquer aux montants dans les statistiques et l'e-reporting.
  double get sign => isCreditNote ? -1 : 1;

  /// Émise ou transmise, non payée, échéance dépassée.
  bool isOverdue(DateTime today) =>
      !isCreditNote &&
      (status == InvoiceStatus.issued || status == InvoiceStatus.sent) &&
      dueDate.isBefore(DateTime(today.year, today.month, today.day));

  bool get isUnpaid => !isCreditNote && (status == InvoiceStatus.issued || status == InvoiceStatus.sent);

  /// Ventilation TVA par (catégorie, taux), comme exigé par EN 16931 (BG-23).
  List<VatBreakdown> get vatBreakdown {
    final groups = <String, List<InvoiceLine>>{};
    for (final l in lines) {
      groups.putIfAbsent('${l.vatCategory}|${l.vatRate}', () => []).add(l);
    }
    return groups.values.map((ls) {
      final taxable = round2(ls.fold(0.0, (s, l) => s + l.netAmount));
      final rate = ls.first.vatRate;
      return VatBreakdown(ls.first.vatCategory, rate, taxable, round2(taxable * rate / 100));
    }).toList()..sort((a, b) => b.rate.compareTo(a.rate));
  }

  double get totalNet => round2(lines.fold(0.0, (s, l) => s + l.netAmount));
  double get totalVat => round2(vatBreakdown.fold(0.0, (s, b) => s + b.tax));
  double get totalGross => round2(totalNet + totalVat);

  bool get isDomesticB2B => buyer.isBusiness && buyer.country == seller.country;
  bool get isB2C => !buyer.isBusiness;
  bool get isCrossBorder => buyer.country != seller.country;

  Map<String, dynamic> toJson() => {
    'id': id,
    'number': number,
    'issueDate': issueDate.toIso8601String(),
    'dueDate': dueDate.toIso8601String(),
    'currency': currency,
    'seller': seller.toJson(),
    'buyer': buyer.toJson(),
    'lines': lines.map((l) => l.toJson()).toList(),
    'buyerReference': buyerReference,
    'note': note,
    'status': status.name,
    'type': type.name,
    'precedingNumber': precedingNumber,
    'precedingDate': precedingDate?.toIso8601String(),
  };

  factory Invoice.fromJson(Map<String, dynamic> j) => Invoice(
    id: j['id'],
    number: j['number'] ?? '',
    issueDate: DateTime.parse(j['issueDate']),
    dueDate: DateTime.parse(j['dueDate']),
    currency: j['currency'] ?? 'MAD',
    seller: Party.fromJson(Map<String, dynamic>.from(j['seller'])),
    buyer: Party.fromJson(Map<String, dynamic>.from(j['buyer'])),
    lines: (j['lines'] as List).map((l) => InvoiceLine.fromJson(Map<String, dynamic>.from(l))).toList(),
    buyerReference: j['buyerReference'] ?? '',
    note: j['note'] ?? '',
    status: InvoiceStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => InvoiceStatus.draft),
    type: DocType.values.firstWhere((t) => t.name == j['type'], orElse: () => DocType.invoice),
    precedingNumber: j['precedingNumber'] ?? '',
    precedingDate: j['precedingDate'] != null ? DateTime.parse(j['precedingDate']) : null,
  );

  /// Copie de travail avec un nouvel identifiant, remise à l'état de brouillon.
  Invoice duplicate(String newId, DateTime today) {
    final d = Invoice.fromJson(toJson())
      ..id = newId
      ..number = ''
      ..status = InvoiceStatus.draft
      ..issueDate = DateTime(today.year, today.month, today.day);
    d.dueDate = d.issueDate.add(dueDate.difference(issueDate));
    return d;
  }

  /// Avoir total reprenant les lignes de cette facture.
  Invoice toCreditNote(String newId, DateTime today) => duplicate(newId, today)
    ..type = DocType.creditNote
    ..precedingNumber = number
    ..precedingDate = issueDate
    ..note = 'Avoir sur facture $number';
}

/// Produit ou service du catalogue, réutilisable dans les factures.
class Product {
  String id;
  String name;
  double unitPrice;
  double vatRate;
  String unitCode;

  Product({required this.id, this.name = '', this.unitPrice = 0, this.vatRate = 20, this.unitCode = 'C62'});

  InvoiceLine toLine() =>
      InvoiceLine(description: name, quantity: 1, unitPrice: unitPrice, vatRate: vatRate, unitCode: unitCode);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'unitPrice': unitPrice,
    'vatRate': vatRate,
    'unitCode': unitCode,
  };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: j['id'],
    name: j['name'] ?? '',
    unitPrice: (j['unitPrice'] as num?)?.toDouble() ?? 0,
    vatRate: (j['vatRate'] as num?)?.toDouble() ?? 0,
    unitCode: j['unitCode'] ?? 'C62',
  );
}

/// Unités UN/ECE Rec. 20 proposées dans l'interface.
const unitCodes = ['C62', 'HUR', 'DAY', 'MON', 'KGM', 'LTR'];

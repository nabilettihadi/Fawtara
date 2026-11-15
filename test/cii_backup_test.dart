import 'package:fawtara/cii.dart';
import 'package:fawtara/models.dart';
import 'package:fawtara/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart';

import 'core_test.dart' show sample;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CII (Factur-X / EN 16931)', () {
    XmlDocument parse(Invoice inv) => XmlDocument.parse(CiiGenerator.generate(inv));
    String text(XmlDocument d, String n) => d.findAllElements(n, namespace: '*').first.innerText;

    test('facture : en-tête, lignes, TVA et totaux', () {
      final inv = sample()..seller.iban = 'FR7630006000011234567890189';
      final d = parse(inv);
      expect(d.rootElement.name.local, 'CrossIndustryInvoice');
      expect(d.rootElement.namespaceUri, 'urn:un:unece:uncefact:data:standard:CrossIndustryInvoice:100');
      expect(text(d, 'TypeCode'), '380');
      expect(d.findAllElements('IncludedSupplyChainTradeLineItem', namespace: '*').length, 3);
      expect(d.findAllElements('ApplicableTradeTax', namespace: '*').length, 3 + 3, reason: 'lignes + ventilation');
      expect(text(d, 'GrandTotalAmount'), '4350.34');
      expect(text(d, 'DuePayableAmount'), '4350.34');
      expect(text(d, 'TaxTotalAmount'), '650.06');
      expect(text(d, 'IBANID'), 'FR7630006000011234567890189');
      final issue = d.findAllElements('IssueDateTime', namespace: '*').first;
      expect(issue.innerText.trim(), '20261113');
    });

    test('RIB marocain : identifiant propriétaire, virement hors SEPA', () {
      final d = parse(sample()..seller.iban = '011519000001205000534921');
      expect(d.findAllElements('IBANID', namespace: '*'), isEmpty);
      expect(text(d, 'ProprietaryID'), '011519000001205000534921');
      final means = d.findAllElements('SpecifiedTradeSettlementPaymentMeans', namespace: '*').first;
      expect(means.findElements('TypeCode', namespace: '*').first.innerText, '30');
    });

    test('avoir : type 381 et facture d\'origine', () {
      final credit = (sample()..status = InvoiceStatus.issued).toCreditNote('2', DateTime(2026, 11, 20))
        ..number = 'AV2026-00001';
      final d = parse(credit);
      final docType = d.findAllElements('ExchangedDocument', namespace: '*').first;
      expect(docType.findElements('TypeCode', namespace: '*').first.innerText, '381');
      expect(text(d, 'IssuerAssignedID'), 'F2026-00001');
    });
  });

  group('Sauvegarde', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.load();
    });

    test('export puis import restitue toutes les données', () async {
      final s = Store.instance;
      await s.saveSeller(sample().seller);
      await s.saveCustomer(sample().buyer);
      await s.saveProduct(Product(id: 'p1', name: 'Conseil', unitPrice: 800, vatRate: 20, unitCode: 'HUR'));
      final inv = sample()..number = '';
      await s.saveDraft(inv);
      await s.issue(inv);
      final backup = s.exportBackup();

      SharedPreferences.setMockInitialValues({});
      await s.load();
      expect(s.invoices, isEmpty);

      await s.importBackup(backup);
      expect(s.seller.name, 'Atlas Services SARL');
      expect(s.customers.single.name, 'Client SA');
      expect(s.products.single.unitCode, 'HUR');
      expect(s.invoices.single.number, 'F2026-00001');

      // La numérotation continue après restauration.
      final next = sample()..number = '';
      next.id = 'n2';
      await s.saveDraft(next);
      await s.issue(next);
      expect(next.number, 'F2026-00002');
    });

    test('un fichier invalide est refusé sans rien modifier', () async {
      final s = Store.instance;
      await s.saveCustomer(sample().buyer);
      for (final bad in ['pas du json', '{"app": "autre"}', '{"app": "fawtara", "version": 1, "seller": 3}']) {
        await expectLater(s.importBackup(bad), throwsFormatException);
      }
      expect(s.customers.length, 1);
    });

    test('catalogue trié et suppression', () async {
      final s = Store.instance;
      await s.saveProduct(Product(id: 'b', name: 'Zèbre'));
      await s.saveProduct(Product(id: 'a', name: 'abricot'));
      expect(s.products.map((p) => p.name), ['abricot', 'Zèbre']);
      await s.deleteProduct(s.products.first);
      expect(s.products.single.id, 'b');
      expect(Product(id: 'x', name: 'Heure', unitPrice: 50, unitCode: 'HUR').toLine().unitCode, 'HUR');
    });
  });
}

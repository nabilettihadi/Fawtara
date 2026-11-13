import 'package:intl/intl.dart';
import 'package:xml/xml.dart';

import 'models.dart';

/// Génère une facture UBL 2.1 conforme EN 16931 / Peppol BIS Billing 3.0.
///
/// Ce format est accepté directement (ou via conversion par la plateforme)
/// en Belgique, Maroc (UBL), France (PA), Croatie, Slovaquie, EAU (PINT)...
/// Les formats nationaux spécifiques (FatturaPA, KSeF FA(3), CFDI...) doivent
/// être produits par des générateurs dédiés.
class UblGenerator {
  static const _cac = 'urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2';
  static const _cbc = 'urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2';
  static const customizationId =
      'urn:cen.eu:en16931:2017#compliant#urn:fdc:peppol.eu:2017:poacc:billing:3.0';
  static const profileId = 'urn:fdc:peppol.eu:2017:poacc:billing:01:1.0';

  static final _date = DateFormat('yyyy-MM-dd');
  static String _amt(double v) => v.toStringAsFixed(2);
  static String _num(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  static String generate(Invoice inv) {
    final b = XmlBuilder();
    final cur = inv.currency;
    b.processing('xml', 'version="1.0" encoding="UTF-8"');
    b.element('Invoice', nest: () {
      b.namespace('urn:oasis:names:specification:ubl:schema:xsd:Invoice-2');
      b.namespace(_cac, 'cac');
      b.namespace(_cbc, 'cbc');

      _cbcEl(b, 'CustomizationID', customizationId);
      _cbcEl(b, 'ProfileID', profileId);
      _cbcEl(b, 'ID', inv.number);
      _cbcEl(b, 'IssueDate', _date.format(inv.issueDate));
      _cbcEl(b, 'DueDate', _date.format(inv.dueDate));
      _cbcEl(b, 'InvoiceTypeCode', '380');
      if (inv.note.isNotEmpty) _cbcEl(b, 'Note', inv.note);
      _cbcEl(b, 'DocumentCurrencyCode', cur);
      _cbcEl(b, 'BuyerReference', inv.buyerReference.isNotEmpty ? inv.buyerReference : inv.number);

      b.element('cac:AccountingSupplierParty', nest: () => _party(b, inv.seller));
      b.element('cac:AccountingCustomerParty', nest: () => _party(b, inv.buyer));

      b.element('cac:TaxTotal', nest: () {
        _cbcEl(b, 'TaxAmount', _amt(inv.totalVat), currency: cur);
        for (final v in inv.vatBreakdown) {
          b.element('cac:TaxSubtotal', nest: () {
            _cbcEl(b, 'TaxableAmount', _amt(v.taxable), currency: cur);
            _cbcEl(b, 'TaxAmount', _amt(v.tax), currency: cur);
            _taxCategory(b, 'cac:TaxCategory', v.category, v.rate);
          });
        }
      });

      b.element('cac:LegalMonetaryTotal', nest: () {
        _cbcEl(b, 'LineExtensionAmount', _amt(inv.totalNet), currency: cur);
        _cbcEl(b, 'TaxExclusiveAmount', _amt(inv.totalNet), currency: cur);
        _cbcEl(b, 'TaxInclusiveAmount', _amt(inv.totalGross), currency: cur);
        _cbcEl(b, 'PayableAmount', _amt(inv.totalGross), currency: cur);
      });

      for (var i = 0; i < inv.lines.length; i++) {
        final l = inv.lines[i];
        b.element('cac:InvoiceLine', nest: () {
          _cbcEl(b, 'ID', '${i + 1}');
          b.element('cbc:InvoicedQuantity', attributes: {'unitCode': l.unitCode}, nest: _num(l.quantity));
          _cbcEl(b, 'LineExtensionAmount', _amt(l.netAmount), currency: cur);
          b.element('cac:Item', nest: () {
            _cbcEl(b, 'Name', l.description);
            _taxCategory(b, 'cac:ClassifiedTaxCategory', l.vatCategory, l.vatRate);
          });
          b.element('cac:Price', nest: () => _cbcEl(b, 'PriceAmount', _amt(l.unitPrice), currency: cur));
        });
      }
    });
    return b.buildDocument().toXmlString(pretty: true, indent: '  ');
  }

  static void _cbcEl(XmlBuilder b, String name, String value, {String? currency}) => b.element(
        'cbc:$name',
        attributes: currency != null ? {'currencyID': currency} : const {},
        nest: value,
      );

  static void _taxCategory(XmlBuilder b, String tag, String category, double rate) => b.element(tag, nest: () {
        _cbcEl(b, 'ID', category);
        _cbcEl(b, 'Percent', _num(rate));
        b.element('cac:TaxScheme', nest: () => _cbcEl(b, 'ID', 'VAT'));
      });

  static void _party(XmlBuilder b, Party p) => b.element('cac:Party', nest: () {
        final endpoint = p.endpointId.isNotEmpty ? p.endpointId : p.email;
        if (endpoint.isNotEmpty) {
          b.element('cbc:EndpointID', attributes: {'schemeID': p.endpointScheme}, nest: endpoint);
        }
        b.element('cac:PostalAddress', nest: () {
          if (p.street.isNotEmpty) _cbcEl(b, 'StreetName', p.street);
          if (p.city.isNotEmpty) _cbcEl(b, 'CityName', p.city);
          if (p.postalCode.isNotEmpty) _cbcEl(b, 'PostalZone', p.postalCode);
          b.element('cac:Country', nest: () => _cbcEl(b, 'IdentificationCode', p.country));
        });
        if (p.vatId.isNotEmpty) {
          b.element('cac:PartyTaxScheme', nest: () {
            _cbcEl(b, 'CompanyID', p.vatId);
            b.element('cac:TaxScheme', nest: () => _cbcEl(b, 'ID', 'VAT'));
          });
        }
        b.element('cac:PartyLegalEntity', nest: () {
          _cbcEl(b, 'RegistrationName', p.name);
          if (p.registrationId.isNotEmpty) _cbcEl(b, 'CompanyID', p.registrationId);
        });
      });
}

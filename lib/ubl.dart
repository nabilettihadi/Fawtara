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
  static const customizationId = 'urn:cen.eu:en16931:2017#compliant#urn:fdc:peppol.eu:2017:poacc:billing:3.0';
  static const profileId = 'urn:fdc:peppol.eu:2017:poacc:billing:01:1.0';

  static final _date = DateFormat('yyyy-MM-dd');

  /// Pays de la zone SEPA (préfixe IBAN).
  static const _sepa = {
    'AT',
    'BE',
    'BG',
    'CH',
    'CY',
    'CZ',
    'DE',
    'DK',
    'EE',
    'ES',
    'FI',
    'FR',
    'GB',
    'GR',
    'HR',
    'HU',
    'IE',
    'IS',
    'IT',
    'LI',
    'LT',
    'LU',
    'LV',
    'MC',
    'MT',
    'NL',
    'NO',
    'PL',
    'PT',
    'RO',
    'SE',
    'SI',
    'SK',
    'SM',
  };

  /// 58 = virement SEPA, 30 = virement hors SEPA (Maroc, Golfe...).
  static String paymentMeansCode(String iban) =>
      _sepa.contains(iban.length >= 2 ? iban.substring(0, 2) : '') ? '58' : '30';

  static String _amt(double v) => v.toStringAsFixed(2);
  static String _num(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  static String generate(Invoice inv) {
    final b = XmlBuilder();
    final cur = inv.currency;
    final credit = inv.isCreditNote;
    final root = credit ? 'CreditNote' : 'Invoice';
    b.processing('xml', 'version="1.0" encoding="UTF-8"');
    b.element(
      root,
      nest: () {
        b.namespace('urn:oasis:names:specification:ubl:schema:xsd:$root-2');
        b.namespace(_cac, 'cac');
        b.namespace(_cbc, 'cbc');

        _cbcEl(b, 'CustomizationID', customizationId);
        _cbcEl(b, 'ProfileID', profileId);
        _cbcEl(b, 'ID', inv.number);
        _cbcEl(b, 'IssueDate', _date.format(inv.issueDate));
        // Dans un CreditNote UBL, l'échéance se place dans PaymentMeans/PaymentDueDate.
        if (!credit) _cbcEl(b, 'DueDate', _date.format(inv.dueDate));
        _cbcEl(b, credit ? 'CreditNoteTypeCode' : 'InvoiceTypeCode', credit ? '381' : '380');
        if (inv.note.isNotEmpty) _cbcEl(b, 'Note', inv.note);
        _cbcEl(b, 'DocumentCurrencyCode', cur);
        _cbcEl(b, 'BuyerReference', inv.buyerReference.isNotEmpty ? inv.buyerReference : inv.number);

        if (inv.precedingNumber.isNotEmpty) {
          b.element(
            'cac:BillingReference',
            nest: () {
              b.element(
                'cac:InvoiceDocumentReference',
                nest: () {
                  _cbcEl(b, 'ID', inv.precedingNumber);
                  if (inv.precedingDate != null) _cbcEl(b, 'IssueDate', _date.format(inv.precedingDate!));
                },
              );
            },
          );
        }

        b.element('cac:AccountingSupplierParty', nest: () => _party(b, inv.seller));
        b.element('cac:AccountingCustomerParty', nest: () => _party(b, inv.buyer));

        final iban = inv.seller.iban.replaceAll(' ', '');
        if (iban.isNotEmpty || credit) {
          b.element(
            'cac:PaymentMeans',
            nest: () {
              // 58 = virement SEPA, 30 = virement hors SEPA (Maroc, Golfe...)
              _cbcEl(b, 'PaymentMeansCode', paymentMeansCode(iban));
              if (credit) _cbcEl(b, 'PaymentDueDate', _date.format(inv.dueDate));
              _cbcEl(b, 'PaymentID', inv.number);
              if (iban.isNotEmpty) {
                b.element(
                  'cac:PayeeFinancialAccount',
                  nest: () {
                    _cbcEl(b, 'ID', iban);
                    if (inv.seller.bic.isNotEmpty) {
                      b.element('cac:FinancialInstitutionBranch', nest: () => _cbcEl(b, 'ID', inv.seller.bic));
                    }
                  },
                );
              }
            },
          );
        }

        b.element(
          'cac:TaxTotal',
          nest: () {
            _cbcEl(b, 'TaxAmount', _amt(inv.totalVat), currency: cur);
            for (final v in inv.vatBreakdown) {
              b.element(
                'cac:TaxSubtotal',
                nest: () {
                  _cbcEl(b, 'TaxableAmount', _amt(v.taxable), currency: cur);
                  _cbcEl(b, 'TaxAmount', _amt(v.tax), currency: cur);
                  _taxCategory(b, 'cac:TaxCategory', v.category, v.rate);
                },
              );
            }
          },
        );

        b.element(
          'cac:LegalMonetaryTotal',
          nest: () {
            _cbcEl(b, 'LineExtensionAmount', _amt(inv.totalNet), currency: cur);
            _cbcEl(b, 'TaxExclusiveAmount', _amt(inv.totalNet), currency: cur);
            _cbcEl(b, 'TaxInclusiveAmount', _amt(inv.totalGross), currency: cur);
            _cbcEl(b, 'PayableAmount', _amt(inv.totalGross), currency: cur);
          },
        );

        for (var i = 0; i < inv.lines.length; i++) {
          final l = inv.lines[i];
          b.element(
            credit ? 'cac:CreditNoteLine' : 'cac:InvoiceLine',
            nest: () {
              _cbcEl(b, 'ID', '${i + 1}');
              b.element(
                credit ? 'cbc:CreditedQuantity' : 'cbc:InvoicedQuantity',
                attributes: {'unitCode': l.unitCode},
                nest: _num(l.quantity),
              );
              _cbcEl(b, 'LineExtensionAmount', _amt(l.netAmount), currency: cur);
              b.element(
                'cac:Item',
                nest: () {
                  _cbcEl(b, 'Name', l.description);
                  _taxCategory(b, 'cac:ClassifiedTaxCategory', l.vatCategory, l.vatRate);
                },
              );
              b.element('cac:Price', nest: () => _cbcEl(b, 'PriceAmount', _amt(l.unitPrice), currency: cur));
            },
          );
        }
      },
    );
    return b.buildDocument().toXmlString(pretty: true, indent: '  ');
  }

  static void _cbcEl(XmlBuilder b, String name, String value, {String? currency}) =>
      b.element('cbc:$name', attributes: currency != null ? {'currencyID': currency} : const {}, nest: value);

  static void _taxCategory(XmlBuilder b, String tag, String category, double rate) => b.element(
    tag,
    nest: () {
      _cbcEl(b, 'ID', category);
      _cbcEl(b, 'Percent', _num(rate));
      b.element('cac:TaxScheme', nest: () => _cbcEl(b, 'ID', 'VAT'));
    },
  );

  static void _party(XmlBuilder b, Party p) => b.element(
    'cac:Party',
    nest: () {
      final endpoint = p.endpointId.isNotEmpty ? p.endpointId : p.email;
      if (endpoint.isNotEmpty) {
        b.element('cbc:EndpointID', attributes: {'schemeID': p.endpointScheme}, nest: endpoint);
      }
      b.element(
        'cac:PostalAddress',
        nest: () {
          if (p.street.isNotEmpty) _cbcEl(b, 'StreetName', p.street);
          if (p.city.isNotEmpty) _cbcEl(b, 'CityName', p.city);
          if (p.postalCode.isNotEmpty) _cbcEl(b, 'PostalZone', p.postalCode);
          b.element('cac:Country', nest: () => _cbcEl(b, 'IdentificationCode', p.country));
        },
      );
      if (p.vatId.isNotEmpty) {
        b.element(
          'cac:PartyTaxScheme',
          nest: () {
            _cbcEl(b, 'CompanyID', p.vatId);
            b.element('cac:TaxScheme', nest: () => _cbcEl(b, 'ID', 'VAT'));
          },
        );
      }
      b.element(
        'cac:PartyLegalEntity',
        nest: () {
          _cbcEl(b, 'RegistrationName', p.name);
          if (p.registrationId.isNotEmpty) _cbcEl(b, 'CompanyID', p.registrationId);
        },
      );
    },
  );
}

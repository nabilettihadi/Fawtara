/// Catalogue des obligations de facturation électronique / e-reporting par pays.
///
/// ATTENTION : les calendriers changent souvent (reports, nouvelles phases).
/// Chaque entrée doit être revérifiée auprès de l'administration fiscale
/// officielle avant toute décision. Dernière revue : novembre 2026.
library;

enum MandateStatus { inForce, phasingIn, planned }

class CountryMandate {
  final String code;
  final String name;
  final String flag;
  final MandateStatus status;
  final String model; // Clearance, Peppol (post-audit), plateforme agréée...
  final List<String> formats;
  final String platform;
  final List<String> timeline;
  final String eReporting;
  final String currency;
  final List<double> vatRates;

  const CountryMandate({
    required this.code,
    required this.name,
    required this.flag,
    required this.status,
    required this.model,
    required this.formats,
    required this.platform,
    required this.timeline,
    required this.eReporting,
    required this.currency,
    required this.vatRates,
  });
}

const lastReviewed = 'novembre 2026';

const mandates = <CountryMandate>[
  CountryMandate(
    code: 'MA', name: 'Maroc', flag: '🇲🇦', status: MandateStatus.phasingIn,
    model: 'Clearance centralisée (plateforme DGI)',
    formats: ['UBL 2.1'],
    platform: 'Portail national DGI',
    timeline: [
      '2026 : déploiement progressif, grandes entreprises en premier',
      'Puis PME / TPE (dates exactes à confirmer par la DGI)',
    ],
    eReporting: 'À préciser par la DGI',
    currency: 'MAD', vatRates: [20, 14, 10, 7, 0],
  ),
  CountryMandate(
    code: 'FR', name: 'France', flag: '🇫🇷', status: MandateStatus.phasingIn,
    model: 'Plateformes agréées (PA) + PPF',
    formats: ['UBL', 'UN/CEFACT CII', 'Factur-X'],
    platform: 'Plateforme agréée (PA, ex-PDP)',
    timeline: [
      '1 sept. 2026 : réception pour toutes les entreprises',
      '1 sept. 2026 : émission pour grandes entreprises et ETI',
      '1 sept. 2027 : émission pour PME, TPE et micro-entreprises',
    ],
    eReporting: 'B2C et international, même calendrier que l\'e-invoicing',
    currency: 'EUR', vatRates: [20, 10, 5.5, 2.1, 0],
  ),
  CountryMandate(
    code: 'BE', name: 'Belgique', flag: '🇧🇪', status: MandateStatus.inForce,
    model: 'Réseau Peppol (post-audit)',
    formats: ['Peppol BIS Billing 3.0'],
    platform: 'Point d\'accès Peppol',
    timeline: ['1 janv. 2026 : B2B obligatoire pour tous les assujettis TVA'],
    eReporting: 'Prévu à partir de 2028',
    currency: 'EUR', vatRates: [21, 12, 6, 0],
  ),
  CountryMandate(
    code: 'DE', name: 'Allemagne', flag: '🇩🇪', status: MandateStatus.phasingIn,
    model: 'Post-audit (échange direct ou Peppol)',
    formats: ['XRechnung', 'ZUGFeRD / Factur-X', 'Peppol BIS 3.0'],
    platform: 'Libre (e-mail, Peppol, EDI)',
    timeline: [
      '1 janv. 2025 : réception obligatoire',
      '1 janv. 2027 : émission si CA > 800 000 €',
      '1 janv. 2028 : émission pour tous',
    ],
    eReporting: 'Prévu dans le cadre de ViDA',
    currency: 'EUR', vatRates: [19, 7, 0],
  ),
  CountryMandate(
    code: 'PL', name: 'Pologne', flag: '🇵🇱', status: MandateStatus.inForce,
    model: 'Clearance (KSeF)',
    formats: ['FA(3) XML'],
    platform: 'KSeF',
    timeline: [
      '1 févr. 2026 : entreprises avec CA 2024 > 200 M PLN',
      '1 avr. 2026 : autres assujettis TVA',
    ],
    eReporting: 'JPK / SAF-T',
    currency: 'PLN', vatRates: [23, 8, 5, 0],
  ),
  CountryMandate(
    code: 'IT', name: 'Italie', flag: '🇮🇹', status: MandateStatus.inForce,
    model: 'Clearance (SdI)',
    formats: ['FatturaPA XML'],
    platform: 'Sistema di Interscambio (SdI)',
    timeline: ['Depuis 2019 : B2B et B2C obligatoires'],
    eReporting: 'Esterometro intégré au SdI',
    currency: 'EUR', vatRates: [22, 10, 5, 4, 0],
  ),
  CountryMandate(
    code: 'ES', name: 'Espagne', flag: '🇪🇸', status: MandateStatus.planned,
    model: 'Plateformes privées + solution publique AEAT',
    formats: ['UBL', 'CII', 'Facturae', 'EDIFACT'],
    platform: 'Plateforme privée ou publique AEAT',
    timeline: [
      'Verifactu (logiciels de facturation) : 2027',
      'B2B (loi Crea y Crece) : date d\'entrée à confirmer',
    ],
    eReporting: 'SII pour les grandes entreprises',
    currency: 'EUR', vatRates: [21, 10, 4, 0],
  ),
  CountryMandate(
    code: 'HR', name: 'Croatie', flag: '🇭🇷', status: MandateStatus.inForce,
    model: 'Fiskalizacija 2.0',
    formats: ['UBL 2.1 (EN 16931)', 'CII'],
    platform: 'Intermédiaires d\'information + Porezna',
    timeline: ['1 janv. 2026 : B2B domestique obligatoire'],
    eReporting: 'Fiscalisation en temps réel',
    currency: 'EUR', vatRates: [25, 13, 5, 0],
  ),
  CountryMandate(
    code: 'RO', name: 'Roumanie', flag: '🇷🇴', status: MandateStatus.inForce,
    model: 'Clearance (RO e-Factura)',
    formats: ['UBL 2.1 CIUS-RO'],
    platform: 'SPV / RO e-Factura',
    timeline: ['2024 : B2B', '2025 : B2C'],
    eReporting: 'RO e-TVA, SAF-T',
    currency: 'RON', vatRates: [21, 11, 0],
  ),
  CountryMandate(
    code: 'GR', name: 'Grèce', flag: '🇬🇷', status: MandateStatus.phasingIn,
    model: 'myDATA + fournisseurs agréés',
    formats: ['myDATA XML', 'EN 16931'],
    platform: 'myDATA (AADE)',
    timeline: ['2026 : B2B grandes entreprises puis autres (dates à vérifier)'],
    eReporting: 'myDATA (temps réel)',
    currency: 'EUR', vatRates: [24, 13, 6, 0],
  ),
  CountryMandate(
    code: 'SK', name: 'Slovaquie', flag: '🇸🇰', status: MandateStatus.planned,
    model: 'Peppol 5 coins',
    formats: ['Peppol BIS 3.0'],
    platform: 'Point d\'accès Peppol',
    timeline: ['1 janv. 2027 : B2B et B2G entre assujettis TVA'],
    eReporting: 'Inclus dans le modèle 5 coins',
    currency: 'EUR', vatRates: [23, 19, 5, 0],
  ),
  CountryMandate(
    code: 'HU', name: 'Hongrie', flag: '🇭🇺', status: MandateStatus.inForce,
    model: 'E-reporting temps réel (RTIR)',
    formats: ['Online Számla XML'],
    platform: 'NAV Online Számla',
    timeline: ['Depuis 2018 : déclaration en temps réel de toutes les factures'],
    eReporting: 'Toutes les factures en temps réel',
    currency: 'HUF', vatRates: [27, 18, 5, 0],
  ),
  CountryMandate(
    code: 'SA', name: 'Arabie saoudite', flag: '🇸🇦', status: MandateStatus.phasingIn,
    model: 'Clearance (ZATCA Fatoora)',
    formats: ['UBL 2.1 + QR + signature'],
    platform: 'Fatoora (ZATCA)',
    timeline: ['Phase 1 : depuis 2021', 'Phase 2 : intégration par vagues (en cours)'],
    eReporting: 'Reporting B2C sous 24 h',
    currency: 'SAR', vatRates: [15, 0],
  ),
  CountryMandate(
    code: 'AE', name: 'Émirats arabes unis', flag: '🇦🇪', status: MandateStatus.planned,
    model: 'Peppol 5 coins via ASP accrédité',
    formats: ['PINT AE (UBL)'],
    platform: 'Accredited Service Provider (ASP)',
    timeline: [
      '1 janv. 2027 : CA ≥ 50 M AED',
      'Juillet 2027 : autres entreprises',
    ],
    eReporting: 'Transmis à la FTA via le 5e coin',
    currency: 'AED', vatRates: [5, 0],
  ),
  CountryMandate(
    code: 'OM', name: 'Oman', flag: '🇴🇲', status: MandateStatus.planned,
    model: 'Peppol 5 coins',
    formats: ['UBL / PINT'],
    platform: 'Fournisseur accrédité',
    timeline: ['1 avr. 2027 : phase 1', '1 oct. 2027 : phase 2'],
    eReporting: 'Via le 5e coin',
    currency: 'OMR', vatRates: [5, 0],
  ),
  CountryMandate(
    code: 'EG', name: 'Égypte', flag: '🇪🇬', status: MandateStatus.inForce,
    model: 'Clearance (ETA)',
    formats: ['JSON / XML ETA + signature'],
    platform: 'Egyptian Tax Authority',
    timeline: ['2020–2023 : B2B toutes phases', 'E-receipt B2C en cours'],
    eReporting: 'E-receipt',
    currency: 'EGP', vatRates: [14, 0],
  ),
  CountryMandate(
    code: 'IN', name: 'Inde', flag: '🇮🇳', status: MandateStatus.inForce,
    model: 'Clearance (IRP)',
    formats: ['JSON INV-01'],
    platform: 'Invoice Registration Portal',
    timeline: ['Obligatoire si CA > 5 crores INR'],
    eReporting: 'GST returns',
    currency: 'INR', vatRates: [28, 18, 12, 5, 0],
  ),
  CountryMandate(
    code: 'MY', name: 'Malaisie', flag: '🇲🇾', status: MandateStatus.phasingIn,
    model: 'Clearance (MyInvois)',
    formats: ['UBL 2.1 XML / JSON'],
    platform: 'MyInvois (LHDN)',
    timeline: ['2024–2026 : déploiement par tranches de CA'],
    eReporting: 'Factures consolidées B2C',
    currency: 'MYR', vatRates: [10, 8, 6, 5, 0],
  ),
  CountryMandate(
    code: 'MX', name: 'Mexique', flag: '🇲🇽', status: MandateStatus.inForce,
    model: 'Clearance (PAC + SAT)',
    formats: ['CFDI 4.0'],
    platform: 'PAC certifié → SAT',
    timeline: ['Obligatoire pour tous'],
    eReporting: 'Inclus dans CFDI',
    currency: 'MXN', vatRates: [16, 8, 0],
  ),
  CountryMandate(
    code: 'BR', name: 'Brésil', flag: '🇧🇷', status: MandateStatus.inForce,
    model: 'Clearance (SEFAZ)',
    formats: ['NF-e', 'NFS-e', 'NFC-e'],
    platform: 'SEFAZ des États',
    timeline: ['Obligatoire ; réforme IBS/CBS en cours de 2026 à 2033'],
    eReporting: 'SPED',
    currency: 'BRL', vatRates: [0],
  ),
  CountryMandate(
    code: 'TR', name: 'Turquie', flag: '🇹🇷', status: MandateStatus.inForce,
    model: 'Clearance (GİB)',
    formats: ['UBL-TR'],
    platform: 'e-Fatura / e-Arşiv (GİB)',
    timeline: ['Obligatoire selon seuils de CA et secteurs'],
    eReporting: 'e-Arşiv pour le B2C',
    currency: 'TRY', vatRates: [20, 10, 1, 0],
  ),
];

CountryMandate? mandateFor(String code) {
  for (final m in mandates) {
    if (m.code == code) return m;
  }
  return null;
}

String statusLabel(MandateStatus s) => switch (s) {
      MandateStatus.inForce => 'En vigueur',
      MandateStatus.phasingIn => 'Déploiement en cours',
      MandateStatus.planned => 'Prévu',
    };

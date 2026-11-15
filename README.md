# Fawtara — Facturation électronique & e-reporting

Application Flutter (Android, iOS, Web) pour créer des factures électroniques
conformes à la norme européenne **EN 16931** et suivre les obligations
d'e-invoicing et d'e-reporting pays par pays.

Disponible en **français**, **anglais** et **arabe** (interface de droite à
gauche), en thème **clair** ou **sombre**.

## Fonctionnalités

### Facturation
- **Tableau de bord** : CA HT du mois, reste à encaisser, factures en retard
- **Guide de démarrage** en 3 étapes pour les nouveaux utilisateurs
- **Factures** : brouillon → émission (numérotation continue sans trou) → transmise / rejetée / payée
- **Avoirs** (credit notes) : total ou partiel, liés à la facture d'origine, numérotation AV séparée,
  déduits du reste à encaisser et de l'e-reporting
- **Catalogue** de produits et services (prix, TVA, unité) réutilisables dans les factures
- **Clients B2B et B2C** avec encours par client, identifiants de réception (codes EAS)
- **Recherche et filtres** : brouillons, impayées, en retard, avoirs
- **Dupliquer** une facture, délai de paiement par défaut

### Formats et conformité
- **UBL 2.1 / Peppol BIS Billing 3.0** : `Invoice` et `CreditNote`
- **UN/CEFACT CII** (syntaxe Factur-X / ZUGFeRD, profil EN 16931)
- **PDF** lisible (français ou anglais)
- **Contrôles avant émission** : sous-ensemble des règles EN 16931 (BR-xx) et Peppol, IBAN (modulo 97)
- **Moyen de paiement** : IBAN/RIB et BIC, virement SEPA (58) ou hors SEPA (30)
- **E-reporting** : agrégation mensuelle des ventes B2C et internationales, export JSON
- **Catalogue des obligations** de 21 pays : Maroc, France, Belgique, Allemagne,
  Pologne, Italie, Espagne, Croatie, Roumanie, Grèce, Slovaquie, Hongrie,
  Arabie saoudite, EAU, Oman, Égypte, Inde, Malaisie, Mexique, Brésil, Turquie

### Données
- **Sauvegarde** de toutes les données en un fichier JSON (partage), **restauration** par collage

### Interface et accessibilité
- Material 3, thème clair / sombre / système
- Navigation par barre du bas sur téléphone, rail latéral sur tablette et web
- Zones tactiles d'au moins 48 px, contrastes vérifiés, libellés pour lecteurs d'écran
  (TalkBack, VoiceOver), statuts jamais signalés par la couleur seule
- Mise en page adaptée aux grandes tailles de police (testée à 200 %)

## Lancer l'application

```bash
flutter pub get
flutter run
```

## Tests

```bash
flutter test
```

Les tests couvrent les calculs, les formats UBL et CII, la validation, l'e-reporting,
les avoirs, la sauvegarde, les traductions (chaque clé dans les 3 langues) et les
règles d'accessibilité de Flutter (taille des cibles, libellés, contraste) en
français et en arabe, en clair et en sombre.

## Ajouter une langue

1. Ajouter le code dans `supportedLangs` et `langNames` (`lib/settings.dart`).
2. Ajouter la traduction de chaque clé dans `lib/l10n.dart`.
3. `flutter test` signale toute clé manquante.

## Limites actuelles

- **Transmission** : la connexion aux plateformes officielles (PA en France,
  point d'accès Peppol, DGI Maroc, KSeF, SdI, ZATCA...) n'est pas branchée.
  Les fichiers XML sont exportés pour être déposés sur la plateforme ou
  transmis par un prestataire accrédité.
- **Factur-X complet** : le XML CII doit encore être embarqué dans un PDF/A-3.
- **Formats nationaux** : FatturaPA, KSeF FA(3), CFDI, NF-e, etc. nécessitent
  des générateurs dédiés. Signature et QR code requis en Arabie saoudite, Égypte, etc.
- **Validation** : seule une partie des règles est contrôlée ; le Schematron
  officiel doit être appliqué avant transmission.
- **Archivage légal** : les données sont stockées sur l'appareil ; exportez des
  sauvegardes régulières ou branchez un serveur (10 ans d'archivage selon les pays).
- **Calendriers** : revus en novembre 2026, ils changent souvent. Toujours
  vérifier auprès de l'administration fiscale du pays concerné.

## Licences tierces

La police DejaVu Sans (`assets/fonts`) est utilisée pour les PDF ; voir
`assets/fonts/LICENSE-DejaVu.txt`.

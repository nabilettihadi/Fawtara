# Fawtara — Facturation électronique & e-reporting

Application Flutter (Android, iOS, Web) pour créer des factures électroniques
conformes à la norme européenne **EN 16931** et suivre les obligations
d'e-invoicing et d'e-reporting pays par pays.

## Fonctionnalités

- **Factures** : brouillon → émission (numérotation continue sans trou) → transmise / rejetée / payée
- **Export UBL 2.1 / Peppol BIS Billing 3.0** (EN 16931)
- **Contrôles avant émission** : sous-ensemble des règles métier EN 16931 (BR-xx) et Peppol
- **Ventilation TVA** par catégorie et par taux, arrondis au centime
- **E-reporting** : agrégation mensuelle des ventes B2C et internationales, export JSON
- **Catalogue des obligations** de 21 pays : Maroc, France, Belgique, Allemagne,
  Pologne, Italie, Espagne, Croatie, Roumanie, Grèce, Slovaquie, Hongrie,
  Arabie saoudite, EAU, Oman, Égypte, Inde, Malaisie, Mexique, Brésil, Turquie
- **Clients B2B et B2C**, identifiants de réception (codes EAS : SIRET, e-mail, GLN...)

## Lancer l'application

```bash
flutter pub get
flutter run
```

## Tests

```bash
flutter test
```

## Limites actuelles

Ce projet est un MVP. Pour un usage réel :

- **Transmission** : la connexion aux plateformes officielles (PA en France,
  point d'accès Peppol, DGI Maroc, KSeF, SdI, ZATCA...) n'est pas encore branchée.
  Elle passe en général par un prestataire accrédité.
- **Formats nationaux** : FatturaPA, KSeF FA(3), CFDI, NF-e, etc. nécessitent
  des générateurs dédiés. Factur-X (PDF/A-3) et CII ne sont pas encore générés.
- **Signature / QR** : requis en Arabie saoudite, Égypte, etc.
- **Validation** : seule une partie des règles est contrôlée ; le Schematron
  officiel doit être appliqué avant transmission.
- **Archivage légal** : le stockage est local ; un archivage serveur
  (10 ans selon les pays) est nécessaire.
- **Avoirs** (credit notes) : à ajouter.
- **Calendriers** : revus en novembre 2026, ils changent souvent. Toujours
  vérifier auprès de l'administration fiscale du pays concerné.

## Roadmap

- [ ] Avoirs (UBL CreditNote)
- [ ] Export PDF et Factur-X
- [ ] Connexion à une plateforme agréée / point d'accès Peppol
- [ ] Générateurs nationaux (KSeF, FatturaPA, ZATCA)
- [ ] Synchronisation serveur et archivage

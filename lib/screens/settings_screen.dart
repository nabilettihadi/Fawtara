import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../format.dart';
import '../l10n.dart';
import '../mandates.dart';
import '../settings.dart';
import '../store.dart';
import '../widgets.dart';
import 'mandates_screen.dart';
import 'party_form.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Future<void> openCompany(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (ctx) => PartyForm(
        title: ctx.t('pf.company'),
        isSeller: true,
        initial: Store.instance.seller,
        onSave: (p) async {
          await Store.instance.saveSeller(p);
          if (ctx.mounted) {
            toast(ctx, ctx.t('common.saved'));
            Navigator.pop(ctx);
          }
        },
      ),
    ),
  );

  Future<void> _exportBackup(BuildContext context) async {
    final json = Store.instance.exportBackup();
    final name = 'fawtara-${DateTime.now().toIso8601String().substring(0, 10)}.json';
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(utf8.encode(json), mimeType: 'application/json', name: name)],
          fileNameOverrides: [name],
        ),
      );
    } catch (_) {
      // Partage de fichiers indisponible (certains navigateurs) : copie dans le presse-papiers.
      await Clipboard.setData(ClipboardData(text: json));
      if (context.mounted) toast(context, context.t('common.copied'));
    }
  }

  Future<void> _restore(BuildContext context) async {
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.t('set.restore')),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(c.t('set.restoreHint')),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 8,
                minLines: 4,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                decoration: const InputDecoration(hintText: '{ "app": "fawtara", ... }'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t('set.restoreAction'))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await Store.instance.importBackup(controller.text);
      if (context.mounted) toast(context, context.t('set.restoreDone'));
    } on FormatException {
      if (context.mounted) toast(context, context.t('set.restoreError'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    final store = Store.instance;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('set.title'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([settings, store]),
        builder: (context, _) {
          final m = mandateFor(store.seller.country);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    radius: 26,
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimaryContainer,
                    child: Text(initials(store.seller.name.isEmpty ? '?' : store.seller.name)),
                  ),
                  title: Text(
                    store.seller.name.isEmpty ? context.t('set.company') : store.seller.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    store.companyReady
                        ? '${m != null ? context.country(m.code) : ''} · ${store.seller.vatId}'
                        : context.t('set.companyMissing'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openCompany(context),
                ),
              ),
              SectionTitle(context.t('set.preferences')),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.translate),
                      title: Text(context.t('set.language')),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: SegmentedButton<String>(
                          segments: [
                            for (final l in supportedLangs) ButtonSegment(value: l, label: Text(langNames[l]!)),
                          ],
                          selected: {settings.lang},
                          showSelectedIcon: false,
                          onSelectionChanged: (s) => settings.setLang(s.first),
                        ),
                      ),
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.contrast),
                      title: Text(context.t('set.theme')),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: SegmentedButton<ThemeMode>(
                          segments: [
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: const Icon(Icons.brightness_auto),
                              label: Text(context.t('set.theme.system')),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: const Icon(Icons.light_mode),
                              label: Text(context.t('set.theme.light')),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: const Icon(Icons.dark_mode),
                              label: Text(context.t('set.theme.dark')),
                            ),
                          ],
                          selected: {settings.themeMode},
                          showSelectedIcon: false,
                          onSelectionChanged: (s) => settings.setThemeMode(s.first),
                        ),
                      ),
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.event_available),
                      title: Text(context.t('set.paymentDays')),
                      trailing: DropdownButton<int>(
                        value: settings.paymentDays,
                        underline: const SizedBox(),
                        items: [
                          for (final d in const [0, 15, 30, 45, 60, 90])
                            DropdownMenuItem(value: d, child: Text(context.t('set.days', {'n': d}))),
                        ],
                        onChanged: (v) => settings.setPaymentDays(v!),
                      ),
                    ),
                  ],
                ),
              ),
              SectionTitle(context.t('set.compliance')),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.public),
                  title: Text(context.t('set.mandates')),
                  subtitle: Text(context.t('set.mandatesSub', {'n': mandates.length})),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MandatesScreen())),
                ),
              ),
              SectionTitle(context.t('set.data')),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.cloud_upload_outlined),
                      title: Text(context.t('set.backup')),
                      subtitle: Text(context.t('set.backupSub')),
                      onTap: () => _exportBackup(context),
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.settings_backup_restore),
                      title: Text(context.t('set.restore')),
                      onTap: () => _restore(context),
                    ),
                  ],
                ),
              ),
              SectionTitle(context.t('set.about')),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Fawtara 1.0.0', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(context.t('set.aboutText')),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_palette.dart';
import 'app_settings.dart';
import 'app_version.dart';
import 'backup.dart';

class SettingsScreen extends StatefulWidget {
  final SettingsController controller;

  /// Finds the app version. Tests pass a fake one.
  final AppVersionReader versionReader;

  /// Save a backup file and restore from one. The Backup section is only
  /// shown when both are given.
  final Future<void> Function()? onBackup;
  final Future<void> Function()? onRestore;

  const SettingsScreen({
    super.key,
    required this.controller,
    this.versionReader = readAppVersion,
    this.onBackup,
    this.onRestore,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final Future<AppVersion> versionFuture = widget.versionReader();

  Future<void> _copyVersion(AppVersion version) async {
    await Clipboard.setData(ClipboardData(text: version.label));

    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Version copied.')));
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final settings = widget.controller.settings;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                _SectionHeading('CARD DISPLAY', palette: palette),
                Material(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Full brightness for barcodes'),
                        subtitle: const Text(
                          'Turn the screen up to full brightness while a card '
                          'is open, so scanners can read it.',
                        ),
                        value: settings.fullBrightness,
                        onChanged: (value) {
                          widget.controller.update(
                            settings.copyWith(fullBrightness: value),
                          );
                        },
                      ),
                      const Divider(height: 1, thickness: 0.6),
                      SwitchListTile(
                        title: const Text('Keep the screen awake'),
                        subtitle: const Text(
                          'Stop the screen from locking while a card is open, '
                          'so it does not go dark before the barcode is '
                          'scanned.',
                        ),
                        value: settings.keepScreenAwake,
                        onChanged: (value) {
                          widget.controller.update(
                            settings.copyWith(keepScreenAwake: value),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                _SectionHeading('APPEARANCE', palette: palette, topGap: 20),
                Material(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Theme',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'System follows your phone. Light and Dark stay '
                          'the same all the time.',
                          style: TextStyle(
                            fontSize: 14,
                            color: palette.mutedText,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                label: Text('System'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                label: Text('Light'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                label: Text('Dark'),
                              ),
                            ],
                            selected: {settings.themeMode},
                            onSelectionChanged: (selection) {
                              widget.controller.update(
                                settings.copyWith(themeMode: selection.first),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Text size',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              settings.textSize.label,
                              key: const Key('text-size-label'),
                              style: TextStyle(
                                fontSize: 14,
                                color: palette.mutedText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Changes the text everywhere in the app straight '
                          'away. It is added to your phone\'s own text size '
                          'and never grows past a safe limit, so cards and '
                          'lists stay tidy.',
                          style: TextStyle(
                            fontSize: 14,
                            color: palette.mutedText,
                          ),
                        ),
                        Slider(
                          key: const Key('text-size-slider'),
                          min: 0,
                          max: (TextSize.values.length - 1).toDouble(),
                          divisions: TextSize.values.length - 1,
                          value: settings.textSize.index.toDouble(),
                          label: settings.textSize.label,
                          semanticFormatterCallback: (value) =>
                              'Text size ${TextSize.values[value.round()].label}',
                          onChanged: (value) {
                            widget.controller.update(
                              settings.copyWith(
                                textSize: TextSize.values[value.round()],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.onBackup != null && widget.onRestore != null) ...[
                  _SectionHeading('BACKUP', palette: palette, topGap: 20),
                  Material(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        ListTile(
                          key: const Key('backup-button'),
                          title: const Text('Back up cards'),
                          subtitle: Text(
                            '${lastBackupLabel(settings.lastBackup, DateTime.now())}'
                            '\nSave an encrypted copy of all your cards to a '
                            'place you choose. You set a passphrase, and a lost '
                            'passphrase cannot be recovered.',
                          ),
                          isThreeLine: true,
                          trailing: Icon(
                            Icons.save_alt,
                            color: palette.faintText,
                          ),
                          onTap: widget.onBackup,
                        ),
                        const Divider(height: 1, thickness: 0.6),
                        ListTile(
                          key: const Key('restore-button'),
                          title: const Text('Restore from backup'),
                          subtitle: const Text(
                            'Choose a backup file. You review the cards before '
                            'anything is added, and cards you already have are '
                            'never deleted.',
                          ),
                          isThreeLine: true,
                          trailing: Icon(
                            Icons.restore,
                            color: palette.faintText,
                          ),
                          onTap: widget.onRestore,
                        ),
                      ],
                    ),
                  ),
                ],
                _SectionHeading('ABOUT', palette: palette, topGap: 20),
                Material(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      FutureBuilder<AppVersion>(
                        future: versionFuture,
                        builder: (context, snapshot) {
                          final version = snapshot.data;
                          final text = snapshot.hasError
                              ? 'Unknown'
                              : version?.label ?? 'Checking...';

                          return ListTile(
                            title: const Text('Version'),
                            subtitle: Text(text),
                            trailing: version == null
                                ? null
                                : Icon(
                                    Icons.copy,
                                    size: 20,
                                    color: palette.faintText,
                                  ),
                            onTap: version == null
                                ? null
                                : () => _copyVersion(version),
                          );
                        },
                      ),
                      const Divider(height: 1, thickness: 0.6),
                      ListTile(
                        title: const Text('Open source licences'),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: palette.faintText,
                        ),
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: 'Loyalty Wallet',
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
                  child: Text(
                    'Settings are saved on this phone only.',
                    style: TextStyle(fontSize: 13, color: palette.mutedText),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String text;
  final AppPalette palette;
  final double topGap;

  const _SectionHeading(this.text, {required this.palette, this.topGap = 8});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4, topGap, 4, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: palette.mutedText,
        ),
      ),
    );
  }
}

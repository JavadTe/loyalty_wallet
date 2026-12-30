import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'app_settings.dart';

class SettingsScreen extends StatelessWidget {
  final SettingsController controller;

  const SettingsScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final settings = controller.settings;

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
                          controller.update(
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
                          controller.update(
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
                              controller.update(
                                settings.copyWith(themeMode: selection.first),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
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

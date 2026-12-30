import 'package:flutter/material.dart';

import 'app_settings.dart';

class SettingsScreen extends StatelessWidget {
  final SettingsController controller;

  const SettingsScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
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
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 8, 4, 8),
                  child: Text(
                    'CARD DISPLAY',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: Colors.black54,
                    ),
                  ),
                ),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                    title: const Text('Full brightness for barcodes'),
                    subtitle: const Text(
                      'Turn the screen up to full brightness while a card is '
                      'open, so scanners can read it.',
                    ),
                    value: settings.fullBrightness,
                    onChanged: (value) {
                      controller.update(
                        settings.copyWith(fullBrightness: value),
                      );
                    },
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 16, 4, 0),
                  child: Text(
                    'Settings are saved on this phone only.',
                    style: TextStyle(fontSize: 13, color: Colors.black54),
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

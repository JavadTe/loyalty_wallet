import 'package:flutter/material.dart';

import 'card_share.dart';
import 'loyalty_card.dart';

/// Asks for a new passphrase (typed twice) to protect a card file.
/// Returns null if the user cancels.
Future<String?> askNewPassphrase(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const _PassphraseDialog(confirm: true),
  );
}

/// Asks for the passphrase of a received card file.
/// Returns null if the user cancels.
Future<String?> askExistingPassphrase(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const _PassphraseDialog(confirm: false),
  );
}

/// Shows what an import will do. Returns true if the user confirms.
Future<bool> confirmImport(BuildContext context, CardImportPlan plan) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final duplicateCount = plan.duplicates.length;

      return AlertDialog(
        title: Text(
          plan.cardsToAdd.length == 1
              ? 'Add 1 card?'
              : 'Add ${plan.cardsToAdd.length} cards?',
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final card in plan.cardsToAdd)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(card.storeName),
                  subtitle: Text(card.memberNumber),
                ),
              if (duplicateCount > 0) ...[
                const SizedBox(height: 12),
                Text(
                  duplicateCount == 1
                      ? '1 card was skipped because you already have its number.'
                      : '$duplicateCount cards were skipped because you '
                            'already have their numbers.',
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Add'),
          ),
        ],
      );
    },
  );

  return result == true;
}

class _PassphraseDialog extends StatefulWidget {
  final bool confirm;

  const _PassphraseDialog({required this.confirm});

  @override
  State<_PassphraseDialog> createState() => _PassphraseDialogState();
}

class _PassphraseDialogState extends State<_PassphraseDialog> {
  final passphraseController = TextEditingController();
  final confirmController = TextEditingController();
  String? errorText;

  @override
  void dispose() {
    passphraseController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  void submit() {
    final passphrase = passphraseController.text;

    if (widget.confirm) {
      if (passphrase.length < CardShareCodec.minPassphraseLength) {
        setState(() {
          errorText =
              'Use at least ${CardShareCodec.minPassphraseLength} characters.';
        });
        return;
      }

      if (passphrase != confirmController.text) {
        setState(() {
          errorText = 'The passphrases do not match.';
        });
        return;
      }
    } else if (passphrase.isEmpty) {
      setState(() {
        errorText = 'Enter the passphrase.';
      });
      return;
    }

    Navigator.of(context).pop(passphrase);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.confirm ? 'Protect with a passphrase' : 'Passphrase'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.confirm)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Tell the person you are sharing with this passphrase '
                  'separately, not in the same message as the file. '
                  'It cannot be recovered if forgotten.',
                ),
              ),
            TextField(
              controller: passphraseController,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Passphrase',
                border: OutlineInputBorder(),
              ),
            ),
            if (widget.confirm) ...[
              const SizedBox(height: 12),
              TextField(
                controller: confirmController,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: 'Repeat passphrase',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            if (errorText != null) ...[
              const SizedBox(height: 12),
              Text(errorText!, style: const TextStyle(color: Colors.red)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: submit, child: const Text('Continue')),
      ],
    );
  }
}

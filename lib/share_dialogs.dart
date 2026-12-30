import 'package:flutter/material.dart';

import 'app_palette.dart';

import 'card_share.dart';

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
                  style: TextStyle(color: AppPalette.of(context).mutedText),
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
  String? passphraseError;
  String? confirmError;
  bool showPassphrase = false;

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
          passphraseError =
              'Use at least ${CardShareCodec.minPassphraseLength} characters.';
          confirmError = null;
        });
        return;
      }

      if (passphrase != confirmController.text) {
        setState(() {
          passphraseError = null;
          confirmError = 'The passphrases do not match.';
        });
        return;
      }
    } else if (passphrase.isEmpty) {
      setState(() {
        passphraseError = 'Enter the passphrase.';
      });
      return;
    }

    Navigator.of(context).pop(passphrase);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      // Compact spacing so the whole dialog, including any error message,
      // stays visible above the keyboard without scrolling.
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      title: Text(widget.confirm ? 'Set a passphrase' : 'Passphrase'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.confirm)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Tell them the passphrase separately. '
                  "It can't be recovered if forgotten.",
                ),
              ),
            TextField(
              controller: passphraseController,
              obscureText: !showPassphrase,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: widget.confirm
                  ? TextInputAction.next
                  : TextInputAction.done,
              onSubmitted: widget.confirm ? null : (_) => submit(),
              onChanged: (_) {
                if (passphraseError != null) {
                  setState(() {
                    passphraseError = null;
                  });
                }
              },
              decoration: InputDecoration(
                labelText: 'Passphrase',
                helperText: widget.confirm
                    ? 'At least ${CardShareCodec.minPassphraseLength} characters'
                    : null,
                errorText: passphraseError,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    showPassphrase ? Icons.visibility_off : Icons.visibility,
                  ),
                  tooltip: showPassphrase
                      ? 'Hide passphrase'
                      : 'Show passphrase',
                  onPressed: () {
                    setState(() {
                      showPassphrase = !showPassphrase;
                    });
                  },
                ),
              ),
            ),
            if (widget.confirm) ...[
              const SizedBox(height: 12),
              TextField(
                controller: confirmController,
                obscureText: !showPassphrase,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => submit(),
                onChanged: (_) {
                  if (confirmError != null) {
                    setState(() {
                      confirmError = null;
                    });
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Repeat passphrase',
                  errorText: confirmError,
                  border: const OutlineInputBorder(),
                ),
              ),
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

import 'package:material_ui/material_ui.dart';

import 'card_share.dart';

/// Asks for a new passphrase (typed twice) to protect a card file. [note]
/// replaces the line under the title. Returns null if the user cancels.
Future<String?> askNewPassphrase(BuildContext context, {String? note}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PassphraseDialog(confirm: true, note: note),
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

class _PassphraseDialog extends StatefulWidget {
  final bool confirm;
  final String? note;

  const _PassphraseDialog({required this.confirm, this.note});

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
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  widget.note ??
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
                    ? 'At least ${CardShareCodec.minPassphraseLength} characters. '
                          'A few words in a row work well.'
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

import 'package:material_ui/material_ui.dart';

import 'app_palette.dart';

import 'api_credential_store.dart';
import 'logo_key_checker.dart';

class ApiSettingsScreen extends StatefulWidget {
  final ApiCredentialStore credentialStore;
  final LogoKeyChecker keyChecker;

  const ApiSettingsScreen({
    super.key,
    required this.credentialStore,
    LogoKeyChecker? keyChecker,
  }) : keyChecker = keyChecker ?? const LogoDevKeyChecker();

  @override
  State<ApiSettingsScreen> createState() => _ApiSettingsScreenState();
}

class _ApiSettingsScreenState extends State<ApiSettingsScreen> {
  final apiKeyController = TextEditingController();
  bool obscureApiKey = true;
  bool isLoading = true;
  bool isSaving = false;
  bool hasSavedApiKey = false;
  String? loadError;

  // True while logo.dev is being asked whether the key works.
  bool isChecking = false;

  // The outcome of the last check or save, shown on the screen.
  String? resultMessage;
  bool resultIsError = false;

  // Offered when the key could not be checked (not when it was rejected).
  bool canSaveWithoutChecking = false;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  @override
  void dispose() {
    apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    try {
      final savedKey = await widget.credentialStore.readApiKey();

      if (!mounted) return;

      setState(() {
        hasSavedApiKey = savedKey?.isNotEmpty ?? false;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        loadError = 'Could not check secure API key storage.';
        isLoading = false;
      });
    }
  }

  Future<void> _saveApiKey() async {
    final apiKey = apiKeyController.text.trim();

    if (apiKey.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter an API key first.')));
      return;
    }

    // A secret key (sk_) must never be used in the app.
    if (apiKey.startsWith('sk_')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'That is a secret key. Use the publishable key that starts '
            'with pk_.',
          ),
        ),
      );
      return;
    }

    setState(() {
      isChecking = true;
      resultMessage = null;
      canSaveWithoutChecking = false;
    });

    final result = await widget.keyChecker.check(apiKey);

    if (!mounted) return;

    if (result == KeyCheckResult.works) {
      setState(() => isChecking = false);
      await _storeKey(
        apiKey,
        'The key works and is saved on this device. Store logos are now on.',
      );
      return;
    }

    setState(() {
      isChecking = false;
      resultIsError = true;
      resultMessage = _messageFor(result);
      canSaveWithoutChecking = result != KeyCheckResult.rejected;
    });
  }

  String _messageFor(KeyCheckResult result) {
    switch (result) {
      case KeyCheckResult.rejected:
        return 'logo.dev did not accept this key, so it was not saved. Check '
            'that you copied the publishable key (it starts with pk_) and that '
            'it has no website restrictions.';
      case KeyCheckResult.rateLimited:
        return 'logo.dev says there have been too many requests. Wait a minute '
            'and try again. The key was not saved.';
      case KeyCheckResult.unreachable:
        return 'Could not reach logo.dev. There may be no internet, or it took '
            'longer than 10 seconds. The key was not saved.';
      case KeyCheckResult.unexpected:
        return 'logo.dev gave an answer the app did not expect, so the key '
            'could not be checked. It was not saved.';
      case KeyCheckResult.works:
        return '';
    }
  }

  Future<void> _storeKey(String apiKey, String successMessage) async {
    setState(() {
      isSaving = true;
    });

    try {
      await widget.credentialStore.saveApiKey(apiKey);

      if (!mounted) return;

      apiKeyController.clear();
      setState(() {
        hasSavedApiKey = true;
        isSaving = false;
        resultIsError = false;
        resultMessage = successMessage;
        canSaveWithoutChecking = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('API key saved securely on this device.')),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the API key.')),
      );
    }
  }

  Future<void> _deleteApiKey() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Remove API key?'),
          content: const Text(
            'The saved API key will be permanently removed from this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || !mounted) return;

    setState(() {
      isSaving = true;
    });

    try {
      await widget.credentialStore.deleteApiKey();

      if (!mounted) return;

      apiKeyController.clear();
      setState(() {
        hasSavedApiKey = false;
        isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('API key removed from this device.')),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not remove the API key.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Personal API')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppPalette.of(context).infoBackground,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Store logos come from logo.dev. Paste your own logo.dev '
                'publishable key (it starts with pk_) to show logos on your '
                'cards. Without a key the app stays offline and shows initials. '
                'The key is saved in secure storage on this device and is never '
                'added to project files or uploaded to GitHub. A rooted or '
                'compromised device may still expose locally stored secrets.',
                style: TextStyle(color: AppPalette.of(context).infoText),
              ),
            ),
            const SizedBox(height: 24),
            if (isLoading)
              const Center(child: CircularProgressIndicator())
            else if (loadError != null) ...[
              Text(
                loadError!,
                style: TextStyle(color: AppPalette.of(context).errorAccent),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    isLoading = true;
                    loadError = null;
                  });
                  _loadStatus();
                },
                child: const Text('Try again'),
              ),
            ] else if (isChecking) ...[
              const SizedBox(height: 32),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 20),
              const Text(
                'Checking your key with logo.dev...',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'This can take up to 10 seconds.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppPalette.of(context).mutedText),
              ),
            ] else ...[
              if (resultMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: resultIsError
                        ? AppPalette.of(context).errorBackground
                        : AppPalette.of(context).successBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        resultIsError
                            ? Icons.error_outline
                            : Icons.check_circle_outline,
                        color: resultIsError
                            ? AppPalette.of(context).errorAccent
                            : AppPalette.of(context).successAccent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(resultMessage!)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  Icon(
                    hasSavedApiKey
                        ? Icons.check_circle_outline
                        : Icons.info_outline,
                    color: hasSavedApiKey
                        ? AppPalette.of(context).successAccent
                        : AppPalette.of(context).mutedText,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      hasSavedApiKey
                          ? 'An API key is saved on this device.'
                          : 'No API key is saved.',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: apiKeyController,
                obscureText: obscureApiKey,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.done,
                onSubmitted: isSaving ? null : (_) => _saveApiKey(),
                onChanged: (_) {
                  // Clear an old error once the person starts fixing the key.
                  if (resultIsError && resultMessage != null) {
                    setState(() {
                      resultMessage = null;
                      canSaveWithoutChecking = false;
                    });
                  }
                },
                decoration: InputDecoration(
                  labelText: hasSavedApiKey ? 'Replace API key' : 'API key',
                  hintText: hasSavedApiKey
                      ? 'Enter a new key to replace the saved key'
                      : 'Enter your API key',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: obscureApiKey ? 'Show entered key' : 'Hide key',
                    onPressed: () {
                      setState(() {
                        obscureApiKey = !obscureApiKey;
                      });
                    },
                    icon: Icon(
                      obscureApiKey ? Icons.visibility : Icons.visibility_off,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: isSaving ? null : _saveApiKey,
                icon: const Icon(Icons.lock_outline),
                label: Text(hasSavedApiKey ? 'Replace key' : 'Save key'),
              ),
              if (canSaveWithoutChecking) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => _storeKey(
                          apiKeyController.text.trim(),
                          'The key was saved without being checked.',
                        ),
                  child: const Text('Save without checking'),
                ),
              ],
              if (hasSavedApiKey) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: isSaving ? null : _deleteApiKey,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove saved key'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

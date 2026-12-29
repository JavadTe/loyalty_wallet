import 'package:flutter/material.dart';

import 'api_credential_store.dart';

class ApiSettingsScreen extends StatefulWidget {
  final ApiCredentialStore credentialStore;

  const ApiSettingsScreen({super.key, required this.credentialStore});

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
                color: const Color(0xFFEAF2FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Enter the key after installing the app. It is saved in secure '
                'storage on this device and is never added to project files or '
                'uploaded to GitHub. A rooted or compromised device may still '
                'expose locally stored secrets.',
                style: TextStyle(color: Color(0xFF123A63)),
              ),
            ),
            const SizedBox(height: 24),
            if (isLoading)
              const Center(child: CircularProgressIndicator())
            else if (loadError != null) ...[
              Text(loadError!, style: const TextStyle(color: Colors.red)),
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
            ] else ...[
              Row(
                children: [
                  Icon(
                    hasSavedApiKey
                        ? Icons.check_circle_outline
                        : Icons.info_outline,
                    color: hasSavedApiKey ? Colors.green : Colors.black54,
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

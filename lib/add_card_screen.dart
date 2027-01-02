import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app_palette.dart';
import 'brand_helper.dart';
import 'brand_logo.dart';
import 'loyalty_card.dart';
import 'loyalty_barcode_format.dart';
import 'scanner_screen.dart';
import 'select_store_screen.dart';
import 'store_brand.dart';

/// Colours offered when choosing a card colour. "Auto" uses the store's brand
/// colour instead.
const cardColorChoices = <int>[
  0xFFC62828,
  0xFFEF6C00,
  0xFFF9A825,
  0xFF2E7D32,
  0xFF00796B,
  0xFF1565C0,
  0xFF3949AB,
  0xFF6A1B9A,
  0xFFAD1457,
  0xFF455A64,
  0xFF212121,
];

/// Returns a message when the card number cannot be used, or null when it is
/// fine. The add and edit screen shows the message on the form, so the person
/// can change the number without starting again.
typedef CardNumberCheck = String? Function(String cardNumber);

class AddCardScreen extends StatefulWidget {
  final LoyaltyCard? existingCard;
  final CardNumberCheck? cardNumberCheck;

  const AddCardScreen({super.key, this.existingCard, this.cardNumberCheck});

  @override
  State<AddCardScreen> createState() => _AddCardScreenState();
}

class _AddCardScreenState extends State<AddCardScreen> {
  final storeController = TextEditingController();
  final memberController = TextEditingController();
  final memberIdController = TextEditingController();
  final websiteController = TextEditingController();

  String selectedLogoDomain = '';
  String? storeError;
  String? websiteError;
  String? numberError;
  final numberFieldKey = GlobalKey();
  int? selectedCustomColor;
  LoyaltyBarcodeFormat selectedBarcodeFormat = LoyaltyBarcodeFormat.code128;

  // The number the selected barcode format was detected or saved for. Typing a
  // different number keeps the format only if the new number is still valid
  // for it; otherwise it falls back to Code 128. Typing the original number
  // back restores the original format.
  String formatNumber = '';
  LoyaltyBarcodeFormat formatForNumber = LoyaltyBarcodeFormat.code128;

  bool get scannerSupported {
    if (kIsWeb) {
      return true;
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS => true,
      _ => false,
    };
  }

  @override
  void initState() {
    super.initState();

    final existingCard = widget.existingCard;

    if (existingCard != null) {
      storeController.text = existingCard.storeName;
      memberController.text = existingCard.memberNumber;
      memberIdController.text = existingCard.memberId;
      selectedLogoDomain = existingCard.logoDomain;
      websiteController.text = existingCard.logoDomain;
      selectedCustomColor = existingCard.customColor;
      selectedBarcodeFormat = existingCard.barcodeFormat;
      formatNumber = existingCard.memberNumber.trim();
      formatForNumber = existingCard.barcodeFormat;
    }
  }

  void updateFormatForTypedNumber(String typedNumber) {
    final number = typedNumber.trim();

    if (number == formatNumber) {
      selectedBarcodeFormat = formatForNumber;
      return;
    }

    if (!selectedBarcodeFormat.barcode.isValid(number)) {
      selectedBarcodeFormat = LoyaltyBarcodeFormat.code128;
    }
  }

  @override
  void dispose() {
    storeController.dispose();
    memberController.dispose();
    memberIdController.dispose();
    websiteController.dispose();
    super.dispose();
  }

  Future<void> selectStore() async {
    final selectedStore = await Navigator.push<StoreBrand>(
      context,
      MaterialPageRoute(builder: (_) => const SelectStoreScreen()),
    );

    if (selectedStore == null) {
      return;
    }

    setState(() {
      storeController.text = selectedStore.name;
      selectedLogoDomain = selectedStore.domain;
      websiteController.text = selectedStore.domain;
      websiteError = null;
    });
  }

  Future<void> scanMemberNumber() async {
    final scannedBarcode = await Navigator.push<ScannedBarcode>(
      context,
      MaterialPageRoute(builder: (_) => const ScannerScreen()),
    );

    if (!mounted || scannedBarcode == null) {
      return;
    }

    setState(() {
      memberController.text = scannedBarcode.value.trim();
      selectedBarcodeFormat = scannedBarcode.format;
      formatNumber = scannedBarcode.value.trim();
      formatForNumber = scannedBarcode.format;
    });
  }

  void saveCard() {
    final storeName = storeController.text.trim();
    final memberNumber = memberController.text.trim();

    if (storeName.isEmpty || memberNumber.isEmpty) {
      setState(() {
        storeError = storeName.isEmpty ? 'Please enter a store name.' : null;
        numberError = memberNumber.isEmpty
            ? 'Please enter a card number.'
            : null;
      });
      return;
    }

    final numberProblem = widget.cardNumberCheck?.call(memberNumber);

    if (numberProblem != null) {
      setState(() {
        storeError = null;
        numberError = numberProblem;
      });
      // The Save button is at the bottom, so bring the message into view.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final fieldContext = numberFieldKey.currentContext;

        if (fieldContext != null && fieldContext.mounted) {
          Scrollable.ensureVisible(
            fieldContext,
            duration: const Duration(milliseconds: 200),
            alignment: 0.1,
          );
        }
      });
      return;
    }

    final websiteText = websiteController.text.trim();
    final websiteDomain = BrandHelper.cleanDomain(websiteText);

    if (websiteText.isNotEmpty && websiteDomain.isEmpty) {
      setState(() {
        websiteError = 'Enter a website like kitchenwarehouse.com.au';
      });
      return;
    }

    final matchedStore = BrandHelper.findStoreByName(storeName);

    final storeNameToSave = matchedStore?.name ?? storeName;

    final logoDomainToSave = websiteDomain.isNotEmpty
        ? websiteDomain
        : selectedLogoDomain.trim().isNotEmpty
        ? selectedLogoDomain.trim()
        : matchedStore?.domain ?? '';

    Navigator.pop(context, {
      'id': widget.existingCard?.id,
      'storeName': storeNameToSave,
      'memberNumber': memberNumber,
      'memberId': memberIdController.text.trim(),
      'barcodeFormat': selectedBarcodeFormat.name,
      'logoDomain': logoDomainToSave,
      'notes': widget.existingCard?.notes ?? '',
      'customColor': selectedCustomColor,
    });
  }

  @override
  Widget build(BuildContext context) {
    final storeName = storeController.text.trim();
    final chosenColor = selectedCustomColor;
    final brandColor = chosenColor == null
        ? BrandHelper.getColor(storeName)
        : Color(chosenColor);
    final typedWebsite = BrandHelper.cleanDomain(websiteController.text);
    final effectiveLogoDomain = typedWebsite.isNotEmpty
        ? typedWebsite
        : selectedLogoDomain.trim().isNotEmpty
        ? selectedLogoDomain.trim()
        : BrandHelper.getKnownDomain(storeName) ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingCard == null ? 'Add Card' : 'Edit Card'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _BrandPreview(
              storeName: storeName,
              brandColor: brandColor,
              logoDomain: effectiveLogoDomain,
            ),

            const SizedBox(height: 12),

            _ColorPicker(
              selectedColor: selectedCustomColor,
              onChanged: (color) {
                setState(() {
                  selectedCustomColor = color;
                });
              },
            ),

            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: selectStore,
              icon: const Icon(Icons.store_outlined),
              label: const Text('Select store from list'),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: storeController,
              decoration: InputDecoration(
                labelText: 'Store name',
                hintText: 'Example: Flybuys',
                errorText: storeError,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                setState(() {
                  // A website filled in by choosing a store from the list goes
                  // when the name changes. One typed by hand stays.
                  if (websiteController.text.trim() == selectedLogoDomain) {
                    websiteController.clear();
                  }
                  selectedLogoDomain = '';
                  storeError = null;
                });
              },
            ),

            const SizedBox(height: 16),

            TextField(
              key: numberFieldKey,
              controller: memberController,
              keyboardType: TextInputType.text,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Card number',
                helperText: 'This number is used as the barcode.',
                errorText: numberError,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: scannerSupported ? scanMemberNumber : null,
                  icon: const Icon(Icons.qr_code_scanner),
                  tooltip: scannerSupported
                      ? 'Scan barcode'
                      : 'Scanning is not supported on this platform',
                ),
              ),
              onChanged: (value) {
                if (numberError != null) {
                  setState(() {
                    numberError = null;
                  });
                }
                updateFormatForTypedNumber(value);
              },
            ),

            const SizedBox(height: 16),

            TextField(
              key: const Key('member-number-field'),
              controller: memberIdController,
              keyboardType: TextInputType.text,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Member number (optional)',
                helperText:
                    'Some stores have a separate member number. It is shown '
                    'under the barcode and is not used for it.',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: websiteController,
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Website (optional)',
                hintText: 'Example: kitchenwarehouse.com.au',
                helperText: 'Used to find the store logo, if you saved a key.',
                errorText: websiteError,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                setState(() {
                  websiteError = null;
                });
              },
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: saveCard,
                child: Text(
                  widget.existingCard == null ? 'Save Card' : 'Update Card',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandPreview extends StatelessWidget {
  final String storeName;
  final Color brandColor;
  final String logoDomain;

  const _BrandPreview({
    required this.storeName,
    required this.brandColor,
    required this.logoDomain,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: brandColor,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: BrandLogo(
            storeName: storeName,
            logoDomain: logoDomain,
            width: 130,
            height: 80,
            fontSize: 24,
            backgroundColor: brandColor,
            showMonogram: true,
          ),
        ),
      ),
    );
  }
}

class _ColorPicker extends StatelessWidget {
  final int? selectedColor;
  final ValueChanged<int?> onChanged;

  const _ColorPicker({required this.selectedColor, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _Swatch(
              key: const Key('card-colour-auto'),
              label: 'Auto',
              selected: selectedColor == null,
              onTap: () => onChanged(null),
            ),
            for (final value in cardColorChoices) ...[
              const SizedBox(width: 10),
              _Swatch(
                key: Key('card-colour-$value'),
                color: Color(value),
                label: 'Colour',
                selected: selectedColor == value,
                onTap: () => onChanged(value),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  final Color? color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Swatch({
    super.key,
    this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Semantics(
      button: true,
      selected: selected,
      label: color == null ? 'Automatic colour' : 'Card colour',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: color == null ? 56 : 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color ?? palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? palette.strongText : palette.faintText,
              width: selected ? 3 : 1,
            ),
          ),
          child: color == null
              ? Text(label, style: const TextStyle(fontSize: 12))
              : selected
              ? const Icon(Icons.check, color: Colors.white, size: 20)
              : null,
        ),
      ),
    );
  }
}

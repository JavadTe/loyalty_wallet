import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:screen_brightness/screen_brightness.dart';

import 'add_card_screen.dart';
import 'brand_helper.dart';
import 'brand_logo.dart';
import 'loyalty_card.dart';
import 'loyalty_barcode_format.dart';

typedef CardChangedCallback =
    Future<String?> Function(LoyaltyCard previousCard, LoyaltyCard updatedCard);

typedef CardDeleteCallback = Future<String?> Function(LoyaltyCard card);

typedef CardShareCallback = Future<void> Function(LoyaltyCard card);

class CardDetailScreen extends StatefulWidget {
  final LoyaltyCard card;
  final CardChangedCallback onCardChanged;
  final CardDeleteCallback onDelete;
  final CardShareCallback? onShare;

  // Whether to turn the screen up to full brightness while the card is open.
  final bool fullBrightness;

  const CardDetailScreen({
    super.key,
    required this.card,
    required this.onCardChanged,
    required this.onDelete,
    this.onShare,
    this.fullBrightness = true,
  });

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  late LoyaltyCard currentCard;

  @override
  void initState() {
    super.initState();
    currentCard = widget.card;
    if (widget.fullBrightness) _setFullBrightness();
  }

  @override
  void dispose() {
    if (widget.fullBrightness) _restoreBrightness();
    super.dispose();
  }

  // Full brightness while a card is open so scanners can read the barcode.
  // Failures (e.g. in tests or on unsupported devices) are ignored.
  Future<void> _setFullBrightness() async {
    try {
      await ScreenBrightness().setApplicationScreenBrightness(1.0);
    } catch (_) {}
  }

  Future<void> _restoreBrightness() async {
    try {
      await ScreenBrightness().resetApplicationScreenBrightness();
    } catch (_) {}
  }

  LoyaltyCard _resultToCard(dynamic result) {
    if (result is LoyaltyCard) {
      final matchedStore = BrandHelper.findStoreByName(result.storeName);
      final memberNumber = result.memberNumber.trim();

      return LoyaltyCard(
        storeName: matchedStore?.name ?? result.storeName,
        memberNumber: memberNumber,
        barcodeNumber: memberNumber,
        barcodeFormat: result.barcodeFormat,
        cardColor: BrandHelper.getBrandColor(result.storeName),
        notes: result.notes,
        logoDomain: result.logoDomain.trim().isNotEmpty
            ? result.logoDomain.trim()
            : matchedStore?.domain ?? '',
        customColor: result.customColor,
      );
    }

    final rawStoreName = result['storeName'] ?? '';
    final memberNumber = result['memberNumber'] ?? '';
    final notes = result['notes'] ?? currentCard.notes;
    final rawLogoDomain = result['logoDomain'] ?? currentCard.logoDomain;
    final barcodeFormat = LoyaltyBarcodeFormat.fromStorage(
      result['barcodeFormat']?.toString(),
    );
    final matchedStore = BrandHelper.findStoreByName(rawStoreName);
    final storeName = matchedStore?.name ?? rawStoreName;
    final logoDomain = rawLogoDomain.toString().trim().isNotEmpty
        ? rawLogoDomain.toString().trim()
        : matchedStore?.domain ?? '';

    return LoyaltyCard(
      storeName: storeName,
      memberNumber: memberNumber,
      barcodeNumber: memberNumber,
      barcodeFormat: barcodeFormat,
      cardColor: BrandHelper.getBrandColor(storeName),
      notes: notes,
      logoDomain: logoDomain,
      customColor: result['customColor'] as int?,
    );
  }

  Future<void> _editCard() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddCardScreen(existingCard: currentCard),
      ),
    );

    if (result == null || !mounted) {
      return;
    }

    final editedCard = _resultToCard(result);
    final saveError = await widget.onCardChanged(currentCard, editedCard);

    if (!mounted) {
      return;
    }

    if (saveError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(saveError)));
      return;
    }

    setState(() {
      currentCard = editedCard;
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Card updated.')));
  }

  Future<void> _editNotes() async {
    String notesText = currentCard.notes;

    final savedNotes = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Notes'),
          content: TextFormField(
            initialValue: notesText,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText: 'Add notes for this card',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              notesText = value;
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(null);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(notesText.trim());
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (savedNotes == null || !mounted) {
      return;
    }

    final updatedCard = LoyaltyCard(
      storeName: currentCard.storeName,
      memberNumber: currentCard.memberNumber,
      barcodeNumber: currentCard.memberNumber,
      barcodeFormat: currentCard.barcodeFormat,
      cardColor: BrandHelper.getBrandColor(currentCard.storeName),
      notes: savedNotes,
      logoDomain: currentCard.logoDomain,
      customColor: currentCard.customColor,
    );
    final saveError = await widget.onCardChanged(currentCard, updatedCard);

    if (!mounted) {
      return;
    }

    if (saveError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(saveError)));
      return;
    }

    setState(() {
      currentCard = updatedCard;
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Notes saved.')));
  }

  Future<void> _confirmDelete() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete card?'),
          content: Text(
            'Are you sure you want to delete ${currentCard.storeName}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || !mounted) {
      return;
    }

    final deleteError = await widget.onDelete(currentCard);

    if (!mounted) {
      return;
    }

    if (deleteError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(deleteError)));
      return;
    }

    Navigator.pop(context);
  }

  Future<void> _copyCardNumber(String cardNumber) async {
    await Clipboard.setData(ClipboardData(text: cardNumber));

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Card number copied.')));
  }

  @override
  Widget build(BuildContext context) {
    final brandColor = currentCard.displayColor;

    final cardNumber = currentCard.memberNumber.trim();
    final hasCardNumber = cardNumber.isNotEmpty;
    final hasNotes = currentCard.notes.trim().isNotEmpty;
    final barcode = currentCard.barcodeFormat.barcode;
    final barcodeIsValid = barcode.isValid(cardNumber);
    final headerTextColor =
        ThemeData.estimateBrightnessForColor(brandColor) == Brightness.light
        ? Colors.black
        : Colors.white;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: brandColor,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: headerTextColor.withValues(alpha: 0.18),
                          ),
                          child: Text(
                            cardInitials(currentCard.storeName),
                            style: TextStyle(
                              color: headerTextColor,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            currentCard.storeName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: headerTextColor,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                    child: Column(
                      children: [
                        if (hasCardNumber && barcodeIsValid) ...[
                          BarcodeWidget(
                            barcode: barcode,
                            data: cardNumber,
                            width: double.infinity,
                            height: 180,
                            drawText: false,
                          ),
                          const SizedBox(height: 14),
                          SelectableText(
                            cardNumber,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 1.0,
                              color: Colors.black87,
                            ),
                          ),
                        ] else
                          Container(
                            width: double.infinity,
                            height: 140,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F1F4),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              hasCardNumber
                                  ? 'This barcode value is invalid.'
                                  : 'No card number added',
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 16,
                              ),
                            ),
                          ),

                        const SizedBox(height: 16),

                        if (hasCardNumber)
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.copy),
                              label: const Text('Copy card number'),
                              onPressed: () => _copyCardNumber(cardNumber),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (hasNotes) ...[
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(
                          Icons.sticky_note_2_outlined,
                          size: 20,
                          color: Color(0xFF8D6E00),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Notes',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF8D6E00),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      currentCard.notes,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 28),

            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Text(
                'MANAGE',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: Colors.black54,
                ),
              ),
            ),

            const SizedBox(height: 10),

            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _ManageTile(
                      icon: Icons.edit_outlined,
                      title: 'Edit card',
                      onTap: _editCard,
                    ),

                    _ManageTile(
                      icon: Icons.notes_outlined,
                      title: hasNotes ? 'Edit notes' : 'Add notes',
                      subtitle: hasNotes
                          ? 'Tap to update notes'
                          : 'No notes added',
                      onTap: _editNotes,
                    ),

                    if (widget.onShare != null)
                      _ManageTile(
                        icon: Icons.ios_share,
                        title: 'Share card',
                        subtitle: 'Send an encrypted copy to family',
                        onTap: () => widget.onShare!(currentCard),
                      ),

                    _ManageTile(
                      icon: Icons.photo_camera_outlined,
                      title: 'Photos',
                      subtitle: 'Coming later',
                      onTap: () {},
                    ),

                    _ManageTile(
                      icon: Icons.delete_outline,
                      title: 'Delete card',
                      isDanger: true,
                      showDivider: false,
                      onTap: _confirmDelete,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _ManageTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool isDanger;
  final bool showDivider;
  final VoidCallback onTap;

  const _ManageTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.isDanger = false,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDanger ? Colors.red : const Color(0xFF1E1B2E);

    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 2,
          ),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.08),
            ),
            child: Icon(icon, size: 22, color: color),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle!,
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
          trailing: Icon(Icons.chevron_right, size: 24, color: Colors.black38),
          onTap: onTap,
        ),
        if (showDivider)
          const Divider(height: 1, thickness: 0.6, indent: 72, endIndent: 16),
      ],
    );
  }
}

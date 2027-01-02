import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'add_card_screen.dart';
import 'api_credential_store.dart';
import 'api_settings_screen.dart';
import 'app_lock.dart';
import 'app_palette.dart';
import 'app_settings.dart';
import 'brand_helper.dart';
import 'backup.dart';
import 'brand_logo.dart';
import 'card_import_review.dart';
import 'card_order.dart';
import 'card_share.dart';
import 'card_storage.dart';
import 'card_detail_screen.dart';
import 'import_review_screen.dart';
import 'incoming_file.dart';
import 'loyalty_card.dart';
import 'loyalty_barcode_format.dart';
import 'settings_screen.dart';
import 'share_dialogs.dart';
import 'test_data.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LoyaltyWalletApp());
}

class LoyaltyWalletApp extends StatefulWidget {
  final CardStore? cardStore;
  final ApiCredentialStore? apiCredentialStore;
  final SettingsStore? settingsStore;
  final IncomingFileSource? incomingFiles;
  final BackupSaver? backupSaver;
  final AppAuthenticator? authenticator;

  const LoyaltyWalletApp({
    super.key,
    this.authenticator,
    this.cardStore,
    this.apiCredentialStore,
    this.settingsStore,
    this.incomingFiles,
    this.backupSaver,
  });

  @override
  State<LoyaltyWalletApp> createState() => _LoyaltyWalletAppState();
}

class _LoyaltyWalletAppState extends State<LoyaltyWalletApp> {
  late final SettingsController settingsController;
  late final AppAuthenticator authenticator =
      widget.authenticator ?? LocalAuthAuthenticator();

  @override
  void initState() {
    super.initState();
    settingsController = SettingsController(
      widget.settingsStore ?? SharedPreferencesSettingsStore(),
    );
    settingsController.load();
  }

  @override
  void dispose() {
    settingsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settingsController,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Loyalty Wallet',
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: settingsController.settings.themeMode,
          builder: (context, child) {
            // The phone's own text size, times the person's choice in
            // Settings, kept inside a safe range.
            final media = MediaQuery.of(context);
            final scale = effectiveTextScale(
              systemScale: media.textScaler.scale(1.0),
              size: settingsController.settings.textSize,
            );

            return MediaQuery(
              data: media.copyWith(textScaler: TextScaler.linear(scale)),
              child: AppLockGate(
                enabled: settingsController.settings.appLock,
                ready: settingsController.loaded,
                authenticator: authenticator,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          home: HomeScreen(
            cardStore: widget.cardStore,
            apiCredentialStore: widget.apiCredentialStore,
            settingsController: settingsController,
            incomingFiles: widget.incomingFiles,
            backupSaver: widget.backupSaver,
            authenticator: authenticator,
          ),
        );
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  final CardStore? cardStore;
  final ApiCredentialStore? apiCredentialStore;
  final SettingsController settingsController;
  final IncomingFileSource? incomingFiles;
  final BackupSaver? backupSaver;
  final AppAuthenticator? authenticator;

  const HomeScreen({
    super.key,
    this.authenticator,
    this.cardStore,
    this.apiCredentialStore,
    required this.settingsController,
    this.incomingFiles,
    this.backupSaver,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<LoyaltyCard> cards = [];
  late final CardStore cardStore;
  late final ApiCredentialStore apiCredentialStore;
  late final IncomingFileSource incomingFiles;
  SettingsController get settingsController => widget.settingsController;
  String? logoKey;
  String searchQuery = '';
  final TextEditingController searchController = TextEditingController();
  String? storageMessage;
  bool working = false;

  // Completes once the saved cards have been read, so a file that arrives while
  // the app is starting waits for them.
  Future<void> initialLoad = Future<void>.value();

  // True while a received file is being reviewed, so a second file waits.
  bool importInProgress = false;
  bool incomingWaiting = false;

  // True while the saved cards are being read, so the screen can show a
  // spinner instead of looking empty.
  bool loadingCards = true;

  // False until the saved cards have been read successfully, and again if the
  // read fails. Saving is blocked in that state, because writing the (empty)
  // list would erase the stored cards.
  bool storageReadable = false;

  // Saved records that could not be understood. They are written back
  // untouched on every save so a damaged record is never silently deleted.
  List<String> unreadableCardRecords = const [];

  bool get supportsPersonalApiKey {
    if (kIsWeb) return false;

    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  /// The card that already uses [memberNumber], at any store, or null.
  LoyaltyCard? cardUsingNumber(String memberNumber, {LoyaltyCard? ignoreCard}) {
    return findCardUsingNumber(cards, memberNumber, ignoreCard: ignoreCard);
  }

  /// The message for the add and edit form, or null when the number is free.
  String? duplicateMessageFor(String cardNumber, {LoyaltyCard? ignoreCard}) {
    final existing = cardUsingNumber(cardNumber, ignoreCard: ignoreCard);

    return existing == null ? null : duplicateCardNumberMessage(existing);
  }

  void showDuplicateMemberNumberMessage(LoyaltyCard existing) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(duplicateCardNumberMessage(existing))),
    );
  }

  @override
  void initState() {
    super.initState();
    cardStore = widget.cardStore ?? SecureCardStore();
    apiCredentialStore =
        widget.apiCredentialStore ?? SecureApiCredentialStore();
    incomingFiles = widget.incomingFiles ?? defaultIncomingFileSource();
    incomingFiles.listen(checkIncomingFile);
    loadLogoKey();
    initialLoad = loadCards();
    initialLoad.then((_) => checkIncomingFile());
  }

  @override
  void dispose() {
    incomingFiles.dispose();
    searchController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> shareCards(List<LoyaltyCard> cardsToShare) async {
    if (cardsToShare.isEmpty) {
      showMessage('There are no cards to share.');
      return;
    }

    final passphrase = await askNewPassphrase(context);

    if (passphrase == null || !mounted) return;

    setState(() => working = true);

    try {
      final bytes = await CardShareCodec.encode(cardsToShare, passphrase);

      await SharePlus.instance.share(
        ShareParams(
          text:
              'Loyalty Wallet cards. Open the Loyalty Wallet app, choose '
              '"Import cards" and select this file. I will send you the '
              'passphrase separately.',
          files: [XFile.fromData(bytes, mimeType: 'application/octet-stream')],
          fileNameOverrides: [CardShareCodec.defaultFileName],
        ),
      );
    } on CardShareException catch (error) {
      if (mounted) showMessage(error.message);
    } catch (_) {
      if (mounted) showMessage('Could not share the cards.');
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  /// Saves an encrypted copy of every card to a file the person chooses.
  Future<void> backupCards() async {
    if (cards.isEmpty) {
      showMessage('There are no cards to back up.');
      return;
    }

    final passphrase = await askNewPassphrase(
      context,
      note:
          'You will need this passphrase to restore the backup. '
          "It can't be recovered if forgotten.",
    );

    if (passphrase == null || !mounted) return;

    setState(() => working = true);

    try {
      final now = DateTime.now();
      final saved = await createBackup(
        cards: List<LoyaltyCard>.of(cards),
        passphrase: passphrase,
        now: now,
        saver: widget.backupSaver ?? saveBackupFile,
      );

      if (!mounted) return;

      if (saved) {
        await settingsController.update(
          settingsController.settings.copyWith(lastBackup: now),
        );

        if (mounted) showMessage('Backup saved.');
      }
    } on CardShareException catch (error) {
      if (mounted) showMessage(error.message);
    } catch (_) {
      if (mounted) showMessage('Could not save the backup.');
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<void> importCards({bool restore = false}) async {
    if (!storageReadable) {
      showMessage('Cards cannot be changed until your saved cards load.');
      return;
    }

    final List<int> bytes;

    try {
      final file = await FilePicker.pickFile(type: FileType.any);

      if (file == null || !mounted) return;

      final length = await file.length();

      if (length != null && length > CardShareCodec.maxFileBytes) {
        showMessage('This file is too large to be a card file.');
        return;
      }

      bytes = await file.readAsBytes();
    } catch (_) {
      if (mounted) showMessage('Could not open that file.');
      return;
    }

    if (!mounted) return;

    await importBytes(bytes, restore: restore);
  }

  /// Picks up a card file that another app sent here, such as one opened from
  /// the share sheet, and starts the same checked import as "Import cards".
  Future<void> checkIncomingFile() async {
    if (importInProgress) {
      incomingWaiting = true;
      return;
    }

    await initialLoad;

    if (!mounted) return;

    final incoming = await incomingFiles.take();

    if (incoming == null || !mounted) return;

    final error = incoming.error;

    if (error != null) {
      showMessage(error);
      return;
    }

    await importBytes(incoming.bytes ?? const []);
  }

  /// Imports the cards in [bytes], from the file picker or from another app.
  /// Only one import runs at a time; a file that arrives meanwhile waits.
  Future<void> importBytes(List<int> bytes, {bool restore = false}) async {
    if (importInProgress) return;

    importInProgress = true;

    try {
      await reviewAndImport(bytes, restore: restore);
    } finally {
      importInProgress = false;

      if (incomingWaiting) {
        incomingWaiting = false;
        checkIncomingFile();
      }
    }
  }

  Future<void> reviewAndImport(List<int> bytes, {bool restore = false}) async {
    if (!storageReadable) {
      showMessage('Cards cannot be changed until your saved cards load.');
      return;
    }

    if (bytes.length > CardShareCodec.maxFileBytes) {
      showMessage('This file is too large to be a card file.');
      return;
    }

    // Refuse anything that is not a card file before asking for a passphrase.
    if (!CardShareCodec.looksLikeCardFile(bytes)) {
      showMessage('This is not a Loyalty Wallet card file.');
      return;
    }

    final passphrase = await askExistingPassphrase(context);

    if (passphrase == null || !mounted) return;

    setState(() => working = true);

    ImportReview review;

    try {
      final decoded = await CardShareCodec.decodeDetailed(bytes, passphrase);
      review = buildImportReview(
        existing: cards,
        incoming: decoded.cards,
        skipped: decoded.skipped,
      );
    } on CardShareException catch (error) {
      if (mounted) {
        setState(() => working = false);
        showMessage(error.message);
      }
      return;
    } catch (_) {
      if (mounted) {
        setState(() => working = false);
        showMessage('Could not read that file.');
      }
      return;
    }

    if (!mounted) return;
    setState(() => working = false);

    if (!review.hasChoices) {
      showMessage(
        review.alreadyHave.isNotEmpty
            ? 'You already have all the cards in this file.'
            : review.invalidCount > 0
            ? 'No valid cards were found in this file.'
            : 'The file contains no cards.',
      );
      return;
    }

    final reviewed = await Navigator.push<ImportReview>(
      context,
      MaterialPageRoute(
        builder: (_) => ImportReviewScreen(review: review, restore: restore),
      ),
    );

    if (reviewed == null || !mounted) return;

    // Cards may have changed while the review was open, so apply the choices
    // to the wallet as it is now.
    final outcome = applyImportReview(cards, reviewed);

    if (outcome.added == 0 && outcome.updated == 0) {
      showMessage('No cards were changed.');
      return;
    }

    final saved = await saveCardList(outcome.cards);

    if (!mounted) return;

    if (!saved) {
      showMessage('Could not save the imported cards. Try again.');
      return;
    }

    setState(() {
      cards
        ..clear()
        ..addAll(outcome.cards);
    });

    showMessage(importSummary(outcome));
  }

  String importSummary(ImportOutcome outcome) {
    final parts = <String>[
      if (outcome.added > 0)
        outcome.added == 1 ? 'Added 1 card' : 'Added ${outcome.added} cards',
      if (outcome.updated > 0)
        outcome.updated == 1
            ? 'Updated 1 card'
            : 'Updated ${outcome.updated} cards',
    ];

    return '${parts.join('. ')}.';
  }

  // The user's own logo.dev key. Without one the app makes no network requests
  // and shows initials instead of logos.
  Future<void> loadLogoKey() async {
    String? key;

    try {
      key = await apiCredentialStore.readApiKey();
    } catch (_) {
      key = null;
    }

    if (!mounted) return;

    setState(() => logoKey = key);
  }

  /// A heading for a list of cards. [count], such as "(1/2)", is shown after
  /// it in grey.
  Widget sectionHeading(String text, {required Key key, String? count}) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      sliver: SliverToBoxAdapter(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              text,
              key: key,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            if (count != null) ...[
              const SizedBox(width: 8),
              Text(
                count,
                key: const Key('section-count'),
                style: TextStyle(
                  fontSize: 16,
                  color: AppPalette.of(context).mutedText,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget cardGrid(List<LoyaltyCard> shown) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      sliver: SliverGrid.builder(
        itemCount: shown.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.6,
        ),
        itemBuilder: (context, index) {
          final card = shown[index];

          return LoyaltyCardTile(
            card: card,
            logoKey: logoKey,
            onTap: () => openCardDetail(card),
            isFavourite: isFavourite(card),
            onToggleFavourite: () => toggleFavouriteCard(card),
          );
        },
      ),
    );
  }

  /// The home list. Pinned favourites have their own "Favourites" heading,
  /// then "My Cards" lists the rest A to Z. A search, or having no favourites,
  /// shows one "My Cards" list.
  List<Widget> cardSections() {
    final shown = filteredCards;
    final favouriteCount = searchQuery.isEmpty
        ? activeFavourites(
            cards,
            settingsController.settings.favouriteCardIds,
          ).length
        : 0;

    if (favouriteCount == 0) {
      return [
        sectionHeading('My Cards', key: const Key('my-cards-heading')),
        cardGrid(shown),
      ];
    }

    final others = shown.sublist(favouriteCount);

    return [
      sectionHeading(
        'Favourites',
        key: const Key('favourites-heading'),
        count: '($favouriteCount/$maxFavourites)',
      ),
      cardGrid(shown.sublist(0, favouriteCount)),
      if (others.isNotEmpty) ...[
        sectionHeading('My Cards', key: const Key('my-cards-heading')),
        cardGrid(others),
      ],
    ];
  }

  /// A reminder to back up, shown only when one is due (see
  /// [shouldRemindBackup]). "Later" hides it for a week.
  Widget backupReminder() {
    final settings = settingsController.settings;

    if (!storageReadable ||
        !shouldRemindBackup(
          enabled: settings.backupReminder,
          cardCount: cards.length,
          lastBackup: settings.lastBackup,
          snoozedUntil: settings.reminderSnoozedUntil,
          now: DateTime.now(),
        )) {
      return const SizedBox.shrink();
    }

    final palette = AppPalette.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Container(
        key: const Key('backup-reminder'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.noticeBackground,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              backupReminderText(settings.lastBackup),
              style: TextStyle(color: palette.noticeText),
            ),
            Row(
              children: [
                TextButton(
                  key: const Key('backup-reminder-backup'),
                  onPressed: backupCards,
                  child: const Text('Back up now'),
                ),
                TextButton(
                  key: const Key('backup-reminder-later'),
                  onPressed: () => settingsController.update(
                    settings.copyWith(
                      reminderSnoozedUntil: DateTime.now().add(
                        const Duration(days: backupSnoozeDays),
                      ),
                    ),
                  ),
                  child: const Text('Later'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> openApiSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ApiSettingsScreen(credentialStore: apiCredentialStore),
      ),
    );

    if (mounted) await loadLogoKey();
  }

  Future<void> openSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          controller: settingsController,
          onBackup: backupCards,
          onRestore: () => importCards(restore: true),
          authenticator: widget.authenticator,
        ),
      ),
    );
  }

  Future<void> loadCards() async {
    if (!loadingCards) setState(() => loadingCards = true);

    List<String> savedCards;

    try {
      savedCards = await cardStore.readCardStrings();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        loadingCards = false;
        storageReadable = false;
        storageMessage =
            'Could not read saved cards securely. Changes are disabled '
            'so your saved cards are not overwritten.';
      });
      return;
    }

    final loadedCards = <LoyaltyCard>[];
    final unreadableRecords = <String>[];
    var invalidCardCount = 0;

    // True when a saved record has no ID or format version yet, so it needs
    // writing back in the current format.
    var needsMigration = false;

    for (final cardString in savedCards) {
      try {
        final decoded = jsonDecode(cardString);

        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Card entry is not an object.');
        }

        final card = LoyaltyCard.fromJson(decoded);
        final memberNumber = card.memberNumber.trim();
        final matchedStore = BrandHelper.findStoreByName(card.storeName);

        if (!_recordIsCurrent(decoded)) {
          needsMigration = true;
        }

        loadedCards.add(
          LoyaltyCard(
            id: card.id,
            storeName: matchedStore?.name ?? card.storeName,
            memberNumber: memberNumber,
            memberId: card.memberId.trim(),
            barcodeFormat: card.barcodeFormat,
            notes: card.notes,
            logoDomain: card.logoDomain.trim().isNotEmpty
                ? card.logoDomain.trim()
                : matchedStore?.domain ?? '',
            customColor: card.customColor,
          ),
        );
      } catch (_) {
        invalidCardCount++;
        unreadableRecords.add(cardString);
      }
    }

    if (!mounted) return;

    setState(() {
      loadingCards = false;
      storageReadable = true;
      unreadableCardRecords = unreadableRecords;
      cards.clear();
      cards.addAll(loadedCards);
      storageMessage = invalidCardCount == 0
          ? null
          : '$invalidCardCount damaged card record was skipped. '
                'It is kept in storage and not deleted.';
    });

    // Give cards saved before IDs existed their new ID in storage, so each
    // card keeps the same ID from now on. If this write fails the cards still
    // work, and the next start tries again.
    if (needsMigration) {
      await saveCardList(loadedCards);
    }
  }

  // A record is current when it has an ID and the current format version.
  bool _recordIsCurrent(Map<String, dynamic> record) {
    final id = record['id'];

    return id is String &&
        id.trim().isNotEmpty &&
        record['formatVersion'] == LoyaltyCard.formatVersion;
  }

  Future<bool> saveCardList(Iterable<LoyaltyCard> cardsToSave) async {
    if (!storageReadable) {
      return false;
    }

    final cardStrings = [
      ...cardsToSave.map((card) => jsonEncode(card.toJson())),
      ...unreadableCardRecords,
    ];

    try {
      await cardStore.writeCardStrings(cardStrings);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The cards on the home screen. With no search, pinned favourites come
  /// first and the rest are A to Z. A search shows its matches A to Z only.
  List<LoyaltyCard> get filteredCards {
    if (searchQuery.isEmpty) {
      return orderForHome(cards, settingsController.settings.favouriteCardIds);
    }

    final query = searchQuery.toLowerCase();

    return sortedAlphabetically(
      cards.where((card) {
        return card.storeName.toLowerCase().contains(query) ||
            card.memberNumber.toLowerCase().contains(query) ||
            card.memberId.toLowerCase().contains(query);
      }).toList(),
    );
  }

  bool isFavourite(LoyaltyCard card) {
    return activeFavourites(
      cards,
      settingsController.settings.favouriteCardIds,
    ).contains(card.id);
  }

  /// Pins or unpins [card]. Returns whether it is a favourite afterwards.
  Future<bool> toggleFavouriteCard(LoyaltyCard card) async {
    final settings = settingsController.settings;
    final change = toggleFavourite(
      cards: cards,
      ids: settings.favouriteCardIds,
      cardId: card.id,
    );

    if (change.blocked) {
      showMessage(
        'You can pin up to $maxFavourites favourite cards. '
        'Remove one first.',
      );
      return false;
    }

    await settingsController.update(
      settings.copyWith(favouriteCardIds: change.ids),
    );

    if (mounted) setState(() {});

    return change.isFavourite;
  }

  LoyaltyCard cardFromResult(
    dynamic result, {
    String existingNotes = '',
    String existingLogoDomain = '',
  }) {
    if (result is LoyaltyCard) {
      final memberNumber = result.memberNumber.trim();
      final matchedStore = BrandHelper.findStoreByName(result.storeName);

      return LoyaltyCard(
        id: result.id,
        storeName: matchedStore?.name ?? result.storeName,
        memberNumber: memberNumber,
        memberId: result.memberId.trim(),
        barcodeFormat: result.barcodeFormat,
        notes: result.notes,
        logoDomain: result.logoDomain.trim().isNotEmpty
            ? result.logoDomain.trim()
            : matchedStore?.domain ?? '',
        customColor: result.customColor,
      );
    }

    final rawStoreName = result['storeName'] ?? '';
    final memberNumber = result['memberNumber'] ?? '';
    final memberId = (result['memberId'] ?? '').toString().trim();
    final notes = result['notes'] ?? existingNotes;
    final rawLogoDomain = result['logoDomain'] ?? existingLogoDomain;
    final barcodeFormat = LoyaltyBarcodeFormat.fromStorage(
      result['barcodeFormat']?.toString(),
    );
    final matchedStore = BrandHelper.findStoreByName(rawStoreName);
    final storeName = matchedStore?.name ?? rawStoreName;
    final logoDomain = rawLogoDomain.toString().trim().isNotEmpty
        ? rawLogoDomain.toString().trim()
        : matchedStore?.domain ?? '';

    return LoyaltyCard(
      id: result['id'] as String?,
      storeName: storeName,
      memberNumber: memberNumber,
      memberId: memberId,
      barcodeFormat: barcodeFormat,
      notes: notes,
      logoDomain: logoDomain,
      customColor: result['customColor'] as int?,
    );
  }

  Future<void> openCardDetail(LoyaltyCard card) async {
    Future<String?> updateCard(
      LoyaltyCard previousCard,
      LoyaltyCard updatedCard,
    ) async {
      final cardWithSameNumber = cardUsingNumber(
        updatedCard.memberNumber,
        ignoreCard: previousCard,
      );

      if (cardWithSameNumber != null) {
        return duplicateCardNumberMessage(cardWithSameNumber);
      }

      final cardIndex = cards.indexOf(previousCard);

      if (cardIndex == -1) {
        return 'This card is no longer available.';
      }

      final updatedCards = List<LoyaltyCard>.of(cards);
      updatedCards[cardIndex] = updatedCard;

      try {
        final saved = await saveCardList(updatedCards);

        if (!saved) {
          return 'Could not save changes. Please try again.';
        }
      } catch (_) {
        return 'Could not save changes. Please try again.';
      }

      if (mounted) {
        setState(() {
          cards[cardIndex] = updatedCard;
        });
      }

      return null;
    }

    Future<String?> deleteCard(LoyaltyCard cardToDelete) async {
      final cardIndex = cards.indexOf(cardToDelete);

      if (cardIndex == -1) {
        return 'This card is no longer available.';
      }

      final updatedCards = List<LoyaltyCard>.of(cards)..removeAt(cardIndex);

      try {
        final saved = await saveCardList(updatedCards);

        if (!saved) {
          return 'Could not delete the card. Please try again.';
        }
      } catch (_) {
        return 'Could not delete the card. Please try again.';
      }

      if (mounted) {
        setState(() {
          cards.removeAt(cardIndex);
        });
      }

      return null;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CardDetailScreen(
          card: card,
          onCardChanged: updateCard,
          onDelete: deleteCard,
          onShare: (cardToShare) => shareCards([cardToShare]),
          isFavourite: isFavourite(card),
          onToggleFavourite: toggleFavouriteCard,
          cardNumberCheck: (number, editing) =>
              duplicateMessageFor(number, ignoreCard: editing),
          fullBrightness: settingsController.settings.fullBrightness,
          keepAwake: settingsController.settings.keepScreenAwake,
          logoKey: logoKey,
        ),
      ),
    );
  }

  Future<void> addNewCard() async {
    final newCardResult = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddCardScreen(
          cardNumberCheck: (number) => duplicateMessageFor(number),
        ),
      ),
    );

    if (!mounted || newCardResult == null) {
      return;
    }

    final newCard = cardFromResult(newCardResult);

    final cardWithSameNumber = cardUsingNumber(newCard.memberNumber);

    if (cardWithSameNumber != null) {
      showDuplicateMemberNumberMessage(cardWithSameNumber);
      return;
    }

    final updatedCards = List<LoyaltyCard>.of(cards)..add(newCard);
    final saved = await saveCardList(updatedCards);

    if (!mounted) return;

    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the card. Try again.')),
      );
      return;
    }

    setState(() {
      cards.add(newCard);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Loyalty Wallet'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Share or import cards',
            icon: const Icon(Icons.swap_horiz),
            onSelected: (value) {
              if (value == 'share') {
                shareCards(List<LoyaltyCard>.of(cards));
              } else {
                importCards();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'share', child: Text('Share all cards')),
              PopupMenuItem(value: 'import', child: Text('Import cards')),
            ],
          ),
          if (supportsPersonalApiKey)
            IconButton(
              icon: const Icon(Icons.key_outlined),
              tooltip: 'Personal API settings',
              onPressed: openApiSettings,
            ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: openSettings,
          ),
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.science),
              tooltip: 'Load Test Cards',
              onPressed: () async {
                final testCards = TestData.cards();
                final saved = await saveCardList(testCards);

                if (!context.mounted) return;

                if (!saved) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Could not save the test cards.'),
                    ),
                  );
                  return;
                }

                setState(() {
                  cards
                    ..clear()
                    ..addAll(testCards);
                });
              },
            ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (working) const LinearProgressIndicator(),
                    Text(
                      'Your loyalty cards in one place',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppPalette.of(context).mutedText,
                      ),
                    ),

                    if (storageMessage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppPalette.of(context).noticeBackground,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              storageMessage!,
                              style: TextStyle(
                                color: AppPalette.of(context).noticeText,
                              ),
                            ),
                            if (!storageReadable)
                              TextButton(
                                onPressed: loadCards,
                                child: const Text('Try again'),
                              ),
                          ],
                        ),
                      ),
                    ],

                    ListenableBuilder(
                      listenable: settingsController,
                      builder: (context, _) => backupReminder(),
                    ),

                    const SizedBox(height: 24),

                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: 'Search cards',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: searchQuery.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close),
                                tooltip: 'Clear search',
                                onPressed: () {
                                  searchController.clear();
                                  setState(() {
                                    searchQuery = '';
                                  });
                                },
                              ),
                        filled: true,
                        fillColor: AppPalette.of(context).searchFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (value) {
                        setState(() {
                          searchQuery = value;
                        });
                      },
                    ),

                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
            if (loadingCards)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else
              ...cardSections(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: addNewCard,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class LoyaltyCardTile extends StatelessWidget {
  final LoyaltyCard card;
  final VoidCallback onTap;
  final String? logoKey;

  /// Whether the card is pinned, and what the star on the tile does. With no
  /// [onToggleFavourite] the tile shows no star.
  final bool isFavourite;
  final VoidCallback? onToggleFavourite;

  const LoyaltyCardTile({
    super.key,
    required this.card,
    required this.onTap,
    this.logoKey,
    this.isFavourite = false,
    this.onToggleFavourite,
  });

  @override
  Widget build(BuildContext context) {
    final brandColor = card.displayColor;
    final isLight =
        ThemeData.estimateBrightnessForColor(brandColor) == Brightness.light;

    // Flat tile with small corners. Light colours get a thin outline so they
    // do not blend into the page background.
    return Material(
      color: brandColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: isLight
            ? BorderSide(color: Colors.black.withValues(alpha: 0.12))
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        // The tile is a fixed shape, so its text ignores the text size setting.
        // This keeps the grid tidy at any size. The card screen and the rest
        // of the app still follow the setting.
        child: MediaQuery.withNoTextScaling(
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: BrandLogo(
                    storeName: card.storeName,
                    logoDomain: card.logoDomain,
                    logoKey: logoKey,
                    width: 150,
                    height: 90,
                    fontSize: 24,
                    backgroundColor: brandColor,
                    showMonogram: true,
                  ),
                ),
              ),
              if (onToggleFavourite != null)
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    key: Key('favourite-${card.id}'),
                    tooltip: isFavourite
                        ? 'Remove from favourites'
                        : 'Add to favourites',
                    iconSize: 22,
                    visualDensity: VisualDensity.compact,
                    color: (isLight ? Colors.black : Colors.white).withValues(
                      alpha: isFavourite ? 0.9 : 0.45,
                    ),
                    icon: Icon(isFavourite ? Icons.star : Icons.star_border),
                    onPressed: onToggleFavourite,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

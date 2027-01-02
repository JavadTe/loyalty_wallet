import 'package:material_ui/material_ui.dart';

import 'app_palette.dart';
import 'card_import_review.dart';

/// Shows the cards from a shared file before anything is added, so the person
/// can check them and decide what to do with each one. Everything is shown as
/// plain text. Pops the [ImportReview] with the choices, or null on cancel.
class ImportReviewScreen extends StatefulWidget {
  final ImportReview review;

  /// True when the cards come from the person's own backup, which changes the
  /// words on the screen but nothing about what it checks.
  final bool restore;

  const ImportReviewScreen({
    super.key,
    required this.review,
    this.restore = false,
  });

  @override
  State<ImportReviewScreen> createState() => _ImportReviewScreenState();
}

class _ImportReviewScreenState extends State<ImportReviewScreen> {
  ImportReview get review => widget.review;

  Widget heading(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 4),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget note(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(color: AppPalette.of(context).mutedText),
      ),
    );
  }

  Widget newCardTile(ImportEntry entry, int index) {
    return CheckboxListTile(
      key: Key('import-new-$index'),
      contentPadding: EdgeInsets.zero,
      value: entry.include,
      onChanged: (value) => setState(() => entry.include = value ?? false),
      title: Text(entry.incoming.storeName),
      subtitle: Text(
        entry.incoming.memberId.isEmpty
            ? entry.incoming.memberNumber
            : '${entry.incoming.memberNumber}  (member ${entry.incoming.memberId})',
      ),
    );
  }

  Widget sameStoreTile(ImportEntry entry, int index) {
    final existing = entry.existing;

    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.incoming.storeName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text('You have: ${existing?.memberNumber ?? ''}'),
            Text('In the file: ${entry.incoming.memberNumber}'),
            const SizedBox(height: 8),
            SegmentedButton<SameStoreChoice>(
              key: Key('import-choice-$index'),
              showSelectedIcon: false,
              segments: [
                const ButtonSegment(
                  value: SameStoreChoice.skip,
                  label: Text('Skip'),
                ),
                ButtonSegment(
                  value: SameStoreChoice.update,
                  label: const Text('Update'),
                  enabled: entry.canUpdate,
                ),
                const ButtonSegment(
                  value: SameStoreChoice.keepBoth,
                  label: Text('Keep both'),
                ),
              ],
              selected: {entry.choice},
              onSelectionChanged: (choice) =>
                  setState(() => entry.choice = choice.first),
            ),
            const SizedBox(height: 6),
            Text(
              entry.canUpdate
                  ? 'Update replaces the number on your card. Your notes and '
                        'colour are kept.'
                  : 'Another card in this file already offers to update '
                        'your card.',
              style: TextStyle(
                fontSize: 12,
                color: AppPalette.of(context).mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final newCards = review.newCards;
    final sameStore = review.sameStore;
    final alreadyHave = review.alreadyHave;
    final total = review.addCount + review.updateCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.restore ? 'Restore from backup' : 'Review cards'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          note(
            widget.restore
                ? 'These are the cards in your backup. Nothing is added until '
                      'you choose, and cards you already have are never '
                      'deleted. Only names and numbers are restored. Nothing '
                      'in the file is run or opened.'
                : 'Check these cards before they are added. Only names and '
                      'numbers are imported. Nothing in the file is run or '
                      'opened.',
          ),
          if (review.invalidCount > 0)
            note(
              review.invalidCount == 1
                  ? '1 entry in the file was not valid and was left out.'
                  : '${review.invalidCount} entries in the file were not '
                        'valid and were left out.',
            ),
          if (newCards.isNotEmpty) ...[
            heading('New cards'),
            note('These are not in your wallet yet.'),
            for (var i = 0; i < newCards.length; i++)
              newCardTile(newCards[i], i),
          ],
          if (sameStore.isNotEmpty) ...[
            heading('Same store, different number'),
            note(
              'You already have a card for these stores. Choose whether to '
              'update your card or keep both.',
            ),
            for (var i = 0; i < sameStore.length; i++)
              sameStoreTile(sameStore[i], i),
          ],
          if (alreadyHave.isNotEmpty) ...[
            heading('Already in your wallet'),
            note('These card numbers are already used, so they are skipped.'),
            for (final entry in alreadyHave)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '${entry.incoming.storeName}  ${entry.incoming.memberNumber}',
                ),
              ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const Key('import-confirm'),
                  onPressed: total == 0
                      ? null
                      : () => Navigator.of(context).pop(review),
                  child: Text(
                    total == 0
                        ? (widget.restore
                              ? 'Nothing to restore'
                              : 'Nothing to import')
                        : total == 1
                        ? (widget.restore ? 'Restore 1 card' : 'Import 1 card')
                        : (widget.restore
                              ? 'Restore $total cards'
                              : 'Import $total cards'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

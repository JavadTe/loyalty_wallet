import 'package:material_ui/material_ui.dart';

import 'app_palette.dart';

import 'brand_helper.dart';
import 'store_brand.dart';
import 'store_index.dart';

class SelectStoreScreen extends StatefulWidget {
  const SelectStoreScreen({super.key});

  @override
  State<SelectStoreScreen> createState() => _SelectStoreScreenState();
}

class _SelectStoreScreenState extends State<SelectStoreScreen> {
  String searchQuery = '';

  // One key per heading, so tapping a letter can scroll to it.
  final Map<String, GlobalKey> sectionKeys = {
    for (final letter in storeLetters) letter: GlobalKey(),
  };

  List<StoreBrand> get filteredStores {
    if (searchQuery.trim().isEmpty) {
      return availableStores;
    }

    return availableStores.where((store) {
      return BrandHelper.storeMatchesSearch(store, searchQuery);
    }).toList();
  }

  void jumpToLetter(String letter, Map<String, List<StoreBrand>> groups) {
    final target = nearestLetterWithStores(letter, groups);

    if (target == null) return;

    final sectionContext = sectionKeys[target]?.currentContext;

    if (sectionContext == null) return;

    Scrollable.ensureVisible(
      sectionContext,
      alignment: 0,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = groupStoresByLetter(filteredStores);
    final searching = searchQuery.trim().isNotEmpty;
    final showIndex = !searching && groups.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Select store')),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 20, showIndex ? 40 : 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Search store name',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppPalette.of(context).surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        searchQuery = value;
                      });
                    },
                  ),

                  const SizedBox(height: 20),

                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context, null);
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('Add manually'),
                  ),

                  const SizedBox(height: 12),

                  if (groups.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'No stores match. Use Add manually instead.',
                        textAlign: TextAlign.center,
                      ),
                    ),

                  for (final letter in storeLetters)
                    if (groups.containsKey(letter)) ...[
                      Padding(
                        key: ValueKey('section-$letter'),
                        padding: const EdgeInsets.only(top: 12, bottom: 8),
                        child: SizedBox(
                          key: sectionKeys[letter],
                          child: Text(
                            letter,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppPalette.of(context).mutedText,
                            ),
                          ),
                        ),
                      ),
                      for (final store in groups[letter]!) _StoreTile(store),
                    ],
                ],
              ),
            ),
            if (showIndex)
              Positioned(
                right: 0,
                top: 8,
                bottom: 8,
                width: 32,
                child: _LetterIndex(
                  activeLetters: groups.keys.toSet(),
                  onSelect: (letter) => jumpToLetter(letter, groups),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The A to Z strip down the right-hand side. Tap or drag on it to jump.
class _LetterIndex extends StatelessWidget {
  final Set<String> activeLetters;
  final ValueChanged<String> onSelect;

  const _LetterIndex({required this.activeLetters, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemHeight = constraints.maxHeight / storeLetters.length;

        String letterAt(double dy) {
          final index = (dy / itemHeight).floor().clamp(
            0,
            storeLetters.length - 1,
          );

          return storeLetters[index];
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => onSelect(letterAt(details.localPosition.dy)),
          onVerticalDragStart: (details) =>
              onSelect(letterAt(details.localPosition.dy)),
          onVerticalDragUpdate: (details) =>
              onSelect(letterAt(details.localPosition.dy)),
          child: Column(
            children: [
              for (final letter in storeLetters)
                SizedBox(
                  key: ValueKey('letter-$letter'),
                  height: itemHeight,
                  child: Center(
                    child: Text(
                      letter,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: activeLetters.contains(letter)
                            ? AppPalette.of(context).text
                            : AppPalette.of(context).dimText,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _StoreTile extends StatelessWidget {
  final StoreBrand store;

  const _StoreTile(this.store);

  @override
  Widget build(BuildContext context) {
    final brandColor = Color(store.color);
    final textColor =
        ThemeData.estimateBrightnessForColor(brandColor) == Brightness.light
        ? Colors.black
        : Colors.white;

    return Card(
      elevation: 0,
      color: AppPalette.of(context).surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ListTile(
        leading: SizedBox(
          width: 48,
          height: 48,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: brandColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                store.name.characters.first.toUpperCase(),
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ),
          ),
        ),
        title: Text(
          store.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(store.domain),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.pop(context, store);
        },
      ),
    );
  }
}

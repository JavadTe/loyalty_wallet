import 'package:flutter/material.dart';

import 'brand_helper.dart';
import 'store_brand.dart';

class SelectStoreScreen extends StatefulWidget {
  const SelectStoreScreen({super.key});

  @override
  State<SelectStoreScreen> createState() => _SelectStoreScreenState();
}

class _SelectStoreScreenState extends State<SelectStoreScreen> {
  String searchQuery = '';

  List<StoreBrand> get filteredStores {
    if (searchQuery.trim().isEmpty) {
      return availableStores;
    }

    return availableStores.where((store) {
      return BrandHelper.storeMatchesSearch(store, searchQuery);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final stores = filteredStores;

    return Scaffold(
      appBar: AppBar(title: const Text('Select store')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search store name',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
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

            const SizedBox(height: 20),

            ...stores.map((store) {
              final brandColor = Color(store.color);
              final textColor =
                  ThemeData.estimateBrightnessForColor(brandColor) ==
                      Brightness.light
                  ? Colors.black
                  : Colors.white;

              return Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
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
            }),
          ],
        ),
      ),
    );
  }
}

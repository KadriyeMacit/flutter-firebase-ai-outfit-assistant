import 'package:flutter/foundation.dart';
import 'package:outfit_shared/outfit_shared.dart';

/// A simple in-memory wardrobe. Enough for the demo; not persisted.
class Wardrobe extends ChangeNotifier {
  final List<ClothingItem> _items = [];

  List<ClothingItem> get items => List.unmodifiable(_items);

  /// Short descriptions sent to the Genkit flow.
  List<String> get descriptions =>
      _items.map((k) => '${k.color} ${k.description}').toList();

  void add(ClothingItem item) {
    _items.add(item);
    notifyListeners();
  }

  /// Lets the Genkit demo start without taking photos first.
  void loadSample() {
    _items
      ..clear()
      ..addAll([
        ClothingItem(
          type: 'top',
          color: 'white',
          tags: ['shirt', 'classic'],
          description: 'satin shirt',
        ),
        ClothingItem(
          type: 'outerwear',
          color: 'navy',
          tags: ['blazer', 'formal'],
          description: 'blazer jacket',
        ),
        ClothingItem(
          type: 'bottom',
          color: 'black',
          tags: ['trousers', 'tailored'],
          description: 'high-waisted tailored trousers',
        ),
        ClothingItem(
          type: 'dress',
          color: 'emerald green',
          tags: ['midi', 'evening'],
          description: 'midi satin dress',
        ),
        ClothingItem(
          type: 'shoes',
          color: 'beige',
          tags: ['heels'],
          description: 'heeled shoes',
        ),
      ]);
    notifyListeners();
  }
}

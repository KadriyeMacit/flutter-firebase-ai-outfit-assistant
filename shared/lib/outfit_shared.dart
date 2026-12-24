/// Types shared by the Flutter app and the Genkit server.
///
/// Running `dart run build_runner build` generates `outfit_shared.g.dart`,
/// which provides the `ClothingItem`, `StyleRequest` and `Outfit` classes
/// (fromJson / toJson / $schema).
library;

import 'package:schemantic/schemantic.dart';

part 'outfit_shared.g.dart';

/// The model used by the Genkit `suggestOutfitFlow`. The app bar shows the same name.
const styleModelName = 'gemini-3.5-flash-lite';

/// Clothing details that AI Logic extracts from a photo.
@Schema()
abstract class $ClothingItem {
  /// top | bottom | dress | outerwear | shoes | accessory
  String get type;
  String get color;
  List<String> get tags;
  String get description;
}

/// Input of the Genkit flow.
@Schema()
abstract class $StyleRequest {
  String get event;
  String get city;

  /// Short descriptions of the wardrobe pieces, e.g. "navy blazer jacket".
  List<String> get wardrobe;
}

/// Output of the Genkit flow.
@Schema()
abstract class $Outfit {
  List<String> get items;
  String get reasoning;

  /// A catalog item that is not in the wardrobe but would complete the outfit.
  String? get missingItem;
}

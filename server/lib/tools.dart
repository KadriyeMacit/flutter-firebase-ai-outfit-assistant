import 'package:genkit/genkit.dart';
import 'package:schemantic/schemantic.dart';

part 'tools.g.dart';

@Schema()
abstract class $CityInput {
  String get city;
}

@Schema()
abstract class $CatalogInput {
  /// top | bottom | dress | outerwear | shoes | accessory
  String get type;
  String get color;
}

/// Fixed data so the network can't surprise us on stage. A real app would
/// call a weather API here.
const _weather = <String, String>{
  'istanbul': '11°C, rainy and windy',
  'ankara': '4°C, clear and cold',
  'izmir': '17°C, partly cloudy',
  'antalya': '21°C, sunny',
  'bursa': '9°C, foggy',
  'eskisehir': '3°C, dry and cold',
  'trabzon': '12°C, heavy rain',
  'erzurum': '-8°C, snowy',
  'adana': '19°C, clear',
  'konya': '2°C, frosty',
  'gaziantep': '10°C, cloudy',
  'mugla': '18°C, sunny and windy',
};

/// Maps spellings like "İstanbul", "ISTANBUL" and "Eskişehir" to the same key.
/// In Dart, 'İ'.toLowerCase() returns "i̇" (i + combining dot), so Turkish
/// letters are simplified by hand first.
String _cityKey(String city) {
  const turkish = {
    'İ': 'i',
    'I': 'i',
    'ı': 'i',
    'Ş': 's',
    'ş': 's',
    'Ğ': 'g',
    'ğ': 'g',
    'Ü': 'u',
    'ü': 'u',
    'Ö': 'o',
    'ö': 'o',
    'Ç': 'c',
    'ç': 'c',
  };
  final plain = city.trim().split('').map((c) => turkish[c] ?? c).join();
  return plain.toLowerCase();
}

const _catalog = <Map<String, String>>[
  {'type': 'outerwear', 'color': 'beige', 'name': 'Beige trench coat'},
  {'type': 'outerwear', 'color': 'black', 'name': 'Black wool coat'},
  {'type': 'shoes', 'color': 'black', 'name': 'Black leather boots'},
  {'type': 'shoes', 'color': 'white', 'name': 'White sneakers'},
  {'type': 'accessory', 'color': 'navy', 'name': 'Navy umbrella'},
  {'type': 'accessory', 'color': 'gold', 'name': 'Thin gold necklace'},
  {'type': 'top', 'color': 'white', 'name': 'White satin shirt'},
  {'type': 'bottom', 'color': 'black', 'name': 'Black tailored trousers'},
];

/// Registers the tools the flows use. The model calls them by name.
void registerTools(Genkit ai) {
  ai.defineTool(
    name: 'getWeather',
    description: 'Returns today\'s weather for a city.',
    inputSchema: CityInput.$schema,
    outputSchema: .string(),
    fn: (input, _) async {
      final weather = _weather[_cityKey(input.city)];
      return .response(weather ?? '15°C, weather unknown');
    },
  );

  ai.defineTool(
    name: 'searchCatalog',
    description:
        'Searches the store catalog by type and color. Use this to suggest a '
        'piece missing from the wardrobe.',
    inputSchema: CatalogInput.$schema,
    outputSchema: .string(),
    fn: (input, _) async {
      final color = input.color.toLowerCase().trim();
      final sameType = _catalog.where((p) => p['type'] == input.type).toList();
      final exact = sameType.where((p) => p['color'] == color).toList();
      final result = exact.isNotEmpty ? exact : sameType;
      if (result.isEmpty) return .response('No matching catalog item.');
      return .response(result.map((p) => p['name']).join(', '));
    },
  );
}

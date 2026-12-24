import 'dart:io';

import 'package:genkit/genkit.dart';
import 'package:genkit/io.dart';
import 'package:genkit_google_genai/genkit_google_genai.dart';
import 'package:outfit_server/tools.dart';
import 'package:outfit_shared/outfit_shared.dart';
import 'package:logging/logging.dart';

/// Per-request authorization.
///
/// For the demo this is a simple shared-key check (the DEMO_KEY environment
/// variable). In production, verify the Firebase Auth ID token and the
/// App Check token in the `X-Firebase-AppCheck` header here.
Future<Map<String, dynamic>> demoAuth(RequestData request) async {
  final expected = Platform.environment['DEMO_KEY'];
  if (expected == null || expected.isEmpty) return {};
  if (request.headers['x-demo-key'] != expected) {
    throw GenkitException('Unauthorized', status: StatusCode.unauthenticated);
  }
  return {'demo': true};
}

Future<void> main() async {
  // Read from the GEMINI_API_KEY environment variable; the key stays on the server.
  final ai = Genkit(plugins: [googleAI()]);

  registerTools(ai);

  final suggestOutfitFlow = ai.defineFlow(
    name: 'suggestOutfitFlow',
    inputSchema: StyleRequest.$schema,
    outputSchema: Outfit.$schema,
    fn: (input, _) async {
      final res = await ai.generate(
        model: googleAI.gemini(styleModelName),
        prompt:
            '''
You are a style assistant. Suggest an outfit from the user's wardrobe.

Event: ${input.event}
City: ${input.city}
Wardrobe:
${input.wardrobe.map((p) => '- $p').join('\n')}

Rules:
- First check the city's weather with the getWeather tool.
- Put only wardrobe pieces in "items".
- If the outfit is missing a piece, search with searchCatalog and put the single
  item you find in "missingItem". Leave that field empty if nothing is missing.
- In "reasoning", explain the choice in two English sentences that mention the
  weather and the event.
- Reply in English.
''',
        // genkit 1.0.x: `toolNames`. Older versions and some docs call this
        // parameter `tools`.
        toolNames: ['getWeather', 'searchCatalog'],
        outputSchema: Outfit.$schema,
        use: [retry(maxRetries: 2)],
      );

      final outfit = res.output;
      if (outfit == null) {
        throw GenkitException(
          'The model did not return a schema-compliant response.',
          status: StatusCode.internal,
        );
      }
      return outfit;
    },
  );

  Logger.root.onRecord.listen((r) => stdout.writeln(r));

  final router = GenkitRouter()
    ..addAction(suggestOutfitFlow, contextProvider: demoAuth);

  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  await router.serve(port: port); // POST /suggestOutfitFlow
}

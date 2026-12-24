import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:genkit/client.dart';
import 'package:outfit_shared/outfit_shared.dart';

/// Calls the server's `suggestOutfitFlow` with typed input and output.
///
/// The input and output types live in the same package as the server's
/// (outfit_shared), so there is no hand-written JSON mapping.
class StyleService {
  StyleService({required this.baseUrl, this.demoKey});

  final String baseUrl;
  final String? demoKey;

  late final _suggestOutfit = defineRemoteAction(
    url: '$baseUrl/suggestOutfitFlow',
    inputSchema: StyleRequest.$schema,
    outputSchema: Outfit.$schema,
  );

  Future<Outfit> suggest(StyleRequest request) async {
    // Send the App Check token in a header so the server can also verify
    // that the request comes from the real app.
    String? appCheckToken;
    try {
      appCheckToken = await FirebaseAppCheck.instance.getToken();
    } catch (_) {
      appCheckToken = null;
    }

    return _suggestOutfit(
      input: request,
      headers: {
        'X-Firebase-AppCheck': ?appCheckToken,
        'x-demo-key': ?demoKey,
      },
    );
  }
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:outfit_shared/outfit_shared.dart';

import 'model_provider.dart';

/// Extracts clothing details from a photo with Firebase AI Logic.
class ClothingLabeler {
  ClothingLabeler(this._models);

  final ModelProvider _models;

  /// The shape of the JSON the model returns. Fields are required by default.
  static final _schema = Schema.object(
    properties: {
      'type': Schema.enumString(
        enumValues: [
          'top',
          'bottom',
          'dress',
          'outerwear',
          'shoes',
          'accessory',
        ],
      ),
      'color': Schema.string(),
      'tags': Schema.array(items: Schema.string()),
      'description': Schema.string(),
    },
  );

  /// Structured output: returns a [ClothingItem] instead of free text.
  Future<ClothingItem> label(Uint8List bytes, String mimeType) async {
    final model = _models.model(
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: _schema,
      ),
    );
    final res = await model.generateContent([
      Content.multi([
        TextPart(
          'Classify the main clothing item in the photo. "color" is a single '
          'English color name, "tags" is at most five short English tags, '
          'and "description" is an English description of at most five words '
          'that does not include the color.',
        ),
        InlineDataPart(mimeType, bytes),
      ]),
    ]);
    final text = res.text;
    if (text == null || text.isEmpty) {
      throw StateError('The model returned an empty response.');
    }
    // The schema guides the model; the client still does the final validation.
    return ClothingItem.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  /// Streaming reply: the first words show up before the whole reply is ready.
  Stream<String> describe(Uint8List bytes, String mimeType) {
    final model = _models.model(
      systemInstruction: Content.system(
        'You are a style assistant. Write short, warm English.',
      ),
    );
    return model
        .generateContentStream([
          Content.multi([
            TextPart(
              'Describe this outfit in two sentences and suggest what to wear with it.',
            ),
            InlineDataPart(mimeType, bytes),
          ]),
        ])
        .map((chunk) => chunk.text ?? '');
  }
}

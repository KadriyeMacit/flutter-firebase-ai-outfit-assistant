import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:outfit_shared/outfit_shared.dart';

import '../ai/clothing_labeler.dart';
import '../wardrobe.dart';

/// Demo 1: Firebase AI Logic. Pick a photo, get typed labels and a streaming caption.
class LabelScreen extends StatefulWidget {
  const LabelScreen({
    super.key,
    required this.labeler,
    required this.wardrobe,
  });

  final ClothingLabeler labeler;
  final Wardrobe wardrobe;

  @override
  State<LabelScreen> createState() => _LabelScreenState();
}

class _LabelScreenState extends State<LabelScreen> {
  Uint8List? _bytes;
  ClothingItem? _item;
  String _description = '';
  String? _error;
  bool _loading = false;
  Duration? _firstChunk;
  Duration? _labelTime;

  Future<void> _pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final mime = file.mimeType ?? 'image/jpeg';

    setState(() {
      _bytes = bytes;
      _item = null;
      _description = '';
      _error = null;
      _firstChunk = null;
      _labelTime = null;
      _loading = true;
    });

    final sw = Stopwatch()..start();
    try {
      // Two calls in parallel: typed JSON and streaming text.
      final label = widget.labeler.label(bytes, mime).then((item) {
        if (!mounted) return;
        setState(() {
          _item = item;
          _labelTime = sw.elapsed;
        });
        widget.wardrobe.add(item);
      });
      final describe = () async {
        await for (final chunk in widget.labeler.describe(bytes, mime)) {
          if (!mounted) return;
          setState(() {
            _firstChunk ??= sw.elapsed;
            _description += chunk;
          });
        }
      }();
      await Future.wait([label, describe]).timeout(const Duration(seconds: 45));
    } on TimeoutException {
      if (mounted) {
        setState(() => _error = 'Labeling timed out. Please try again.');
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = _item;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _loading ? null : () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Pick photo'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _loading ? null : () => _pick(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Take photo'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_bytes != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(_bytes!, height: 260, fit: BoxFit.cover),
          ),
        if (_loading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        if (item != null) ...[
          const SizedBox(height: 16),
          Text('Structured output', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(label: Text('type: ${item.type}')),
              Chip(label: Text('color: ${item.color}')),
              for (final tag in item.tags) Chip(label: Text(tag)),
            ],
          ),
          Text(
            '${item.description} · ${_labelTime?.inMilliseconds ?? 0} ms · '
            'added to wardrobe',
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (_description.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Streaming reply · first chunk ${_firstChunk?.inMilliseconds ?? 0} ms',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Text(_description, style: theme.textTheme.bodyLarge),
        ],
      ],
    );
  }
}

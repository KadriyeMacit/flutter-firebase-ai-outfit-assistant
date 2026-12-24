import 'package:material_ui/material_ui.dart';
import 'package:outfit_shared/outfit_shared.dart';

import '../genkit/style_service.dart';
import '../wardrobe.dart';

/// Demo 2: Genkit. The server flow uses tools to suggest an outfit.
class OutfitScreen extends StatefulWidget {
  const OutfitScreen({super.key, required this.service, required this.wardrobe});

  final StyleService service;
  final Wardrobe wardrobe;

  @override
  State<OutfitScreen> createState() => _OutfitScreenState();
}

class _OutfitScreenState extends State<OutfitScreen> {
  final _event = TextEditingController(text: 'Wedding tomorrow evening');
  final _city = TextEditingController(text: 'Istanbul');
  Outfit? _outfit;
  String? _error;
  bool _loading = false;
  Duration? _elapsed;

  @override
  void dispose() {
    _event.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _suggest() async {
    setState(() {
      _loading = true;
      _error = null;
      _outfit = null;
    });
    final sw = Stopwatch()..start();
    try {
      final outfit = await widget.service.suggest(
        StyleRequest(
          event: _event.text.trim(),
          city: _city.text.trim(),
          wardrobe: widget.wardrobe.descriptions,
        ),
      );
      if (mounted) {
        setState(() {
          _outfit = outfit;
          _elapsed = sw.elapsed;
        });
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
    final outfit = _outfit;
    return ListenableBuilder(
      listenable: widget.wardrobe,
      builder: (context, _) {
        final items = widget.wardrobe.items;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _event,
              decoration: const InputDecoration(
                labelText: 'Event',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _city,
              decoration: const InputDecoration(
                labelText: 'City',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Wardrobe (${items.length})',
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                TextButton(
                  onPressed: widget.wardrobe.loadSample,
                  child: const Text('Load sample wardrobe'),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in items)
                  Chip(label: Text('${p.color} ${p.description}')),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loading || items.isEmpty ? null : _suggest,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Suggest outfit'),
            ),
            if (_loading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            if (outfit != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Suggested outfit · ${_elapsed?.inMilliseconds ?? 0} ms',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      for (final p in outfit.items)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.check_circle_outline),
                          title: Text(p),
                        ),
                      if (outfit.missingItem != null &&
                          outfit.missingItem!.isNotEmpty)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.shopping_bag_outlined),
                          title: Text(outfit.missingItem!),
                          subtitle: const Text('Suggested from the catalog'),
                        ),
                      const Divider(),
                      Text(outfit.reasoning),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

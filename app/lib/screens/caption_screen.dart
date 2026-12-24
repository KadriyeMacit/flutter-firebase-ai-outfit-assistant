import 'package:material_ui/material_ui.dart';

import '../hybrid/hybrid_router.dart';

/// Demo 3: Hybrid inference. The same request can run on device or in the cloud.
class CaptionScreen extends StatefulWidget {
  const CaptionScreen({super.key, required this.router, this.onModelChanged});

  final HybridRouter router;
  final ValueChanged<String>? onModelChanged;

  @override
  State<CaptionScreen> createState() => _AciklamaScreenState();
}

class _AciklamaScreenState extends State<CaptionScreen> {
  final _note = TextEditingController(
    text: 'Emerald green satin midi dress, beige heels, gold necklace',
  );
  HybridMode _mode = HybridMode.preferOnDevice;
  String _status = '…';
  HybridResult? _result;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String _statusLabel(String status) => switch (status) {
    'AVAILABLE' => 'Available',
    'DOWNLOADABLE' => 'Downloadable',
    'DOWNLOADING' => 'Downloading',
    'UNAVAILABLE' => 'Unavailable',
    _ => status,
  };

  Future<void> _reportModel({HybridResult? lastResult}) async {
    final model = await widget.router.activeModelName(
      mode: _mode,
      lastResult: lastResult,
    );
    widget.onModelChanged?.call(model);
  }

  Future<void> _refreshStatus() async {
    final status = await widget.router.onDevice.status();
    debugPrint('On-device model status: $status');
    if (mounted) setState(() => _status = status);
    await _reportModel(lastResult: _result);
  }

  Future<void> _download() async {
    setState(() => _status = 'DOWNLOADING');
    try {
      await widget.router.onDevice.download();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
    await _refreshStatus();
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await widget.router.run(
        'Write one short, friendly social media caption (max 20 words) for '
        'this outfit: ${_note.text.trim()}',
        mode: _mode,
      );
      if (mounted) setState(() => _result = result);
      await _reportModel(lastResult: result);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    final onDevice = result?.source == InferenceSource.onDevice;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.memory),
            title: Text('On-device model: ${_statusLabel(_status)}'),
            trailing: _status == 'DOWNLOADABLE'
                ? TextButton(onPressed: _download, child: const Text('Download'))
                : IconButton(
                    onPressed: _refreshStatus,
                    icon: const Icon(Icons.refresh),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _note,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Outfit note',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        SegmentedButton<HybridMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: HybridMode.preferOnDevice,
              label: Text('Device first'),
            ),
            ButtonSegment(
              value: HybridMode.onlyOnDevice,
              label: Text('Device only'),
            ),
            ButtonSegment(
              value: HybridMode.preferInCloud,
              label: Text('Cloud first'),
            ),
            ButtonSegment(
              value: HybridMode.onlyInCloud,
              label: Text('Cloud only'),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: (s) {
            setState(() {
              _mode = s.first;
              _result = null;
            });
            _reportModel();
          },
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _loading ? null : _generate,
          icon: const Icon(Icons.bolt),
          label: const Text('Generate caption'),
        ),
        if (_loading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        if (result != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Chip(
                avatar: Icon(
                  onDevice ? Icons.smartphone : Icons.cloud_outlined,
                  size: 18,
                ),
                label: Text(onDevice ? 'Ran on device' : 'Ran in the cloud'),
              ),
              const SizedBox(width: 8),
              Text('${result.elapsed.inMilliseconds} ms'),
            ],
          ),
          const SizedBox(height: 8),
          Text(result.text, style: theme.textTheme.bodyLarge),
        ],
      ],
    );
  }
}

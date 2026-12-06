import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

enum DemoCell { animal, plant }

/// A separate static bundle with no experiment catalogue or account credentials.
Uri cellDemoUri(DemoCell cell, {Uri? origin}) {
  final base =
      origin ??
      (kIsWeb ? Uri.base : Uri.parse('https://arivora.onrender.com/'));
  return base
      .resolve('/simulator-demo/cell-demo/index.html')
      .replace(queryParameters: {'cell': cell.name});
}

class SimulatorDemoSection extends StatefulWidget {
  const SimulatorDemoSection({super.key, this.launcher});
  final Future<bool> Function(Uri)? launcher;

  @override
  State<SimulatorDemoSection> createState() => _SimulatorDemoSectionState();
}

class _SimulatorDemoSectionState extends State<SimulatorDemoSection> {
  String? _error;
  DemoCell? _opening;

  Future<void> _open(DemoCell cell) async {
    setState(() {
      _opening = cell;
      _error = null;
    });
    try {
      final uri = cellDemoUri(cell);
      final opened =
          await (widget.launcher?.call(uri) ??
              launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
                webOnlyWindowName: '_blank',
              ));
      if (!opened) throw StateError('Launch blocked');
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not open the demo. Please allow the new tab and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFFE8F6F0),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Simulator Demo', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Free for everyone · No study credits needed'),
          const SizedBox(height: 8),
          const Text(
            'Explore plant and animal cells in 3D. Rotate, zoom and switch between assembled and exploded views.',
          ),
          const SizedBox(height: 16),
          for (final cell in DemoCell.values) ...[
            OutlinedButton.icon(
              onPressed: _opening == null ? () => _open(cell) : null,
              icon: Icon(
                cell == DemoCell.plant
                    ? Icons.eco_outlined
                    : Icons.bubble_chart_outlined,
              ),
              label: Text(
                _opening == cell
                    ? 'Opening…'
                    : cell == DemoCell.plant
                    ? 'Explore plant cell'
                    : 'Explore animal cell',
              ),
            ),
            const SizedBox(height: 8),
          ],
          const Text('Includes these two cell demos only. Opens in a new tab.'),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, semanticsLabel: _error),
            ),
        ],
      ),
    ),
  );
}

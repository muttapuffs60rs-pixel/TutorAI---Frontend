import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the standalone engine without forwarding Arivora credentials.
class SimulationsScreen extends StatefulWidget {
  const SimulationsScreen({super.key, this.launcher});

  final Future<bool> Function(Uri)? launcher;
  static final engineUri = Uri.parse('https://tutor-gamified.onrender.com/');

  @override
  State<SimulationsScreen> createState() => _SimulationsScreenState();
}

class _SimulationsScreenState extends State<SimulationsScreen> {
  bool _opening = false;
  String? _error;

  Future<void> _open() async {
    setState(() {
      _opening = true;
      _error = null;
    });
    try {
      final opened =
          await (widget.launcher?.call(SimulationsScreen.engineUri) ??
              launchUrl(
                SimulationsScreen.engineUri,
                mode: LaunchMode.externalApplication,
                webOnlyWindowName: '_blank',
              ));
      if (!opened && mounted) {
        setState(
          () => _error =
              'Could not open simulations. Please allow the new tab and try again.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not open simulations. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Simulations')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.science_outlined, size: 64),
              const SizedBox(height: 20),
              Text(
                'Explore through experiments',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              const Text(
                'Currently available: Class 10, Tamil Nadu State Board. Other classes and boards are not available yet.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Choose Class 10 → Science → a unit → an experiment. Make a prediction, change the controls and observe what happens.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Opens the SciTutor simulator in a separate browser tab. Return to this tab to continue in Arivora. Simulator progress and XP are not synced to your Arivora account.',
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _opening ? null : _open,
                icon: const Icon(Icons.open_in_new),
                label: Text(_opening ? 'Opening…' : 'Open simulations'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, semanticsLabel: _error),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../main.dart';
import 'subscription_screen.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the standalone engine without forwarding Arivora credentials.
class SimulationsScreen extends StatefulWidget {
  const SimulationsScreen({super.key, this.launcher, this.accessLoader});

  final Future<bool> Function(Uri)? launcher;
  final Future<Uri> Function()? accessLoader;
  static final engineUri = Uri.parse(
    'https://akka-tutor-backend.onrender.com/simulations/',
  );

  @override
  State<SimulationsScreen> createState() => _SimulationsScreenState();
}

class _SimulationsScreenState extends State<SimulationsScreen> {
  bool _opening = false;
  String? _error;
  Uri? _destination;
  bool _checking = true;
  bool _needsPlan = false;

  @override
  void initState() {
    super.initState();
    _checkAccess();
  }

  Future<void> _checkAccess() async {
    setState(() {
      _checking = true;
      _error = null;
      _destination = null;
      _needsPlan = false;
    });
    try {
      Uri destination;
      if (widget.accessLoader != null) {
        destination = await widget.accessLoader!();
      } else {
        final token = supabase.auth.currentSession?.accessToken;
        if (token == null) throw StateError('Please sign in again.');
        final response = await http
            .post(
              SimulationsScreen.engineUri.resolve('/simulations/access'),
              headers: {'Authorization': 'Bearer $token'},
            )
            .timeout(const Duration(seconds: 30));
        if (response.statusCode == 403) {
          if (mounted) setState(() => _needsPlan = true);
          throw StateError(
            'An active paid subscription is required. You can still explore the two free cell demos on Home.',
          );
        }
        if (response.statusCode != 200) {
          throw StateError(
            'Could not check subscriber access. Please try again.',
          );
        }
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final path = data['path'] as String;
        if (!path.startsWith('/simulations/start#')) {
          throw StateError('Invalid simulator link. Please try again.');
        }
        destination = SimulationsScreen.engineUri.resolve(path);
      }
      if (mounted) setState(() => _destination = destination);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is StateError
              ? e.message.toString()
              : 'Could not check subscriber access. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _open() async {
    setState(() {
      _opening = true;
      _error = null;
    });
    try {
      final opened =
          await (widget.launcher?.call(_destination!) ??
              launchUrl(
                _destination!,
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
                'Choose Class 10 → Science → a concept. Search by topic to find an experiment. Make a prediction, change the controls and observe what happens.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Available with an active paid subscription. Opens the simulator in a separate browser tab. Return to this tab to continue in Arivora. Simulator progress and XP are not synced to your Arivora account.',
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _opening || _checking || _destination == null
                    ? null
                    : _open,
                icon: const Icon(Icons.open_in_new),
                label: Text(
                  _checking
                      ? 'Checking subscriber access…'
                      : _opening
                      ? 'Opening…'
                      : 'Open simulations',
                ),
              ),
              if (_needsPlan)
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SubscriptionScreen(),
                    ),
                  ),
                  child: const Text('View subscription plans'),
                ),
              if (!_checking)
                TextButton(
                  onPressed: _checkAccess,
                  child: const Text('Refresh access'),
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

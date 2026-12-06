import 'dart:math' as math;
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
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF102D3B), Color(0xFF173F4D)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(28),
    ),
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'SIMULATOR DEMO',
              style: TextStyle(
                color: Color(0xFFB5D6DF),
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.8,
              ),
            ),
            _DemoBadge(),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Small cells.\nBig discoveries.',
          style: TextStyle(
            color: Colors.white,
            fontSize: 30,
            height: 1.12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Step inside a cell. Pull it apart.\nSee how life works — in interactive 3D.',
          style: TextStyle(color: Color(0xFFD2E3E9), fontSize: 15, height: 1.5),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 620;
            final cards = [
              for (final cell in DemoCell.values)
                _CellDemoCard(
                  cell: cell,
                  opening: _opening == cell,
                  onTap: _opening == null ? () => _open(cell) : null,
                ),
            ];
            return wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cards[0]),
                      const SizedBox(width: 14),
                      Expanded(child: cards[1]),
                    ],
                  )
                : Column(
                    children: [cards[0], const SizedBox(height: 12), cards[1]],
                  );
          },
        ),
        const SizedBox(height: 16),
        const Wrap(
          spacing: 18,
          runSpacing: 8,
          children: [
            _DemoFeature(Icons.threed_rotation, 'Rotate & zoom'),
            _DemoFeature(Icons.layers_outlined, 'Assemble & explode'),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Two free demos · No credits needed · Opens in a new tab',
          style: TextStyle(color: Color(0xFFB5D6DF), fontSize: 12, height: 1.4),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              style: const TextStyle(color: Color(0xFFFFD2C2)),
              semanticsLabel: _error,
            ),
          ),
      ],
    ),
  );
}

class _DemoBadge extends StatelessWidget {
  const _DemoBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFFCEF4D8),
      borderRadius: BorderRadius.circular(20),
    ),
    child: const Text(
      'FREE TO EXPLORE',
      style: TextStyle(
        color: Color(0xFF175836),
        fontSize: 10,
        fontWeight: FontWeight.w800,
        letterSpacing: .5,
      ),
    ),
  );
}

class _DemoFeature extends StatelessWidget {
  const _DemoFeature(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 18, color: const Color(0xFFBCE6DD)),
      const SizedBox(width: 6),
      Text(
        text,
        style: const TextStyle(color: Color(0xFFD2E3E9), fontSize: 12),
      ),
    ],
  );
}

class _CellDemoCard extends StatelessWidget {
  const _CellDemoCard({
    required this.cell,
    required this.opening,
    required this.onTap,
  });
  final DemoCell cell;
  final bool opening;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final plant = cell == DemoCell.plant;
    final label = 'Explore ${plant ? 'plant' : 'animal'} cell';
    return Semantics(
      button: true,
      label: label,
      enabled: onTap != null,
      child: Material(
        color: plant ? const Color(0xFFE9F6E9) : const Color(0xFFF2EDFF),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          excludeFromSemantics: true,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ExcludeSemantics(
                      child: SizedBox(
                        width: 96,
                        height: 96,
                        child: CustomPaint(painter: _CellPreviewPainter(plant)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plant ? 'PLANT WORLD' : 'ANIMAL WORLD',
                            style: TextStyle(
                              fontSize: 9,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w800,
                              color: plant
                                  ? const Color(0xFF3D7450)
                                  : const Color(0xFF795CA9),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            plant ? 'Plant cell' : 'Animal cell',
                            style: const TextStyle(
                              color: Color(0xFF173542),
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            plant
                                ? 'Discover nature’s tiny building blocks.'
                                : 'Meet the tiny world inside you.',
                            style: const TextStyle(
                              color: Color(0xFF50636E),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC93C10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          opening ? 'Opening…' : label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Lightweight decorative illustrations, not an additional simulation engine.
class _CellPreviewPainter extends CustomPainter {
  _CellPreviewPainter(this.plant);
  final bool plant;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);
    final outline = plant ? const Color(0xFF388D66) : const Color(0xFF9876C9);
    final path = Path();
    if (plant) {
      path.addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(9, 13, 102, 94),
          const Radius.circular(25),
        ),
      );
    } else {
      path.moveTo(108, 53);
      path.cubicTo(120, 90, 83, 114, 48, 106);
      path.cubicTo(8, 104, 0, 78, 15, 40);
      path.cubicTo(29, 3, 93, 5, 108, 53);
      path.close();
    }
    canvas.drawShadow(path, outline.withValues(alpha: .4), 5, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          colors: plant
              ? [const Color(0xFFE1FFC2), const Color(0xFF8AD3AC)]
              : [const Color(0xFFF7DFF9), const Color(0xFFC0A4E8)],
          center: const Alignment(-.4, -.5),
        ).createShader(const Rect.fromLTWH(0, 0, 120, 120)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = plant ? 5 : 3,
    );
    if (plant) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(44, 27, 51, 61),
          const Radius.circular(20),
        ),
        Paint()..color = const Color(0xFFA3E4E8),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(44, 27, 51, 61),
          const Radius.circular(20),
        ),
        Paint()
          ..color = const Color(0xFF62B8C3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    final center = plant ? const Offset(36, 65) : const Offset(58, 57);
    canvas.drawCircle(
      center,
      20,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFB79CEA), Color(0xFF704DA8)],
          center: Alignment(-.4, -.4),
        ).createShader(Rect.fromCircle(center: center, radius: 20)),
    );
    canvas.drawCircle(
      center + const Offset(3, 3),
      7,
      Paint()..color = const Color(0xFF563982),
    );
    for (final p in [
      const Offset(31, 30),
      const Offset(84, 91),
      const Offset(25, 91),
      const Offset(94, 44),
    ]) {
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(-.5);
      canvas.drawOval(
        const Rect.fromLTWH(-10, -5, 20, 10),
        Paint()
          ..color = plant ? const Color(0xFF329971) : const Color(0xFFE49353),
      );
      for (var i = -5; i <= 5; i += 5) {
        canvas.drawLine(
          Offset(i.toDouble(), -3),
          Offset(i.toDouble() + 2, 3),
          Paint()
            ..color = plant ? const Color(0xFFB8ED95) : const Color(0xFFFFD29B)
            ..strokeWidth = 1.2,
        );
      }
      canvas.restore();
    }
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      canvas.drawCircle(
        Offset(60 + 37 * math.cos(angle), 60 + 31 * math.sin(angle)),
        1.3,
        Paint()..color = outline.withValues(alpha: .7),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CellPreviewPainter oldDelegate) =>
      plant != oldDelegate.plant;
}

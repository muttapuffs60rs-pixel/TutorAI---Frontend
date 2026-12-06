import 'package:flutter/material.dart';
import 'simulator_demo_section.dart';

/// Shared presentation for the signed-in home and responsive preview.
class HomeDashboard extends StatelessWidget {
  const HomeDashboard({
    super.key,
    required this.name,
    required this.boardName,
    required this.onChangeBoard,
    required this.onTuition,
    required this.onQuizzes,
    required this.onSimulations,
    required this.onHelp,
  });
  final String name, boardName;
  final VoidCallback onChangeBoard, onTuition, onQuizzes, onSimulations, onHelp;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Hello, $name!',
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: Color(0xFF173542),
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'What would you like to learn today?',
        style: TextStyle(color: Color(0xFF50636E)),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F6F7),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.school_outlined,
              size: 22,
              color: Color(0xFF50636E),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                boardName,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(onPressed: onChangeBoard, child: const Text('Change')),
          ],
        ),
      ),
      const SizedBox(height: 24),
      const Text(
        'Your learning space',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 750;
          final width = wide
              ? (constraints.maxWidth - 24) / 3
              : constraints.maxWidth;
          return Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              _LearningOption(
                width: width,
                title: 'Tuition',
                subtitle: 'Choose your class and subject',
                icon: Icons.auto_stories_outlined,
                onTap: onTuition,
              ),
              _LearningOption(
                width: width,
                title: 'Quizzes',
                subtitle: 'Practise or join a class quiz',
                icon: Icons.quiz_outlined,
                onTap: onQuizzes,
              ),
              _LearningOption(
                width: width,
                title: 'Simulations',
                subtitle: '117 science experiments · Paid plans',
                icon: Icons.science_outlined,
                onTap: onSimulations,
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 24),
      const SimulatorDemoSection(),
      const SizedBox(height: 16),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.help_outline, size: 22),
        title: const Text('How to use Arivora', style: TextStyle(fontSize: 14)),
        trailing: const Icon(Icons.chevron_right, size: 20),
        onTap: onHelp,
      ),
    ],
  );
}

class _LearningOption extends StatelessWidget {
  const _LearningOption({
    required this.width,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
  final double width;
  final String title, subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFDDE5E8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0E9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 24, color: const Color(0xFFC93C10)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF173542),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF50636E),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: Color(0xFF50636E),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

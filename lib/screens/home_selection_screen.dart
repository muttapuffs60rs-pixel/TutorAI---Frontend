import '../widgets/referral_invite_banner.dart';
import '../widgets/referral_promotion_dialog.dart';
import 'referrals_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'board_selection_screen.dart';
import 'student_tutorial.dart';
import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/custom_drawer.dart';
import '../widgets/home_dashboard.dart';
import '../widgets/opening_day_welcome_offer.dart';
import 'subject_selection_screen.dart';
import 'live_quiz/live_quiz_entry_screen.dart';
import 'student_profile_screen.dart';
import 'simulations_screen.dart';

class HomeSelectionScreen extends StatefulWidget {
  const HomeSelectionScreen({super.key});

  @override
  State<HomeSelectionScreen> createState() => _HomeSelectionScreenState();
}

class _HomeSelectionScreenState extends State<HomeSelectionScreen> {
  bool _showIntroduction = false;
  bool _referralChecked = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _introduce());
  }

  Future<void> _introduce() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null ||
        savedBoard(supabase.auth.currentUser?.userMetadata) == null) {
      return;
    }
    try {
      final needed = await StudentTutorial.needsIntroduction(userId);
      if (!mounted || supabase.auth.currentUser?.id != userId) {
        return;
      }
      if (needed) {
        setState(() => _showIntroduction = true);
      } else {
        await _showReferralPromotion();
      }
    } catch (error) {
      debugPrint('Tutorial preference unavailable: $error');
    }
  }

  Future<void> _showReferralPromotion({bool requested = false}) async {
    if ((!requested && _referralChecked) || _showIntroduction || !mounted) {
      return;
    }
    final userId = supabase.auth.currentUser?.id;
    if (userId == null ||
        savedBoard(supabase.auth.currentUser?.userMetadata) == null) {
      return;
    }
    _referralChecked = true;
    try {
      if (!requested && !await ReferralPromotionFrequency.shouldShow(userId)) {
        return;
      }
      if (!mounted ||
          _showIntroduction ||
          supabase.auth.currentUser?.id != userId ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final navigator = Navigator.of(context);
      final result = showDialog<bool>(
        context: context,
        builder: (_) => const ReferralPromotionDialog(),
      );
      // Failure to save a promotional preference must not block learning.
      try {
        await ReferralPromotionFrequency.markShown(userId);
      } catch (error) {
        debugPrint('Referral reminder preference unavailable: $error');
      }
      final invite = await result;
      if (!navigator.mounted ||
          invite != true ||
          supabase.auth.currentUser?.id != userId) {
        return;
      }
      await navigator.push(
        MaterialPageRoute(builder: (_) => const ReferralsScreen()),
      );
    } catch (error) {
      debugPrint('Referral promotion unavailable: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final board = savedBoard(supabase.auth.currentUser?.userMetadata);
    if (board == null) {
      return BoardSelectionScreen(
        onSave: (value) async {
          await supabase.auth.updateUser(
            UserAttributes(data: {'education_board': value}),
          );
          if (!mounted) return;
          setState(() {});
          await _introduce();
        },
      );
    }
    if (_showIntroduction) {
      return Scaffold(
        body: StudentTutorial(
          onClose: () {
            setState(() => _showIntroduction = false);
            final id = supabase.auth.currentUser?.id;
            if (id != null) StudentTutorial.remember(id);
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _showReferralPromotion(),
            );
          },
        ),
      );
    }
    final user = supabase.auth.currentUser;
    final name =
        user?.userMetadata?['full_name'] ??
        user?.userMetadata?['username'] ??
        'Student';
    void open(Widget screen) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Arivora'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Refer a friend',
            icon: const Icon(Icons.card_giftcard_outlined),
            onPressed: () => _showReferralPromotion(requested: true),
          ),
          IconButton(
            tooltip: 'My profile',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StudentProfileScreen()),
              );
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
      drawer: const CustomDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HomeDashboard(
                    name: name.toString(),
                    boardName: boardNames[board] ?? board,
                    onChangeBoard: () => open(
                      BoardSelectionScreen(
                        changing: true,
                        initialBoard: board,
                        onSave: (selected) async {
                          await supabase.auth.updateUser(
                            UserAttributes(data: {'education_board': selected}),
                          );
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                          setState(() {});
                        },
                      ),
                    ),
                    onTuition: () => open(SubjectSelectionScreen(board: board)),
                    onQuizzes: () => open(const LiveQuizEntryScreen()),
                    onSimulations: () => open(const SimulationsScreen()),
                    onHelp: () => StudentTutorial.show(context),
                  ),
                  const SizedBox(height: 16),
                  const ReferralInviteBanner(),
                  OpeningDayWelcomeOffer(
                    accountCreatedAt: DateTime.tryParse(user?.createdAt ?? ''),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

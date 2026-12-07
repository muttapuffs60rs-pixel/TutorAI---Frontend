import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReferralPromotionDialog extends StatelessWidget {
  const ReferralPromotionDialog({super.key});

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    clipBehavior: Clip.antiAlias,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFF4E8), Color(0xFFFFE5D5)],
                ),
              ),
              child: Stack(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24, 28, 24, 20),
                    child: Center(child: _GiftArtwork()),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: IconButton(
                      tooltip: 'Close referral popup',
                      onPressed: () => Navigator.pop(context, false),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 22,
                        color: Color(0xFF5F534D),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'A LITTLE INVITE. A BIG REWARD.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF96604A),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Earn up to',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF173542),
                    ),
                  ),
                  const Text(
                    '500,000',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 48,
                      height: 1.15,
                      letterSpacing: -1.5,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFC93C10),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'free study credits',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF173542),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Invite a friend to Arivora. Earn credits when they make their first paid purchase using your referral code.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Color(0xFF50636E),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Reward varies by plan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Color(0xFF667780)),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFC93C10),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text(
                      'Invite a friend',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF667780),
                    ),
                    child: const Text('Maybe later'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Lightweight vector artwork; no remote image or animation required.
class _GiftArtwork extends StatelessWidget {
  const _GiftArtwork();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 180,
      height: 108,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 108,
            height: 108,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .65),
              shape: BoxShape.circle,
            ),
          ),
          Positioned(
            left: 12,
            top: 16,
            child: Transform.rotate(
              angle: .3,
              child: const Icon(
                Icons.star_rounded,
                size: 23,
                color: Color(0xFFE6A83C),
              ),
            ),
          ),
          const Positioned(
            right: 15,
            bottom: 18,
            child: Icon(Icons.auto_awesome, size: 24, color: Color(0xFFE6A83C)),
          ),
          Transform.rotate(
            angle: -.10,
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFEA7245), Color(0xFFC93C10)],
                ),
                borderRadius: BorderRadius.circular(19),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33B9461F),
                    blurRadius: 14,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.card_giftcard_rounded,
                size: 50,
                color: Color(0xFFFFF4DA),
              ),
            ),
          ),
          const Positioned(
            right: 25,
            top: 8,
            child: Icon(Icons.circle, size: 7, color: Color(0xFFC78569)),
          ),
          const Positioned(
            left: 26,
            bottom: 12,
            child: Icon(Icons.circle, size: 6, color: Color(0xFFC78569)),
          ),
        ],
      ),
    ),
  );
}

class ReferralPromotionFrequency {
  static const interval = Duration(days: 7);
  static String _key(String userId) => 'referral_promotion_seen_v1_$userId';

  static Future<bool> shouldShow(String userId, {DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt(_key(userId));
    if (last == null) return true;
    return (now ?? DateTime.now()).millisecondsSinceEpoch - last >=
        interval.inMilliseconds;
  }

  static Future<void> markShown(String userId, {DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _key(userId),
      (now ?? DateTime.now()).millisecondsSinceEpoch,
    );
  }
}

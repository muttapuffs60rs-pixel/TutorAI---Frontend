import 'package:flutter/material.dart';

typedef SaveFeedback = Future<void> Function(int? rating, String? comment);

Future<void> offerTuitionFeedback(
  BuildContext context, {
  required Future<bool> Function() eligible,
  required SaveFeedback save,
}) async {
  bool ready;
  try {
    ready = await eligible();
  } catch (_) {
    return;
  }
  if (!ready || !context.mounted || ModalRoute.of(context)?.isCurrent != true)
    return;
  FocusScope.of(context).unfocus();
  final sent = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => TuitionFeedbackDialog(save: save),
  );
  if (sent != true) {
    try {
      await save(null, null);
    } catch (_) {
      /* Retry on a later answer. */
    }
  } else if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Thank you for helping improve Tuition!')),
    );
  }
}

class TuitionFeedbackDialog extends StatefulWidget {
  const TuitionFeedbackDialog({super.key, required this.save});
  final SaveFeedback save;
  @override
  State<TuitionFeedbackDialog> createState() => _TuitionFeedbackDialogState();
}

class _TuitionFeedbackDialogState extends State<TuitionFeedbackDialog> {
  static const ink = Color(0xff10333f), orange = Color(0xffc63d13);
  static const labels = [
    'Tap a star to rate',
    'Not helpful',
    'A little helpful',
    'Somewhat helpful',
    'Very helpful',
    'Extremely helpful',
  ];
  int stars = 0;
  bool busy = false, failed = false;
  final comment = TextEditingController();
  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || stars == 0) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final value = comment.text.trim();
      await widget.save(stars, value.isEmpty ? null : value);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted)
        setState(() {
          failed = true;
          busy = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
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
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xffffefdc), Colors.white],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(18, 24, 18, 0),
                child: Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          color: Color(0xffeea022),
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.rate_review_rounded,
                            color: orange,
                            size: 32,
                          ),
                        ),
                        SizedBox(width: 10),
                        Icon(
                          Icons.auto_awesome,
                          color: Color(0xffeea022),
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'How helpful was Tuition?',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: ink,
                            letterSpacing: -.6,
                          ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Your feedback helps us improve the answers.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xff516570), height: 1.4),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        for (int i = 1; i <= 5; i++)
                          Semantics(
                            selected: stars == i,
                            child: IconButton(
                              tooltip: '$i out of 5 stars',
                              onPressed: busy
                                  ? null
                                  : () => setState(() => stars = i),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints.tightFor(
                                width: 48,
                                height: 48,
                              ),
                              iconSize: 40,
                              icon: Icon(
                                i <= stars
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                color: i <= stars
                                    ? const Color(0xffef9c07)
                                    : const Color(0xff997543),
                              ),
                            ),
                          ),
                      ],
                    ),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        labels[stars],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    TextField(
                      controller: comment,
                      enabled: !busy,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 500,
                      decoration: InputDecoration(
                        labelText: 'Comments (optional)',
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        hintText: 'What worked well or could be better?',
                        helperText: 'Please leave out personal details.',
                        helperMaxLines: 3,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    if (failed)
                      const Text(
                        'Couldn’t send feedback. Please try again.',
                        style: TextStyle(color: orange),
                      ),
                    const SizedBox(height: 12),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: orange,
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: busy || stars == 0 ? null : submit,
                      child: Text(busy ? 'Sending…' : 'Send feedback'),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => Navigator.pop(context, false),
                      child: const Text('Skip', style: TextStyle(color: ink)),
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

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../../app/theme/app_colors.dart';
import 'yatra_wellness_card.dart';
import '../../../auth/domain/models/user_profile.dart';

/// Modern V2 Home tab inspired by Airbnb x Perplexity Travel:
/// - AI Trip Search Pill
/// - Story-style Destination Bubbles
/// - Featured AI Pick Card
/// - Live Aarti & Crowd Pulse Strip
/// - Responsive 2x2 / 4-column Bento Grid (Services, Bookings, Yatra Mitra, Join Network)
class HomeV2Tab extends StatefulWidget {
  final String displayName;
  final UserProfile? user;

  const HomeV2Tab({
    super.key,
    required this.displayName,
    this.user,
  });

  @override
  State<HomeV2Tab> createState() => _HomeV2TabState();
}

class _HomeV2TabState extends State<HomeV2Tab> {
  final _queryCtrl = TextEditingController();
  Timer? _aiPickTimer;
  int _aiPickIndex = 0;

  static const _aiPicks = [
    (
      title: 'Ambaji & Mount Abu',
      highlights: 'Gabbar Ropeway • Dilwara • Nakki Lake',
      chips: ['Senior-Friendly', 'Satvik Food', '3 Days'],
      prompt: '3-day Ambaji & Mount Abu senior-friendly satvik trip',
      colors: [Color(0xFF7C2D12), Color(0xFFEA580C), Color(0xFFF59E0B)],
    ),
    (
      title: 'Kashi & Ayodhya',
      highlights: 'Kashi Vishwanath • Ganga Aarti • Ram Mandir',
      chips: ['Spiritual', 'Senior-Friendly', '3 Days'],
      prompt: '3-day Kashi Vishwanath and Ayodhya Ram Mandir itinerary',
      colors: [Color(0xFF115E59), Color(0xFF0D9488), Color(0xFF06B6D4)],
    ),
    (
      title: 'Somnath & Dwarka',
      highlights: 'Jyotirlinga Darshan • Dwarkadhish • Bet Dwarka',
      chips: ['Coastal Yatra', 'Family', '3 Days'],
      prompt: '3-day Somnath and Dwarka family pilgrimage plan',
      colors: [Color(0xFF1E3A8A), Color(0xFF1D4ED8), Color(0xFF3B82F6)],
    ),
    (
      title: 'Rishikesh & Haridwar',
      highlights: 'Har Ki Pauri • Triveni Ghat • Ram Jhula',
      chips: ['Yoga & Peace', 'Budget', '2 Days'],
      prompt: '2-day Haridwar and Rishikesh spiritual retreat',
      colors: [Color(0xFF881337), Color(0xFFBE123C), Color(0xFFF43F5E)],
    ),
    (
      title: 'Ujjain & Omkareshwar',
      highlights: 'Mahakaleshwar • Mahakal Lok • Narmada Ghat',
      chips: ['Jyotirlinga', '2 Days', 'Satvik Food'],
      prompt: '2-day Ujjain Mahakaleshwar and Omkareshwar yatra',
      colors: [Color(0xFF581C87), Color(0xFF7C3AED), Color(0xFFA855F7)],
    ),
    (
      title: 'Tirupati & Kalahasti',
      highlights: 'Tirumala Darshan • Padmavathi • Kalahasti',
      chips: ['South India', 'Family', '2 Days'],
      prompt: '2-day Tirupati Balaji and Srikalahasti trip plan',
      colors: [Color(0xFF064E3B), Color(0xFF059669), Color(0xFF10B981)],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _aiPickTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted) return;
      setState(() {
        _aiPickIndex = (_aiPickIndex + 1) % _aiPicks.length;
      });
    });
  }

  static const _destinations = [
    ('Ambaji', 'A', 'Ambaji & Mount Abu 3 days', [Color(0xFFEA580C), Color(0xFFF59E0B)]),
    ('Kashi', 'K', 'Varanasi 2 days senior friendly', [Color(0xFF0D9488), Color(0xFF06B6D4)]),
    ('Somnath', 'S', 'Somnath Jyotirlinga weekend', [Color(0xFF1D4ED8), Color(0xFF3B82F6)]),
    ('Dwarka', 'D', 'Dwarka & Bet Dwarka 2 days', [Color(0xFF7C3AED), Color(0xFFA855F7)]),
    ('Mt. Abu', 'M', 'Mount Abu family trip', [Color(0xFF059669), Color(0xFF10B981)]),
    ('Rishikesh', 'R', 'Rishikesh spiritual retreat', [Color(0xFFBE123C), Color(0xFFF43F5E)]),
  ];

  @override
  void dispose() {
    _aiPickTimer?.cancel();
    _queryCtrl.dispose();
    super.dispose();
  }

  void _sendToYatraMitra([String? promptOverride]) {
    final text = (promptOverride ?? _queryCtrl.text).trim();
    if (text.isEmpty) {
      context.push('/yatra-mitra');
      return;
    }
    _queryCtrl.clear();
    context.push('/yatra-mitra?prompt=${Uri.encodeComponent(text)}');
  }

  void _openPlanner() => _sendToYatraMitra();

  Future<void> _showCustomizePromptSheet(String basePrompt) async {
    final ctrl = TextEditingController(text: basePrompt);
    final speech = stt.SpeechToText();
    var isListening = false;
    final selectedTags = <String>{};
    const quickTags = [
      'Senior-friendly',
      'Satvik food',
      'Budget',
      'With family',
      'Solo trip',
    ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> toggleDictate() async {
            if (isListening) {
              await speech.stop();
              setSheetState(() => isListening = false);
              return;
            }
            final ok = await speech.initialize(
              onStatus: (s) {
                if ((s == 'done' || s == 'notListening') && ctx.mounted) {
                  setSheetState(() => isListening = false);
                }
              },
            );
            if (!ok) {
              if (ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('Microphone / speech recognition unavailable.'),
                  ),
                );
              }
              return;
            }
            setSheetState(() => isListening = true);
            await speech.listen(
              onResult: (res) {
                if (ctx.mounted && res.recognizedWords.isNotEmpty) {
                  setSheetState(() {
                    ctrl.text = '$basePrompt. ${res.recognizedWords}';
                    ctrl.selection = TextSelection.fromPosition(
                      TextPosition(offset: ctrl.text.length),
                    );
                  });
                }
              },
            );
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Customize Your Trip Prompt',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: isListening ? 'Stop dictation' : 'Dictate',
                      onPressed: toggleDictate,
                      icon: Icon(
                        isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                        color: isListening
                            ? Colors.redAccent
                            : const Color(0xFFEA580C),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ctrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Type or dictate extra details (days, budget, pace)...',
                    filled: true,
                    fillColor: AppColors.templeStoneSurface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFECE7DF)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: quickTags.map((tag) {
                    final active = selectedTags.contains(tag);
                    return FilterChip(
                      label: Text(tag, style: const TextStyle(fontSize: 12)),
                      selected: active,
                      selectedColor: const Color(0xFFFFF3E8),
                      checkmarkColor: const Color(0xFFEA580C),
                      onSelected: (v) {
                        setSheetState(() {
                          if (v) {
                            selectedTags.add(tag);
                          } else {
                            selectedTags.remove(tag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () {
                    speech.stop();
                    final base = ctrl.text.trim();
                    final extra = selectedTags.isEmpty
                        ? ''
                        : ' (Preferences: ${selectedTags.join(', ')})';
                    final finalPrompt = '$base$extra'.trim();
                    Navigator.pop(ctx);
                    _sendToYatraMitra(finalPrompt);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF97316),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text(
                    'Send to Yatra Mitra AI',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    await speech.stop();
    Future.delayed(const Duration(milliseconds: 500), ctrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 720;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 112),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Greeting Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Namaste, ${widget.displayName}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFEA580C),
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Plan your next Yatra',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.saffronPrimary.withAlpha(28),
                    child: Text(
                      widget.displayName.isNotEmpty
                          ? widget.displayName[0].toUpperCase()
                          : 'Y',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.saffronPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // AI Trip Search Pill
              Container(
                padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
                decoration: BoxDecoration(
                  color: AppColors.pureWhite,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFECE7DF), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withAlpha(14),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: Color(0xFFEA580C),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _queryCtrl,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _openPlanner(),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: 'Ask AI: 3-day Ambaji trip under ₹10k...',
                          hintStyle: TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton(
                      onPressed: _openPlanner,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF97316),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Plan',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Story-style Destination Bubbles
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  itemCount: _destinations.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final d = _destinations[i];
                    return SizedBox(
                      width: 68,
                      child: GestureDetector(
                        onTap: () => _showCustomizePromptSheet(d.$3),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              padding: const EdgeInsets.all(2.5),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [Color(0xFFF97316), Color(0xFFFBBF24)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.templeStoneSurface,
                                    width: 2.5,
                                  ),
                                  gradient: LinearGradient(
                                    colors: d.$4,
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  d.$2,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              d.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              // AI Pick for You Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'AI Pick for You',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Next suggestion',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          setState(() {
                            _aiPickIndex = (_aiPickIndex + 1) % _aiPicks.length;
                          });
                        },
                        icon: const Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: Color(0xFFEA580C),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _sendToYatraMitra(
                          _aiPicks[_aiPickIndex].prompt,
                        ),
                        child: const Text(
                          'Customize',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFEA580C),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 4),

              // Featured AI Itinerary Card (auto-rotating pan-India picks)
              Builder(
                builder: (context) {
                  final pick = _aiPicks[_aiPickIndex];
                  return GestureDetector(
                    onTap: () => _sendToYatraMitra(pick.prompt),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 420),
                      child: Container(
                        key: ValueKey(pick.title),
                        decoration: BoxDecoration(
                          color: AppColors.pureWhite,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFECE7DF)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withAlpha(12),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Container(
                              height: 146,
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: pick.colors,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: pick.chips
                                        .map((c) => _GlassChip(c))
                                        .toList(),
                                  ),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          pick.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 21,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: List.generate(
                                          _aiPicks.length,
                                          (i) => Container(
                                            width: i == _aiPickIndex ? 14 : 6,
                                            height: 6,
                                            margin: const EdgeInsets.only(left: 4),
                                            decoration: BoxDecoration(
                                              color: i == _aiPickIndex
                                                  ? Colors.white
                                                  : Colors.white54,
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(15),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          pick.highlights,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: Color(0xFF475569),
                                          ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Est. ₹8,900 / family',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF059669),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () =>
                                _showCustomizePromptSheet(pick.prompt),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0F172A),
                              side: const BorderSide(
                                color: Color(0xFF0F172A),
                                width: 1.4,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Open Plan',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              const YatraWellnessCard(),
              const SizedBox(height: 20),

              // Bento Grid
              const Text(
                'Everything You Need',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),
              // Bento Grid (using Rows/Columns for zero overflow across Web & Mobile)
              if (isWide)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 120,
                        child: _BentoTile(
                          icon: Icons.storefront_rounded,
                          iconColor: const Color(0xFF0D9488),
                          iconBg: const Color(0xFFF0FDFA),
                          title: 'Services',
                          subtitle: 'Verified stays & taxis',
                          onTap: () => context.push('/services'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 120,
                        child: _BentoTile(
                          icon: Icons.calendar_month_rounded,
                          iconColor: const Color(0xFF059669),
                          iconBg: const Color(0xFFECFDF5),
                          title: 'My Bookings',
                          subtitle: 'Active trips & passes',
                          onTap: () => context.push('/bookings'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 120,
                        child: _BentoTile(
                          icon: Icons.support_agent_rounded,
                          iconColor: const Color(0xFFEA580C),
                          iconBg: const Color(0xFFFFF3E8),
                          title: 'Yatra Mitra',
                          subtitle: '24×7 AI companion',
                          onTap: () => context.push('/yatra-mitra'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 120,
                        child: _BentoTile(
                          icon: Icons.groups_rounded,
                          iconColor: const Color(0xFF2563EB),
                          iconBg: const Color(0xFFEFF6FF),
                          title: 'Join Network',
                          subtitle: 'List your local service',
                          onTap: () => context.push('/merchant/onboard'),
                        ),
                      ),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 120,
                            child: _BentoTile(
                              icon: Icons.storefront_rounded,
                              iconColor: const Color(0xFF0D9488),
                              iconBg: const Color(0xFFF0FDFA),
                              title: 'Services',
                              subtitle: 'Verified stays & taxis',
                              onTap: () => context.push('/services'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 120,
                            child: _BentoTile(
                              icon: Icons.calendar_month_rounded,
                              iconColor: const Color(0xFF059669),
                              iconBg: const Color(0xFFECFDF5),
                              title: 'My Bookings',
                              subtitle: 'Active trips & passes',
                              onTap: () => context.push('/bookings'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 120,
                            child: _BentoTile(
                              icon: Icons.support_agent_rounded,
                              iconColor: const Color(0xFFEA580C),
                              iconBg: const Color(0xFFFFF3E8),
                              title: 'Yatra Mitra',
                              subtitle: '24×7 AI companion',
                              onTap: () => context.push('/yatra-mitra'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 120,
                            child: _BentoTile(
                              icon: Icons.groups_rounded,
                              iconColor: const Color(0xFF2563EB),
                              iconBg: const Color(0xFFEFF6FF),
                              title: 'Join Network',
                              subtitle: 'List your local service',
                              onTap: () => context.push('/merchant/onboard'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  final String label;
  const _GlassChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(56),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _BentoTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _BentoTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.pureWhite,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFECE7DF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

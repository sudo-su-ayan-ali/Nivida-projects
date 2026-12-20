import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../domain/models/chat_message.dart';
import '../../domain/models/recommended_place.dart';
import '../controllers/innovations_controller.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/map_navigation_helper.dart';

class YatraMitraChatScreen extends ConsumerStatefulWidget {
  final String? initialPrompt;

  const YatraMitraChatScreen({super.key, this.initialPrompt});

  @override
  ConsumerState<YatraMitraChatScreen> createState() => _YatraMitraChatScreenState();
}

class _YatraMitraChatScreenState extends ConsumerState<YatraMitraChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();

  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _speechAvailable = false;

  String? _speechErrorMsg;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initSpeech();
    final prompt = widget.initialPrompt?.trim();
    if (prompt != null && prompt.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sendMessage(prompt);
      });
    }
  }

  Future<void> _initSpeech() async {
    try {
      final available = await _speech.initialize(
        onError: (val) {
          debugPrint('SpeechToText onError: ${val.errorMsg} - permanent: ${val.permanent}');
          if (mounted) {
            setState(() {
              _isListening = false;
              _speechErrorMsg = val.errorMsg;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Voice error: ${val.errorMsg}'),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        },
        onStatus: (status) {
          debugPrint('SpeechToText onStatus: $status');
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
      );
      if (mounted) {
        setState(() {
          _speechAvailable = available;
          if (!available) {
            _speechErrorMsg = 'Speech recognition service unavailable on this device.';
          }
        });
      }
    } catch (e) {
      debugPrint('SpeechToText exception: $e');
      if (mounted) {
        setState(() {
          _speechAvailable = false;
          _speechErrorMsg = e.toString();
        });
      }
    }
  }

  Future<void> _toggleVoiceInput() async {
    if (!_speechAvailable) {
      // Re-attempt initialization in case user just granted permission
      await _initSpeech();
      if (!_speechAvailable) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _speechErrorMsg ??
                  'Microphone/Speech permission not enabled or not supported in this environment.',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
        return;
      }
    }

    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
    } else {
      if (mounted) setState(() => _isListening = true);
      try {
        await _speech.listen(
          listenOptions: stt.SpeechListenOptions(
            listenMode: stt.ListenMode.dictation,
            partialResults: true,
            cancelOnError: false,
            // Keep listening for up to 60 seconds of user speech
            listenFor: const Duration(seconds: 60),
            // Wait 12 seconds of complete silence after speaking before auto-stopping
            pauseFor: const Duration(seconds: 12),
          ),
          onResult: (result) {
            if (mounted) {
              setState(() {
                _textController.text = result.recognizedWords;
                _textController.selection = TextSelection.fromPosition(
                  TextPosition(offset: _textController.text.length),
                );
              });
              if (result.finalResult) {
                setState(() => _isListening = false);
              }
            }
          },
        );
      } catch (e) {
        if (mounted) {
          setState(() => _isListening = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to start listening: $e'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage(String text) {
    if (text.trim().isEmpty) return;
    _textController.clear();
    ref.read(innovationsControllerProvider.notifier).sendUserMessage(text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(innovationsControllerProvider);
    final theme = Theme.of(context);

    ref.listen(innovationsControllerProvider, (_, _) => _scrollToBottom());

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.saffronPrimary.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome, color: AppColors.saffronPrimary, size: 20),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Yatra Mitra', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Sacred Pilgrimage AI Companion', style: TextStyle(fontSize: 11, color: AppColors.subtleGrey)),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.schedule_outlined),
            tooltip: 'Live Aarti Schedules',
            onPressed: () => context.push('/aarti-live'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Trust Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppColors.saffronPrimary.withValues(alpha: 0.08),
            child: const Row(
              children: [
                Icon(Icons.shield_outlined, size: 16, color: AppColors.saffronPrimary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sacred Rule Engine Active: Verified Aarti timings, elderly accessibility & Chauvihar guidance.',
                    style: TextStyle(fontSize: 11, color: AppColors.saffronPrimary, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          // Chat messages list
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: state.chatMessages.length,
              itemBuilder: (context, index) {
                final msg = state.chatMessages[index];
                return _buildMessageBubble(msg, theme);
              },
            ),
          ),

          // Suggested quick-prompt chips (from latest AI message)
          if (state.chatMessages.isNotEmpty &&
              state.chatMessages.last.suggestedReplies != null &&
              state.chatMessages.last.suggestedReplies!.isNotEmpty &&
              !state.isChatLoading)
            Container(
              height: 44,
              margin: const EdgeInsets.only(bottom: 6),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: state.chatMessages.last.suggestedReplies!.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final chipText = state.chatMessages.last.suggestedReplies![idx];
                  return ActionChip(
                    label: Text(chipText, style: const TextStyle(fontSize: 12)),
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    side: BorderSide(color: AppColors.saffronPrimary.withValues(alpha: 0.3)),
                    onPressed: () => _sendMessage(chipText),
                  );
                },
              ),
            ),

          if (state.isChatLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  SizedBox(width: 10),
                  Text('Yatra Mitra is consulting sacred timings...', style: TextStyle(fontSize: 12, color: AppColors.subtleGrey)),
                ],
              ),
            ),

          // Text input field
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                border: const Border(top: BorderSide(color: AppColors.stoneBorder)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      minLines: 1,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        hintText: 'Ask about elders, food, or aarti timings...',
                        hintStyle: const TextStyle(fontSize: 13, color: AppColors.subtleGrey),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: const BorderSide(color: AppColors.stoneBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: const BorderSide(color: AppColors.stoneBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: const BorderSide(color: AppColors.saffronPrimary, width: 1.5),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Microphone / Voice Typing button
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: IconButton(
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: _isListening
                            ? const Icon(Icons.mic, color: Colors.red, key: ValueKey('mic_on'))
                            : const Icon(Icons.mic_none_rounded, color: AppColors.saffronPrimary, key: ValueKey('mic_off')),
                      ),
                      tooltip: _isListening ? 'Listening... Tap to stop' : 'Tap to speak',
                      onPressed: _toggleVoiceInput,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: AppColors.saffronPrimary),
                      icon: const Icon(Icons.arrow_upward, color: Colors.white, size: 20),
                      onPressed: () => _sendMessage(_textController.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg, ThemeData theme) {
    final isUser = msg.sender == MessageSender.user;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: AppColors.saffronPrimary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 14),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser ? AppColors.saffronPrimary : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: isUser ? const Radius.circular(16) : Radius.zero,
                  bottomRight: isUser ? Radius.zero : const Radius.circular(16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isUser)
                    Text(
                      msg.text,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: Colors.white,
                      ),
                    )
                  else
                    MarkdownBody(
                      data: msg.text,
                      selectable: true,
                      styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
                        p: TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: theme.colorScheme.onSurface,
                        ),
                        h1: TextStyle(
                          fontSize: 16.0,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                        h2: TextStyle(
                          fontSize: 15.0,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                        h3: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                        strong: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                        listBullet: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.saffronPrimary,
                        ),
                        code: TextStyle(
                          fontSize: 12.0,
                          backgroundColor: theme.colorScheme.surface,
                          fontFamily: 'monospace',
                        ),
                        codeblockDecoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.stoneBorder),
                        ),
                        blockquoteDecoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(4),
                          border: const Border(
                            left: BorderSide(color: AppColors.saffronPrimary, width: 3),
                          ),
                        ),
                      ),
                    ),
                  if (msg.recommendedPlaces != null && msg.recommendedPlaces!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ...msg.recommendedPlaces!.map((place) => _buildPlaceCard(place, theme)),
                  ],
                  if (msg.generatedItinerary != null) ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.marigoldSecondary,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => context.push('/planner/itinerary'),
                      icon: const Icon(Icons.map, size: 16),
                      label: const Text('Open Sacred Itinerary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceCard(RecommendedPlace place, ThemeData theme) {
    final isHotel = place.category == PlaceCategory.hotel;
    final isImpaneled = place.partnerStatus == PartnerStatus.impaneledVerified;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isImpaneled ? AppColors.satvikGreen.withValues(alpha: 0.6) : AppColors.stoneBorder,
          width: isImpaneled ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Partner Status Badge Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: isImpaneled
                      ? AppColors.satvikGreen.withValues(alpha: 0.12)
                      : Colors.grey.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isImpaneled
                        ? AppColors.satvikGreen.withValues(alpha: 0.4)
                        : Colors.grey.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isImpaneled ? Icons.verified_rounded : Icons.public_rounded,
                      size: 12,
                      color: isImpaneled ? AppColors.satvikGreen : Colors.blueGrey,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isImpaneled ? 'Verified Yatra Partner' : 'Non-Impaneled • Public Listing',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isImpaneled ? AppColors.satvikGreen : Colors.blueGrey.shade800,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (place.rating != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        place.rating!,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade800,
                        ),
                      ),
                      if (place.reviewSource != null) ...[
                        const SizedBox(width: 3),
                        Text(
                          '(${place.reviewSource})',
                          style: TextStyle(fontSize: 8.5, color: Colors.green.shade700),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Place Title Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: (isHotel ? AppColors.peacockTeal : AppColors.marigoldSecondary).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isHotel ? Icons.hotel_rounded : Icons.restaurant_rounded,
                  color: isHotel ? AppColors.peacockTeal : AppColors.saffronPrimary,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  place.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          if (place.description != null) ...[
            const SizedBox(height: 6),
            Text(
              place.description!,
              style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 8),

          // Badges: Price & Dietary
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (place.isSatvikOrPureVeg)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: const Text('🌿 Pure Veg / Satvik', style: TextStyle(fontSize: 10, color: Colors.deepOrange)),
                ),
              if (place.priceTier != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isImpaneled
                        ? AppColors.satvikGreen.withValues(alpha: 0.1)
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: isImpaneled
                          ? AppColors.satvikGreen.withValues(alpha: 0.3)
                          : AppColors.stoneBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        place.priceTier!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: isImpaneled ? AppColors.satvikGreen : theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        place.isPriceConfirmed ? '(Confirmed)' : '(Est. Web Rate*)',
                        style: TextStyle(
                          fontSize: 9,
                          fontStyle: FontStyle.italic,
                          color: isImpaneled ? AppColors.satvikGreen : AppColors.subtleGrey,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          // Disclaimer for non-impaneled public listings
          if (!isImpaneled) ...[
            const SizedBox(height: 6),
            const Text(
              '*Price & ratings sourced from public web data. Actual counter rates may vary by season. Bharat Yatra does not guarantee non-partner pricing.',
              style: TextStyle(fontSize: 9.5, color: AppColors.subtleGrey, fontStyle: FontStyle.italic),
            ),
          ],

          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppColors.saffronPrimary,
                    side: const BorderSide(color: AppColors.saffronPrimary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                  ),
                  onPressed: () {
                    MapNavigationHelper.launchGoogleMaps(
                      context,
                      latitude: place.latitude,
                      longitude: place.longitude,
                      destinationLabel: place.name,
                    );
                  },
                  icon: const Icon(Icons.navigation_rounded, size: 14),
                  label: const Text('Google Maps', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ),
              if (isImpaneled && place.inAppBusinessId != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                    onPressed: () {
                      context.push('/services');
                    },
                    child: const Text('In-App Enquiry', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

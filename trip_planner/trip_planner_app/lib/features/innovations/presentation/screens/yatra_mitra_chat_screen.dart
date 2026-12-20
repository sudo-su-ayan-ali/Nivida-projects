import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  static const _sessionsKey = 'yatra_mitra_sessions_v1';
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  List<Map<String, dynamic>> _sessions = [];
  String? _activeSessionId;
  List<ChatMessage>? _viewedHistoryMessages;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initSpeech();
    _loadSessions();
    final prompt = widget.initialPrompt?.trim();
    if (prompt != null && prompt.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sendMessage(prompt);
      });
    }
  }

  Future<void> _loadSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      if (!mounted) return;
      setState(() {
        _sessions = list
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } catch (_) {}
  }

  Future<void> _persistSessions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionsKey, jsonEncode(_sessions));
  }

  void _recordUserPromptToSession(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (_activeSessionId == null) {
      final id = 'chat-${DateTime.now().millisecondsSinceEpoch}';
      _activeSessionId = id;
      _sessions.insert(0, {
        'id': id,
        'title': trimmed.length > 34 ? '${trimmed.substring(0, 34)}…' : trimmed,
        'updatedAt': DateTime.now().toIso8601String(),
        'messages': [
          {'sender': 'user', 'text': trimmed},
        ],
      });
    } else {
      final idx = _sessions.indexWhere((s) => s['id'] == _activeSessionId);
      if (idx != -1) {
        final msgs = List<Map<String, dynamic>>.from(
          (_sessions[idx]['messages'] as List<dynamic>? ?? [])
              .map((e) => Map<String, dynamic>.from(e as Map)),
        );
        msgs.add({'sender': 'user', 'text': trimmed});
        _sessions[idx]['messages'] = msgs;
        _sessions[idx]['updatedAt'] = DateTime.now().toIso8601String();
      }
    }
    _persistSessions();
  }

  void _startNewChat() {
    setState(() {
      _activeSessionId = null;
      _viewedHistoryMessages = null;
    });
    _scaffoldKey.currentState?.closeDrawer();
  }

  void _openSession(Map<String, dynamic> session) {
    final rawMsgs = session['messages'] as List<dynamic>? ?? [];
    final parsed = rawMsgs.asMap().entries.map((entry) {
      final m = Map<String, dynamic>.from(entry.value as Map);
      return ChatMessage(
        id: 'hist-${session['id']}-${entry.key}',
        text: m['text'] as String? ?? '',
        sender: (m['sender'] as String?) == 'user'
            ? MessageSender.user
            : MessageSender.ai,
        timestamp: DateTime.now(),
      );
    }).toList();
    setState(() {
      _activeSessionId = session['id'] as String?;
      _viewedHistoryMessages = parsed;
    });
    _scaffoldKey.currentState?.closeDrawer();
  }

  void _deleteSession(String id) {
    setState(() {
      _sessions.removeWhere((s) => s['id'] == id);
      if (_activeSessionId == id) {
        _activeSessionId = null;
        _viewedHistoryMessages = null;
      }
    });
    _persistSessions();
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
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _textController.clear();
    setState(() => _viewedHistoryMessages = null);
    _recordUserPromptToSession(trimmed);
    ref.read(innovationsControllerProvider.notifier).sendUserMessage(trimmed);
    _scrollToBottom();
  }

  Widget _buildSidePanel(bool isWide) {
    return Material(
      color: const Color(0xFFF7F5F0),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: OutlinedButton.icon(
                onPressed: _startNewChat,
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.pureWhite,
                  foregroundColor: AppColors.darkSlate,
                  side: const BorderSide(color: AppColors.stoneBorder),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'New trip chat',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Text(
                'CONVERSATIONS & PLANS',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.subtleGrey,
                ),
              ),
            ),
            Expanded(
              child: _sessions.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Text(
                        'Your saved conversations and trip plans will appear here.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.subtleGrey,
                          height: 1.4,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: _sessions.length,
                      itemBuilder: (ctx, i) {
                        final s = _sessions[i];
                        final id = s['id'] as String? ?? '';
                        final isSelected = id == _activeSessionId;
                        return ListTile(
                          dense: true,
                          selected: isSelected,
                          selectedTileColor:
                              AppColors.saffronPrimary.withAlpha(24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          leading: Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 16,
                            color: isSelected
                                ? AppColors.saffronPrimary
                                : AppColors.subtleGrey,
                          ),
                          title: Text(
                            s['title'] as String? ?? 'Trip Chat',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight:
                                  isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.saffronPrimary
                                  : AppColors.darkSlate,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: AppColors.subtleGrey,
                            ),
                            onPressed: () => _deleteSession(id),
                          ),
                          onTap: () => _openSession(s),
                        );
                      },
                    ),
            ),
            const Divider(height: 1, color: AppColors.stoneBorder),
            ListTile(
              dense: true,
              leading: const Icon(Icons.home_outlined, size: 18),
              title: const Text(
                'Back to Home',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              onTap: () {
                _scaffoldKey.currentState?.closeDrawer();
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(innovationsControllerProvider);
    final theme = Theme.of(context);
    final isWide = MediaQuery.of(context).size.width >= 900;
    final visibleMessages = _viewedHistoryMessages ?? state.chatMessages;

    ref.listen(innovationsControllerProvider, (_, _) => _scrollToBottom());

    final chatColumn = Column(
      children: [
        // Minimal ChatGPT-style Top Bar
        Container(
          decoration: const BoxDecoration(
            color: AppColors.pureWhite,
            border: Border(bottom: BorderSide(color: AppColors.stoneBorder)),
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    if (!isWide)
                      IconButton(
                        icon: const Icon(Icons.menu_rounded),
                        tooltip: 'Conversations',
                        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                      ),
                    const SizedBox(width: 4),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.saffronPrimary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Yatra Mitra AI',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkSlate,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_note_rounded),
                      tooltip: 'New chat',
                      onPressed: _startNewChat,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Messages area
        Expanded(
          child: visibleMessages.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Where are we travelling today?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: AppColors.darkSlate,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final p in const [
                              '3-day Ambaji & Mount Abu plan',
                              'Senior-friendly Varanasi darshan',
                              'Budget Somnath–Dwarka weekend',
                              'Satvik food near Kashi Vishwanath',
                            ])
                              ActionChip(
                                label: Text(p, style: const TextStyle(fontSize: 12)),
                                backgroundColor: AppColors.pureWhite,
                                side: const BorderSide(color: AppColors.stoneBorder),
                                onPressed: () => _sendMessage(p),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: visibleMessages.length,
                  itemBuilder: (context, index) {
                    final msg = visibleMessages[index];
                    return _buildMessageBubble(msg, theme);
                  },
                ),
        ),

        // Suggested quick-prompt chips (from latest AI message)
        if (_viewedHistoryMessages == null &&
            state.chatMessages.isNotEmpty &&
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
                Text('Yatra Mitra is planning your journey...', style: TextStyle(fontSize: 12, color: AppColors.subtleGrey)),
              ],
            ),
          ),

        // ChatGPT-style Sticky Pill Composer
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            color: AppColors.pureWhite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F2ED),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.stoneBorder),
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
                          textInputAction: TextInputAction.send,
                          onSubmitted: _sendMessage,
                          decoration: const InputDecoration(
                            hintText: 'Ask Yatra Mitra AI...',
                            hintStyle: TextStyle(fontSize: 14, color: AppColors.subtleGrey),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: _isListening
                              ? const Icon(Icons.mic, color: Colors.red, key: ValueKey('mic_on'))
                              : const Icon(Icons.mic_none_rounded, color: AppColors.saffronPrimary, key: ValueKey('mic_off')),
                        ),
                        tooltip: _isListening ? 'Listening... Tap to stop' : 'Tap to speak',
                        onPressed: _toggleVoiceInput,
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: AppColors.darkSlate),
                        icon: const Icon(Icons.arrow_upward, color: Colors.white, size: 18),
                        onPressed: () => _sendMessage(_textController.text),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Yatra Mitra AI can make mistakes. Verify timings & advisories.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.5, color: AppColors.subtleGrey),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.pureWhite,
      drawer: isWide ? null : Drawer(width: 272, child: _buildSidePanel(false)),
      body: isWide
          ? Row(
              children: [
                SizedBox(width: 268, child: _buildSidePanel(true)),
                const VerticalDivider(width: 1, color: AppColors.stoneBorder),
                Expanded(child: chatColumn),
              ],
            )
          : chatColumn,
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
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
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
                    Flexible(
                      child: Text(
                        isImpaneled ? 'Verified Yatra Partner' : 'Non-Impaneled • Public Listing',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isImpaneled ? AppColors.satvikGreen : Colors.blueGrey.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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

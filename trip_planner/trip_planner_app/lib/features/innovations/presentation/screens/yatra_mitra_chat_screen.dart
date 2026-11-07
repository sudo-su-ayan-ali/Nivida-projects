import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/models/chat_message.dart';
import '../controllers/innovations_controller.dart';
import '../../../../app/theme/app_colors.dart';

class YatraMitraChatScreen extends ConsumerStatefulWidget {
  const YatraMitraChatScreen({super.key});

  @override
  ConsumerState<YatraMitraChatScreen> createState() => _YatraMitraChatScreenState();
}

class _YatraMitraChatScreenState extends ConsumerState<YatraMitraChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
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
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _sendMessage,
                      decoration: InputDecoration(
                        hintText: 'Ask about elders, food, or aarti timings...',
                        hintStyle: const TextStyle(fontSize: 13, color: AppColors.subtleGrey),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: AppColors.stoneBorder),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: AppColors.saffronPrimary),
                    icon: const Icon(Icons.arrow_upward, color: Colors.white, size: 20),
                    onPressed: () => _sendMessage(_textController.text),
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
                  Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: isUser ? Colors.white : theme.colorScheme.onSurface,
                    ),
                  ),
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
}

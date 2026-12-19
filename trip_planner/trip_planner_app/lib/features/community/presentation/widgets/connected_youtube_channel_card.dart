import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/networking/supabase_client.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/services/youtube_channel_sync_service.dart';
import '../controllers/community_controller.dart';

/// Profile card allowing creators to link a YouTube channel and auto-sync
/// Shorts (<= 2 min -> Moments) and long videos (> 2 min -> Explore) without
/// uploading video files to app storage.
class ConnectedYoutubeChannelCard extends ConsumerStatefulWidget {
  const ConnectedYoutubeChannelCard({super.key});

  @override
  ConsumerState<ConnectedYoutubeChannelCard> createState() =>
      _ConnectedYoutubeChannelCardState();
}

class _ConnectedYoutubeChannelCardState
    extends ConsumerState<ConnectedYoutubeChannelCard> {
  final _service = YoutubeChannelSyncService();
  final _channelCtrl = TextEditingController();
  final _destinationCtrl = TextEditingController(text: 'India');

  YoutubeChannelConnection? _connection;
  String? _loadedUserId;
  bool _isLoading = true;
  bool _isSyncing = false;
  String? _statusMessage;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _loadedUserId = ref.read(currentUserProvider)?.id;
    _loadSaved(_loadedUserId);
  }

  @override
  void dispose() {
    _channelCtrl.dispose();
    _destinationCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSaved(String? userId) async {
    if (userId == null || userId.isEmpty) {
      if (!mounted) return;
      setState(() {
        _connection = null;
        _channelCtrl.clear();
        _statusMessage = null;
        _isLoading = false;
      });
      return;
    }
    final supabase = ref.read(supabaseClientProvider);
    final saved = await _service.loadSavedConnection(
      userId: userId,
      supabaseClient: supabase,
    );
    if (!mounted || _loadedUserId != userId) return;
    setState(() {
      _connection = saved;
      if (saved != null) {
        _channelCtrl.text = saved.channelInput;
        _destinationCtrl.text = saved.defaultDestination;
      } else {
        _channelCtrl.clear();
        _destinationCtrl.text = 'India';
      }
      _isLoading = false;
    });
  }

  Future<void> _connectAndSync() async {
    final input = _channelCtrl.text.trim();
    if (input.isEmpty) {
      setState(() {
        _isError = true;
        _statusMessage = 'Enter a YouTube @handle, channel ID, or URL.';
      });
      return;
    }

    setState(() {
      _isSyncing = true;
      _statusMessage = null;
      _isError = false;
    });

    try {
      final supabase = ref.read(supabaseClientProvider);
      final userId = ref.read(currentUserProvider)?.id ??
          supabase?.auth.currentUser?.id;
      final result = await _service.syncChannel(
        supabaseClient: supabase,
        userId: userId,
        channelInput: input,
        defaultDestination: _destinationCtrl.text.trim(),
      );

      final added = await ref
          .read(communityControllerProvider.notifier)
          .importSyncedYoutubeVideos(result.items);

      final shortsCount = result.items.where((i) => i.isShort).length;
      final longCount = result.items.length - shortsCount;

      if (!mounted) return;
      setState(() {
        _connection = result.connection;
        _isSyncing = false;
        _isError = false;
        _statusMessage =
            'Synced ${result.items.length} videos ($shortsCount Shorts -> Moments, $longCount Explore; $added new).';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSyncing = false;
        _isError = true;
        _statusMessage = e.toString().replaceFirst('Bad state: ', '');
      });
    }
  }

  Future<void> _disconnect() async {
    final supabase = ref.read(supabaseClientProvider);
    final userId =
        ref.read(currentUserProvider)?.id ?? supabase?.auth.currentUser?.id;
    await _service.disconnect(userId: userId, supabaseClient: supabase);
    if (!mounted) return;
    setState(() {
      _connection = null;
      _channelCtrl.clear();
      _statusMessage = 'YouTube channel disconnected.';
      _isError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = ref.watch(currentUserProvider.select((u) => u?.id));
    if (currentUserId != _loadedUserId) {
      _loadedUserId = currentUserId;
      Future.microtask(() => _loadSaved(currentUserId));
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: _isLoading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    color: AppColors.saffronPrimary,
                  ),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.ondemand_video_rounded,
                        color: Colors.redAccent,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Connected Creator Channels',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkSlate,
                          ),
                        ),
                      ),
                      if (_connection != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.satvikGreen.withAlpha(24),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Connected',
                            style: TextStyle(
                              color: AppColors.satvikGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Link your YouTube channel to fetch Shorts (<= 2 min -> Moments) and long vlogs (> 2 min -> Explore) directly—no video uploads needed.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.subtleGrey,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _channelCtrl,
                    decoration: InputDecoration(
                      labelText: 'YouTube @handle or Channel URL',
                      hintText: 'e.g., @BharatYatra or https://youtube.com/@...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.alternate_email_rounded),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _destinationCtrl,
                    decoration: InputDecoration(
                      labelText: 'Default Destination / Region',
                      hintText: 'e.g., Ambaji, Varanasi, India',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(
                        Icons.place_outlined,
                        color: AppColors.peacockTeal,
                      ),
                      isDense: true,
                    ),
                  ),
                  if (_statusMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _statusMessage!,
                      style: TextStyle(
                        fontSize: 12,
                        color: _isError
                            ? AppColors.errorRed
                            : AppColors.satvikGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isSyncing ? null : _connectAndSync,
                          icon: _isSyncing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.sync_rounded, size: 18),
                          label: Text(
                            _isSyncing
                                ? 'Syncing...'
                                : (_connection != null
                                    ? 'Sync Now'
                                    : 'Connect & Sync'),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.saffronPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      if (_connection != null) ...[
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _isSyncing ? null : _disconnect,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.errorRed,
                            side: const BorderSide(color: AppColors.errorRed),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Disconnect'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

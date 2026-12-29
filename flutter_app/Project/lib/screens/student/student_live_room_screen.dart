import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/utils/live_rtc_bridge.dart';

/// Full-screen live workshop viewer for paid students.
/// Connects to the host's live WebRTC screen-share + audio stream and live chat.
class StudentLiveRoomScreen extends StatefulWidget {
  final String title;
  final String studentName;
  final String studentId;
  final String meetingUrl;

  const StudentLiveRoomScreen({
    super.key,
    required this.title,
    required this.studentName,
    required this.studentId,
    required this.meetingUrl,
  });

  @override
  State<StudentLiveRoomScreen> createState() => _StudentLiveRoomScreenState();
}

class _StudentLiveRoomScreenState extends State<StudentLiveRoomScreen> {
  bool _streamConnected = false;
  bool _audioMuted = false;
  bool _showChat = true;
  bool _leaving = false;
  int _elapsedSeconds = 0;
  String _connectionStatus = 'Connecting to workshop...';
  Timer? _timer;
  final _chatCtrl = TextEditingController();
  final List<({String sender, String text, bool isHost})> _messages = [];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
    _connectViewer();
  }

  void _connectViewer() {
    startStudentRtcViewer(
      roomKey: widget.title,
      studentId: widget.studentId,
      onStreamReady: () {
        if (mounted) setState(() => _streamConnected = true);
      },
      onStatusChanged: (status) {
        if (mounted) setState(() => _connectionStatus = status);
      },
      onAutoplayMuted: () {
        if (mounted) setState(() => _audioMuted = true);
      },
      onSessionEnded: (reason) {
        if (!mounted || _leaving) return;
        _leaving = true;
        final messenger = ScaffoldMessenger.maybeOf(context);
        Navigator.of(context).pop(true);
        messenger
          ?..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(reason),
              behavior: SnackBarBehavior.floating,
            ),
          );
      },
      onChatMessage: (sender, text, isHost) {
        if (!mounted || text.trim().isEmpty) return;
        setState(() {
          _messages.add((sender: sender, text: text, isHost: isHost));
        });
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _chatCtrl.dispose();
    stopRtcSession();
    super.dispose();
  }

  String get _formattedDuration {
    final mins = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _sendMessage() {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty) return;
    _chatCtrl.clear();
    setState(() {
      _messages.add((sender: '${widget.studentName} (You)', text: text, isHost: false));
    });
    sendLiveRoomChat(
      roomKey: widget.title,
      sender: widget.studentName,
      text: text,
      isHost: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;
    final remoteVideo = _streamConnected ? buildStudentRemoteVideoWidget() : null;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F17),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: isWide
                  ? Row(
                      children: [
                        Expanded(child: _buildVideoStage(remoteVideo)),
                        if (_showChat)
                          SizedBox(width: 310, child: _buildChatPanel()),
                      ],
                    )
                  : Column(
                      children: [
                        Expanded(child: _buildVideoStage(remoteVideo)),
                        if (_showChat)
                          SizedBox(height: 230, child: _buildChatPanel()),
                      ],
                    ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoStage(Widget? remoteVideo) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFF151B28),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _streamConnected
                ? AppTheme.emerald
                : Colors.white.withAlpha(24),
            width: _streamConnected ? 2 : 1,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: remoteVideo ??
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 36,
                          height: 36,
                          child: CircularProgressIndicator(
                            color: AppTheme.periwinkle,
                            strokeWidth: 3,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Connected to ${widget.title}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _connectionStatus,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
            ),
            if (_streamConnected && _audioMuted)
              Positioned(
                top: 12,
                left: 0,
                right: 0,
                child: Center(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setStudentRemoteAudioMuted(false);
                      setState(() => _audioMuted = false);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.amber,
                      foregroundColor: Colors.black87,
                    ),
                    icon: const Icon(Icons.volume_up_rounded, size: 18),
                    label: const Text('Tap to Unmute Instructor Voice'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      color: const Color(0xFF151B28),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.rose,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.radio_button_checked, size: 12, color: Colors.white),
                const SizedBox(width: 5),
                Text(
                  'LIVE CLASS',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '$_formattedDuration • $_connectionStatus',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: _streamConnected ? AppTheme.emerald : AppTheme.amber,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.rose,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.exit_to_app_rounded, size: 16),
            label: const Text('Leave Class'),
          ),
        ],
      ),
    );
  }

  Widget _buildChatPanel() {
    return Container(
      margin: const EdgeInsets.fromLTRB(0, 14, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF151B28),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withAlpha(20)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble_outline_rounded,
                    size: 16, color: AppTheme.periwinkle),
                const SizedBox(width: 8),
                Text(
                  'Live Class Chat',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: Colors.white.withAlpha(15), height: 1),
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Text(
                      'Ask questions live here',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: Colors.white54,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _messages.length,
                    itemBuilder: (ctx, i) {
                      final m = _messages[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.sender,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: m.isHost
                                    ? AppTheme.periwinkle
                                    : AppTheme.emerald,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              m.text,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: Colors.white.withAlpha(230),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _chatCtrl,
              onSubmitted: (_) => _sendMessage(),
              style: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Ask the teacher...',
                hintStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: Colors.white54,
                ),
                filled: true,
                fillColor: const Color(0xFF0B0F17),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  onPressed: _sendMessage,
                  icon: const Icon(Icons.send_rounded, color: AppTheme.periwinkle),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      color: const Color(0xFF151B28),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: () {
              final next = !_audioMuted;
              setStudentRemoteAudioMuted(next);
              setState(() => _audioMuted = next);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withAlpha(40)),
            ),
            icon: Icon(
              _audioMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              size: 18,
            ),
            label: Text(_audioMuted ? 'Unmute Teacher' : 'Teacher Audio On'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              setState(() {
                _streamConnected = false;
                _connectionStatus = 'Reconnecting stream...';
              });
              _connectViewer();
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withAlpha(40)),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Reconnect'),
          ),
          OutlinedButton.icon(
            onPressed: () => setState(() => _showChat = !_showChat),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withAlpha(40)),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
            label: Text(_showChat ? 'Hide Chat' : 'Show Chat'),
          ),
        ],
      ),
    );
  }
}

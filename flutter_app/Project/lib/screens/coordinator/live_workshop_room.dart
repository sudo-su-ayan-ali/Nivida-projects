import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/utils/live_rtc_bridge.dart';
import 'package:shikshahub/utils/screen_recorder_helper.dart';

class LiveWorkshopSessionResult {
  final bool ended;
  final String? recordingUrl;
  final int durationSeconds;

  const LiveWorkshopSessionResult({
    required this.ended,
    this.recordingUrl,
    this.durationSeconds = 0,
  });
}

enum _ObsScene { screenWithCam, screenOnly, teacherCam }

/// Zoom + OBS Studio hybrid live workshop room for coordinators.
/// Returns a [LiveWorkshopSessionResult] when the host leaves or ends.
class LiveWorkshopRoomScreen extends StatefulWidget {
  final LiveWorkshop workshop;

  const LiveWorkshopRoomScreen({super.key, required this.workshop});

  @override
  State<LiveWorkshopRoomScreen> createState() => _LiveWorkshopRoomScreenState();
}

class _LiveWorkshopRoomScreenState extends State<LiveWorkshopRoomScreen> {
  bool _micMuted = false;
  bool _sysMuted = false;
  bool _cameraOff = false;
  bool _screenSharing = false;
  bool _hasLiveScreenFeed = false;
  bool _hasLiveCameraFeed = false;
  bool _recording = true;
  bool _showSidePanel = true;
  int _sideTab = 0; // 0 = Chat, 1 = Participants
  _ObsScene _activeScene = _ObsScene.screenWithCam;
  int _elapsedSeconds = 0;
  int _connectedPeers = 0;
  int _totalPeers = 0;
  double _micLevel = 0.0;
  double _sysLevel = 0.0;
  Timer? _timer;
  Timer? _meterTimer;

  final _chatCtrl = TextEditingController();
  final List<({String sender, String text, bool isHost})> _messages = [
    (
      sender: 'Aarav Sharma',
      text: 'Good evening ma\'am! Audio and video are clear.',
      isHost: false,
    ),
    (
      sender: 'Sneha Patel',
      text: 'Can we review the ray diagram sign convention first?',
      isHost: false,
    ),
  ];

  final List<({String name, bool muted, bool handRaised})> _attendees = [
    (name: 'Aarav Sharma', muted: true, handRaised: false),
    (name: 'Sneha Patel', muted: true, handRaised: true),
    (name: 'Rohan Verma', muted: true, handRaised: false),
    (name: 'Priya Nair', muted: true, handRaised: false),
  ];

  @override
  void initState() {
    super.initState();
    startHostRtcBroadcast(
      roomKey: widget.workshop.title,
      onPeersChanged: (connected, total) {
        if (!mounted) return;
        setState(() {
          _connectedPeers = connected;
          _totalPeers = total;
        });
      },
      onChatMessage: (sender, text, isHost) {
        if (!mounted || isHost || text.trim().isEmpty) return;
        setState(() {
          _messages.add((sender: sender, text: text, isHost: false));
        });
      },
    );
    _initRecording();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _recording) {
        setState(() => _elapsedSeconds++);
      }
    });
    _meterTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted) return;
      final nextMic = _micMuted ? 0.0 : getMicAudioLevel();
      final nextSys = _sysMuted ? 0.0 : getSystemAudioLevel();
      if (nextMic != _micLevel || nextSys != _sysLevel) {
        setState(() {
          _micLevel = nextMic;
          _sysLevel = nextSys;
        });
      }
    });
  }

  Future<void> _initRecording() async {
    final result = await startScreenRecording();
    if (!mounted) return;
    final useScreen = result.hasScreen;
    setState(() {
      _hasLiveScreenFeed = result.hasScreen;
      _hasLiveCameraFeed = result.hasCamera;
      if (result.hasScreen) {
        _screenSharing = true;
        _activeScene = _ObsScene.screenWithCam;
      }
    });
    await notifyHostStreamsReady(preferScreen: useScreen);
  }

  Future<void> _endSession() async {
    await endHostRtcSession(
      reason: 'Instructor ended "${widget.workshop.title}".',
    );
    final recordedUrl = await stopScreenRecording();
    if (!mounted) return;
    Navigator.pop(
      context,
      LiveWorkshopSessionResult(
        ended: true,
        recordingUrl: recordedUrl ?? 'available',
        durationSeconds: _elapsedSeconds,
      ),
    );
  }

  Future<void> _leaveWithoutEnding() async {
    await endHostRtcSession(
      reason: 'Instructor left "${widget.workshop.title}".',
    );
    await stopScreenRecording();
    if (!mounted) return;
    Navigator.pop(
      context,
      LiveWorkshopSessionResult(
        ended: false,
        durationSeconds: _elapsedSeconds,
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _meterTimer?.cancel();
    _chatCtrl.dispose();
    endHostRtcSession(
      reason: 'Instructor closed "${widget.workshop.title}".',
    );
    super.dispose();
  }

  String get _formattedDuration {
    final mins = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _sendChat() {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add((sender: 'Dr. Ananya Rao (Host)', text: text, isHost: true));
      _chatCtrl.clear();
    });
    sendLiveRoomChat(
      roomKey: widget.workshop.title,
      sender: 'Dr. Ananya Rao (Host)',
      text: text,
      isHost: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F17),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: Row(
                children: [
                  Expanded(child: _buildMainStage(isWide)),
                  if (_showSidePanel && isWide)
                    SizedBox(width: 310, child: _buildSidePanel()),
                ],
              ),
            ),
            _buildControlBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
                  'LIVE',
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
                  widget.workshop.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '$_formattedDuration • ${_totalPeers == 0 ? '${widget.workshop.registered + 1} participants' : '$_connectedPeers/$_totalPeers students streaming'} • OBS Program Output',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: (_recording ? Colors.redAccent : AppTheme.amber).withAlpha(30),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: (_recording ? Colors.redAccent : AppTheme.amber).withAlpha(110),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _recording ? Icons.fiber_manual_record : Icons.pause_circle_filled,
                  size: 12,
                  color: _recording ? Colors.redAccent : AppTheme.amber,
                ),
                const SizedBox(width: 5),
                Text(
                  _recording ? 'Recording' : 'Rec Paused',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: _leaveWithoutEnding,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withAlpha(40)),
            ),
            child: const Text('Back'),
          ),
        ],
      ),
    );
  }

  Widget _buildMainStage(bool isWide) {
    final screenPreview = _hasLiveScreenFeed ? buildScreenPreviewWidget() : null;
    final cameraPreview = _hasLiveCameraFeed ? buildCameraPreviewWidget() : null;
    final showScreen = _screenSharing && _activeScene != _ObsScene.teacherCam;
    final showCamOverlay = !_cameraOff && _activeScene == _ObsScene.screenWithCam;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          if (lastMediaError != null && (!_hasLiveScreenFeed || !_hasLiveCameraFeed))
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.amber.withAlpha(35),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.amber),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      size: 16, color: AppTheme.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lastMediaError!,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_screenSharing)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: AppTheme.emerald.withAlpha(35),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.emerald),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.screen_share_rounded, size: 16, color: AppTheme.emerald),
                  const SizedBox(width: 8),
                  Text(
                    'You are sharing your screen',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFF151B28),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: showScreen ? AppTheme.emerald : Colors.white.withAlpha(20),
                  width: showScreen ? 2 : 1,
                ),
              ),
              child: Stack(
                children: [
                  if (showScreen && screenPreview != null)
                    Positioned.fill(child: screenPreview)
                  else if (!showScreen && !_cameraOff && cameraPreview != null)
                    Positioned.fill(child: cameraPreview)
                  else
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor: AppTheme.periwinkle.withAlpha(35),
                            child: Icon(
                              showScreen
                                  ? Icons.present_to_all_rounded
                                  : _cameraOff
                                      ? Icons.videocam_off_rounded
                                      : Icons.cast_for_education_rounded,
                              size: 38,
                              color: showScreen ? AppTheme.emerald : AppTheme.periwinkle,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            showScreen
                                ? 'Screen Share Active (${widget.workshop.title})'
                                : _cameraOff
                                    ? 'Camera is turned off'
                                    : 'Dr. Ananya Rao (Host Camera)',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            showScreen
                                ? 'Broadcasting display + teacher audio to ${widget.workshop.registered} students'
                                : 'HD Video Stream • ${widget.workshop.duration}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                          if (!_screenSharing || !_hasLiveCameraFeed) ...[
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                if (!_screenSharing)
                                  ElevatedButton.icon(
                                    onPressed: _toggleScreenShare,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.emerald,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.screen_share_rounded,
                                        size: 18),
                                    label: const Text('Start Screen Share'),
                                  ),
                                if (!_hasLiveCameraFeed)
                                  ElevatedButton.icon(
                                    onPressed: () async {
                                      final ok = await ensureMicCameraStream();
                                      if (!mounted) return;
                                      if (ok) {
                                        setState(() => _hasLiveCameraFeed = true);
                                        await notifyHostStreamsReady(
                                            preferScreen: _screenSharing);
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.periwinkle,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.mic_rounded, size: 18),
                                    label: const Text('Enable Mic & Camera'),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  if (showCamOverlay)
                    Positioned(
                      right: 14,
                      bottom: 14,
                      width: 180,
                      height: 112,
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F2937),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.periwinkle, width: 2),
                          boxShadow: const [
                            BoxShadow(color: Colors.black54, blurRadius: 12),
                          ],
                        ),
                        child: Stack(
                          children: [
                            if (cameraPreview != null)
                              Positioned.fill(child: cameraPreview)
                            else
                              const Center(
                                child: Icon(
                                  Icons.person_rounded,
                                  color: AppTheme.periwinkle,
                                  size: 36,
                                ),
                              ),
                            Positioned(
                              left: 6,
                              bottom: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Teacher Cam',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    left: 14,
                    bottom: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _micMuted ? Icons.mic_off : Icons.mic,
                            size: 14,
                            color: _micMuted ? Colors.redAccent : AppTheme.emerald,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Dr. Ananya Rao (You)',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildObsDocks(isWide),
        ],
      ),
    );
  }

  Widget _buildObsDocks(bool isWide) {
    return SizedBox(
      height: 112,
      child: Row(
        children: [
          Expanded(
            child: _obsDockPanel(
              title: 'Scenes',
              child: ListView(
                children: [
                  _sceneRow('Screen + Cam PiP', _ObsScene.screenWithCam),
                  _sceneRow('Screen Only', _ObsScene.screenOnly),
                  _sceneRow('Teacher Cam', _ObsScene.teacherCam),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _obsDockPanel(
              title: 'Sources',
              child: ListView(
                children: [
                  _sourceRow('Display Capture', _screenSharing),
                  _sourceRow('Teacher Webcam', !_cameraOff),
                  _sourceRow('Microphone', !_micMuted),
                ],
              ),
            ),
          ),
          if (isWide) ...[
            const SizedBox(width: 10),
            Expanded(
              child: _obsDockPanel(
                title: 'Audio Mixer & Stream',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _mixerRow(
                      label: 'Mic/Aux',
                      level: _micMuted ? 0.0 : _micLevel,
                      muted: _micMuted,
                      onToggleMute: () {
                        final next = !_micMuted;
                        setMicMuted(next);
                        setState(() => _micMuted = next);
                      },
                    ),
                    _mixerRow(
                      label: 'System',
                      level: _sysMuted ? 0.0 : _sysLevel,
                      muted: _sysMuted,
                      onToggleMute: () {
                        final next = !_sysMuted;
                        setSystemAudioMuted(next);
                        setState(() => _sysMuted = next);
                      },
                    ),
                    Text(
                      '${_recording ? 'REC' : 'PAUSED'} $_formattedDuration • 1080p 30fps',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _recording ? Colors.redAccent : AppTheme.amber,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _mixerRow({
    required String label,
    required double level,
    required bool muted,
    required VoidCallback onToggleMute,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 48,
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.white70),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: level,
              minHeight: 6,
              backgroundColor: Colors.white12,
              color: muted ? Colors.redAccent : AppTheme.emerald,
            ),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: onToggleMute,
          child: Icon(
            muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            size: 14,
            color: muted ? Colors.redAccent : Colors.white70,
          ),
        ),
      ],
    );
  }

  Widget _obsDockPanel({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF151B28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withAlpha(18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Colors.white54,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _sceneRow(String label, _ObsScene scene) {
    final active = _activeScene == scene;
    return InkWell(
      onTap: () => setState(() {
        _activeScene = scene;
        if (scene != _ObsScene.teacherCam) {
          _screenSharing = true;
        }
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: active ? AppTheme.periwinkleDark.withAlpha(90) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? Colors.white : Colors.white70,
          ),
        ),
      ),
    );
  }

  Widget _sourceRow(String label, bool active) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: active ? AppTheme.emerald : Colors.redAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: active ? Colors.white : Colors.white54,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidePanel() {
    return Container(
      margin: const EdgeInsets.fromLTRB(0, 14, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF151B28),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withAlpha(18)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(child: _sideTabButton('Chat', 0)),
                const SizedBox(width: 8),
                Expanded(
                  child: _sideTabButton(
                    'Participants (${widget.workshop.registered + 1})',
                    1,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: Colors.white.withAlpha(15), height: 1),
          Expanded(
            child: _sideTab == 0 ? _buildChatTab() : _buildParticipantsTab(),
          ),
        ],
      ),
    );
  }

  Widget _sideTabButton(String label, int index) {
    final active = _sideTab == index;
    return InkWell(
      onTap: () => setState(() => _sideTab = index),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppTheme.periwinkleDark : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildChatTab() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: _messages.length,
            itemBuilder: (ctx, i) {
              final m = _messages[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.sender,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: m.isHost ? AppTheme.periwinkle : AppTheme.emerald,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      m.text,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: Colors.white.withAlpha(220),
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
            onSubmitted: (_) => _sendChat(),
            style: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Message everyone...',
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
                onPressed: _sendChat,
                icon: const Icon(Icons.send_rounded, color: AppTheme.periwinkle),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildParticipantsTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.person_rounded, color: AppTheme.periwinkle),
          title: Text(
            'Dr. Ananya Rao (Host)',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          trailing: Icon(
            _micMuted ? Icons.mic_off : Icons.mic,
            size: 16,
            color: _micMuted ? Colors.redAccent : AppTheme.emerald,
          ),
        ),
        ..._attendees.map(
          (a) => ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.school_outlined, color: Colors.white70),
            title: Text(
              a.name,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: Colors.white,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (a.handRaised)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(
                      Icons.pan_tool_rounded,
                      size: 15,
                      color: AppTheme.amber,
                    ),
                  ),
                Icon(
                  a.muted ? Icons.mic_off : Icons.mic,
                  size: 16,
                  color: a.muted ? Colors.white54 : AppTheme.emerald,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _toggleScreenShare() async {
    final next = !_screenSharing;
    if (next && !hasLiveScreenTrack()) {
      final ok = await requestScreenShareStream();
      if (!mounted) return;
      if (kIsWeb && !ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lastMediaError ??
                  'Screen share was cancelled or blocked by the browser.',
            ),
          ),
        );
        return;
      }
      if (ok) {
        setState(() => _hasLiveScreenFeed = true);
      }
    }
    setScreenShareEnabled(next);
    await notifyHostStreamsReady(preferScreen: next);
    if (!mounted) return;
    setState(() {
      _screenSharing = next;
      if (_screenSharing && _activeScene == _ObsScene.teacherCam) {
        _activeScene = _ObsScene.screenWithCam;
      }
    });
  }

  Widget _buildControlBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: const Color(0xFF151B28),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          _controlButton(
            icon: _micMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
            label: _micMuted ? 'Unmute' : 'Mute',
            active: !_micMuted,
            onTap: () async {
              final next = !_micMuted;
              if (!next && !hasLiveAudioTrack()) {
                final ok = await ensureMicCameraStream();
                if (ok && mounted) {
                  setState(() => _hasLiveCameraFeed = true);
                }
              }
              setMicMuted(next);
              await notifyHostStreamsReady(preferScreen: _screenSharing);
              if (mounted) setState(() => _micMuted = next);
            },
          ),
          _controlButton(
            icon: _cameraOff ? Icons.videocam_off_rounded : Icons.videocam_rounded,
            label: _cameraOff ? 'Start Video' : 'Stop Video',
            active: !_cameraOff,
            onTap: () async {
              final next = !_cameraOff;
              if (!next && !_hasLiveCameraFeed) {
                final ok = await ensureMicCameraStream(requireVideo: true);
                if (ok && mounted) {
                  setState(() => _hasLiveCameraFeed = true);
                }
              }
              setCameraOff(next);
              await notifyHostStreamsReady(preferScreen: _screenSharing);
              if (mounted) setState(() => _cameraOff = next);
            },
          ),
          _controlButton(
            icon: _screenSharing
                ? Icons.stop_screen_share_rounded
                : Icons.screen_share_rounded,
            label: _screenSharing ? 'Stop Share' : 'Share Screen',
            active: _screenSharing,
            activeColor: AppTheme.emerald,
            onTap: _toggleScreenShare,
          ),
          _controlButton(
            icon: Icons.fiber_manual_record_rounded,
            label: _recording ? 'Pause Rec' : 'Resume Rec',
            active: _recording,
            activeColor: Colors.redAccent,
            onTap: () {
              final nextRecording = !_recording;
              setRecordingPaused(!nextRecording);
              setState(() => _recording = nextRecording);
            },
          ),
          _controlButton(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Chat',
            active: _showSidePanel && _sideTab == 0,
            onTap: () => setState(() {
              if (_showSidePanel && _sideTab == 0) {
                _showSidePanel = false;
              } else {
                _showSidePanel = true;
                _sideTab = 0;
              }
            }),
          ),
          ElevatedButton.icon(
            onPressed: _endSession,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.rose,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
            icon: const Icon(Icons.call_end_rounded, size: 18),
            label: const Text('End Session'),
          ),
        ],
      ),
    );
  }

  Widget _controlButton({
    required IconData icon,
    required String label,
    required bool active,
    Color? activeColor,
    required VoidCallback onTap,
  }) {
    final fg = active ? (activeColor ?? Colors.white) : Colors.white60;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(active ? 18 : 8),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

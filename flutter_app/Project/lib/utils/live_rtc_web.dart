import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web/web.dart' as web;

import 'screen_recorder_web.dart';

typedef LiveChatCallback = void Function(String sender, String text, bool isHost);

const _studentRemoteViewType = 'vrlearners-student-remote-view';

class _HostPeerSession {
  final String viewerId;
  final String offerId;
  final web.RTCPeerConnection pc;
  final web.RTCRtpSender audioSender;
  final web.RTCRtpSender videoSender;
  final DateTime createdAt;
  bool connected = false;

  _HostPeerSession({
    required this.viewerId,
    required this.offerId,
    required this.pc,
    required this.audioSender,
    required this.videoSender,
    required this.createdAt,
  });
}

RealtimeChannel? _rtcChannel;
final Map<String, _HostPeerSession> _hostSessions = {};
final Map<String, List<web.RTCIceCandidateInit>> _pendingHostCandidates = {};
final List<web.RTCIceCandidateInit> _pendingStudentCandidates = [];
void Function(int connected, int total)? _onPeersChangedCb;
bool _hostPreferScreen = true;

Timer? _joinRetryTimer;
web.RTCPeerConnection? _studentPeer;
web.MediaStream? _studentRemoteStream;
web.HTMLVideoElement? _studentVideoEl;
bool _studentViewRegistered = false;
bool _studentAudioMuted = false;
String? _activeStudentOfferId;
VoidCallback? _onAutoplayMutedCb;
void Function(String status)? _onStatusChangedCb;
void Function(String reason)? _onSessionEndedCb;
bool _sessionEndedNotified = false;
bool _sawHostPresence = false;
Timer? _hostLeaveGraceTimer;
web.EventListener? _beforeUnloadListener;
web.EventListener? _pageHideListener;

String _sanitizeRoom(String roomKey) =>
    roomKey.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');

Map<String, dynamic> _unwrapBroadcast(Map<String, dynamic> raw) {
  final inner = raw['payload'];
  if (inner is Map) {
    return Map<String, dynamic>.from(inner);
  }
  return raw;
}

int? _parseSdpMLineIndex(dynamic raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw?.toString() ?? '');
}

void _ensureStudentViewRegistered() {
  if (_studentViewRegistered) return;
  _studentViewRegistered = true;

  ui_web.platformViewRegistry.registerViewFactory(_studentRemoteViewType, (int id) {
    final video = web.document.createElement('video') as web.HTMLVideoElement
      ..autoplay = true
      ..muted = _studentAudioMuted
      ..playsInline = true
      ..controls = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'contain'
      ..style.backgroundColor = '#0b0f17';
    _studentVideoEl = video;
    if (_studentRemoteStream != null) {
      video.srcObject = _studentRemoteStream;
      _playRemoteVideo(video);
    }
    return video;
  });
}

void _playRemoteVideo(web.HTMLVideoElement video) {
  video.muted = _studentAudioMuted;
  video.volume = _studentAudioMuted ? 0.0 : 1.0;
  video.play().toDart.catchError((_) {
    if (!_studentAudioMuted) {
      _studentAudioMuted = true;
      video.muted = true;
      _onAutoplayMutedCb?.call();
      video.play();
    }
    return null;
  });
}

web.RTCPeerConnection _createPeerConnection() {
  final config = web.RTCConfiguration(
    iceServers: [
      web.RTCIceServer(urls: 'stun:stun.l.google.com:19302'.toJS),
      web.RTCIceServer(urls: 'stun:stun1.l.google.com:19302'.toJS),
      web.RTCIceServer(urls: 'stun:stun2.l.google.com:19302'.toJS),
      web.RTCIceServer(urls: 'stun:stun3.l.google.com:19302'.toJS),
    ].toJS,
  );
  return web.RTCPeerConnection(config);
}

Future<void> _gatherIceBriefly(web.RTCPeerConnection pc) async {
  if (pc.iceGatheringState == 'complete') return;
  final completer = Completer<void>();
  Timer(const Duration(milliseconds: 600), () {
    if (!completer.isCompleted) completer.complete();
  });
  pc.onicegatheringstatechange = ((web.Event _) {
    if (pc.iceGatheringState == 'complete' && !completer.isCompleted) {
      completer.complete();
    }
  }).toJS;
  await completer.future;
  pc.onicegatheringstatechange = null;
}

web.MediaStreamTrack? _pickActiveAudioTrack() {
  final camera = activeCameraStream;
  if (camera != null) {
    for (final track in camera.getAudioTracks().toDart) {
      if (track.readyState == 'live') return track;
    }
  }
  final screen = activeScreenStream;
  if (screen != null) {
    for (final track in screen.getAudioTracks().toDart) {
      if (track.readyState == 'live') return track;
    }
  }
  return null;
}

web.MediaStreamTrack? _pickActiveVideoTrack({bool preferScreen = true}) {
  if (preferScreen && hasLiveScreenTrack()) {
    for (final track in activeScreenStream!.getVideoTracks().toDart) {
      if (track.readyState == 'live') return track;
    }
  }
  final camera = activeCameraStream;
  if (camera != null) {
    for (final track in camera.getVideoTracks().toDart) {
      if (track.readyState == 'live') return track;
    }
  }
  if (!preferScreen && hasLiveScreenTrack()) {
    for (final track in activeScreenStream!.getVideoTracks().toDart) {
      if (track.readyState == 'live') return track;
    }
  }
  return null;
}

Future<void> _syncTracksToSession(_HostPeerSession session) async {
  try {
    await session.audioSender.replaceTrack(_pickActiveAudioTrack()).toDart;
  } catch (_) {}
  try {
    await session.videoSender
        .replaceTrack(_pickActiveVideoTrack(preferScreen: _hostPreferScreen))
        .toDart;
  } catch (_) {}
}

void _emitPeerCounts() {
  final total = _hostSessions.length;
  final connected = _hostSessions.values.where((s) => s.connected).length;
  _onPeersChangedCb?.call(connected, total);
}

Future<void> startHostRtcBroadcast({
  required String roomKey,
  LiveChatCallback? onChatMessage,
  void Function(int connected, int total)? onPeersChanged,
}) async {
  await stopRtcSession();
  _onPeersChangedCb = onPeersChanged;
  _hostPreferScreen = true;

  try {
    final client = Supabase.instance.client;
    final channel = client.channel('rtc:${_sanitizeRoom(roomKey)}');

    Future<void> createAndOffer(String viewerId) async {
      final existing = _hostSessions[viewerId];
      if (existing != null) {
        final state = existing.pc.connectionState;
        final age = DateTime.now().difference(existing.createdAt).inSeconds;
        if (state == 'connected' ||
            (state == 'connecting' && age < 12) ||
            (state == 'new' && age < 10)) {
          await _syncTracksToSession(existing);
          return;
        }
        try {
          existing.pc.close();
        } catch (_) {}
        _hostSessions.remove(viewerId);
      }

      final offerId = '${DateTime.now().microsecondsSinceEpoch}';
      final pc = _createPeerConnection();
      final outStream = web.MediaStream();

      final audioTr = pc.addTransceiver(
        'audio'.toJS,
        web.RTCRtpTransceiverInit(
          direction: 'sendonly',
          streams: [outStream].toJS,
        ),
      );
      final videoTr = pc.addTransceiver(
        'video'.toJS,
        web.RTCRtpTransceiverInit(
          direction: 'sendonly',
          streams: [outStream].toJS,
        ),
      );

      final session = _HostPeerSession(
        viewerId: viewerId,
        offerId: offerId,
        pc: pc,
        audioSender: audioTr.sender,
        videoSender: videoTr.sender,
        createdAt: DateTime.now(),
      );
      _hostSessions[viewerId] = session;
      _emitPeerCounts();

      await _syncTracksToSession(session);

      void updateState() {
        final cState = pc.connectionState;
        final iState = pc.iceConnectionState;
        session.connected =
            cState == 'connected' || iState == 'connected' || iState == 'completed';
        _emitPeerCounts();
      }

      pc.onconnectionstatechange = ((web.Event _) => updateState()).toJS;
      pc.oniceconnectionstatechange = ((web.Event _) => updateState()).toJS;

      pc.onicecandidate = ((web.RTCPeerConnectionIceEvent ev) {
        final cand = ev.candidate;
        if (cand != null && cand.candidate.isNotEmpty) {
          channel.sendBroadcastMessage(
            event: 'ice-candidate',
            payload: {
              'to': viewerId,
              'from': 'host',
              'offerId': offerId,
              'candidate': cand.candidate,
              'sdpMid': cand.sdpMid,
              'sdpMLineIndex': cand.sdpMLineIndex,
            },
          );
        }
      }).toJS;

      final offer = await pc.createOffer().toDart;
      if (offer == null) return;
      await pc
          .setLocalDescription(offer as web.RTCLocalSessionDescriptionInit)
          .toDart;
      await _gatherIceBriefly(pc);

      final localSdp = pc.localDescription;
      channel.sendBroadcastMessage(
        event: 'rtc-offer',
        payload: {
          'to': viewerId,
          'offerId': offerId,
          'sdp': localSdp?.sdp ?? offer.sdp,
          'sdpType': localSdp?.type ?? offer.type,
        },
      );
    }

    channel
        .onBroadcast(
          event: 'student-join',
          callback: (raw) {
            final payload = _unwrapBroadcast(raw);
            final viewerId =
                (payload['viewerId'] ?? payload['studentId'])?.toString();
            if (viewerId != null && viewerId.isNotEmpty) {
              createAndOffer(viewerId);
            }
          },
        )
        .onBroadcast(
          event: 'rtc-answer',
          callback: (raw) async {
            final payload = _unwrapBroadcast(raw);
            final from = payload['from']?.toString();
            final offerId = payload['offerId']?.toString();
            final sdp = payload['sdp']?.toString();
            final rawType = payload['sdpType']?.toString();
            final type = (rawType == 'answer' ||
                    rawType == 'pranswer' ||
                    rawType == 'rollback')
                ? rawType!
                : 'answer';
            if (from == null || sdp == null) return;
            final session = _hostSessions[from];
            if (session == null) return;
            if (offerId != null && offerId != session.offerId) return;
            if (session.pc.signalingState != 'have-local-offer') return;
            try {
              final desc = web.RTCSessionDescriptionInit(type: type, sdp: sdp);
              await session.pc.setRemoteDescription(desc).toDart;
              final queued = _pendingHostCandidates.remove(from);
              if (queued != null) {
                for (final c in queued) {
                  try {
                    await session.pc.addIceCandidate(c).toDart;
                  } catch (_) {}
                }
              }
            } catch (_) {}
          },
        )
        .onBroadcast(
          event: 'ice-candidate',
          callback: (raw) async {
            final payload = _unwrapBroadcast(raw);
            if (payload['to'] != 'host') return;
            final from = payload['from']?.toString();
            final offerId = payload['offerId']?.toString();
            final cand = payload['candidate']?.toString();
            if (from == null || cand == null || cand.isEmpty) return;
            final session = _hostSessions[from];
            if (session != null && offerId != null && offerId != session.offerId) {
              return;
            }
            final init = web.RTCIceCandidateInit(
              candidate: cand,
              sdpMid: payload['sdpMid']?.toString(),
              sdpMLineIndex: _parseSdpMLineIndex(payload['sdpMLineIndex']),
            );
            if (session != null && session.pc.remoteDescription != null) {
              try {
                await session.pc.addIceCandidate(init).toDart;
              } catch (_) {}
            } else {
              _pendingHostCandidates.putIfAbsent(from, () => []).add(init);
            }
          },
        )
        .onBroadcast(
          event: 'chat-message',
          callback: (raw) {
            final payload = _unwrapBroadcast(raw);
            if (onChatMessage != null) {
              onChatMessage(
                payload['sender']?.toString() ?? 'Student',
                payload['text']?.toString() ?? '',
                payload['isHost'] == true,
              );
            }
          },
        )
        .subscribe((status, [_]) async {
      if (status == RealtimeSubscribeStatus.subscribed) {
        try {
          await channel.track({'role': 'host'});
        } catch (_) {}
        await notifyHostStreamsReady(preferScreen: _hostPreferScreen);
      }
    });

    _beforeUnloadListener = ((web.Event _) {
      endHostRtcSession(reason: 'Instructor disconnected from the live class.');
    }).toJS;
    _pageHideListener = _beforeUnloadListener;
    web.window.addEventListener('beforeunload', _beforeUnloadListener);
    web.window.addEventListener('pagehide', _pageHideListener);

    _rtcChannel = channel;
  } catch (_) {}
}

Future<void> endHostRtcSession({
  String reason = 'Instructor ended the live session.',
}) async {
  final ch = _rtcChannel;
  if (ch != null) {
    try {
      await ch.sendBroadcastMessage(
        event: 'host-ended',
        payload: {'reason': reason},
      );
    } catch (_) {}
    try {
      await ch.untrack();
    } catch (_) {}
  }
  await stopRtcSession();
}

Future<void> notifyHostStreamsReady({bool preferScreen = true}) async {
  _hostPreferScreen = preferScreen;
  try {
    final ch = _rtcChannel;
    if (ch == null) return;
    for (final session in _hostSessions.values.toList()) {
      await _syncTracksToSession(session);
    }
    await ch.sendBroadcastMessage(
      event: 'host-ready',
      payload: {'ready': true},
    );
  } catch (_) {}
}

Future<void> startStudentRtcViewer({
  required String roomKey,
  required String studentId,
  VoidCallback? onStreamReady,
  LiveChatCallback? onChatMessage,
  void Function(String status)? onStatusChanged,
  VoidCallback? onAutoplayMuted,
  void Function(String reason)? onSessionEnded,
}) async {
  await stopRtcSession();
  _ensureStudentViewRegistered();
  _onStatusChangedCb = onStatusChanged;
  _onAutoplayMutedCb = onAutoplayMuted;
  _onSessionEndedCb = onSessionEnded;
  _sessionEndedNotified = false;
  _sawHostPresence = false;

  final viewerId = '${studentId}_${DateTime.now().microsecondsSinceEpoch}';
  final remoteStream = web.MediaStream();
  _studentRemoteStream = remoteStream;
  _onStatusChangedCb?.call('Connecting to workshop room...');

  try {
    final client = Supabase.instance.client;
    final channel = client.channel('rtc:${_sanitizeRoom(roomKey)}');

    void fireSessionEnded(String reason) {
      if (_sessionEndedNotified) return;
      _sessionEndedNotified = true;
      final cb = _onSessionEndedCb;
      stopRtcSession();
      cb?.call(reason);
    }

    bool hostStillPresent() {
      for (final entry in channel.presenceState()) {
        if (entry.presences.any((p) => p.payload['role'] == 'host')) {
          return true;
        }
      }
      return false;
    }

    void sendJoinSignal() {
      channel.sendBroadcastMessage(
        event: 'student-join',
        payload: {'studentId': studentId, 'viewerId': viewerId},
      );
    }

    bool isPeerConnected() {
      final pc = _studentPeer;
      if (pc == null) return false;
      return pc.connectionState == 'connected' ||
          pc.iceConnectionState == 'connected' ||
          pc.iceConnectionState == 'completed';
    }

    void setupStudentPeer(String offerId) {
      try {
        _studentPeer?.close();
      } catch (_) {}
      _pendingStudentCandidates.clear();

      for (final oldTrack in remoteStream.getTracks().toDart.toList()) {
        try {
          remoteStream.removeTrack(oldTrack);
        } catch (_) {}
      }

      final pc = _createPeerConnection();
      _studentPeer = pc;

      pc.ontrack = ((web.RTCTrackEvent ev) {
        final incoming = ev.track;
        final existingIds =
            remoteStream.getTracks().toDart.map((t) => t.id).toSet();
        if (!existingIds.contains(incoming.id)) {
          remoteStream.addTrack(incoming);
        }
        incoming.onunmute = ((web.Event _) {
          if (_studentVideoEl != null) {
            _playRemoteVideo(_studentVideoEl!);
          }
          onStreamReady?.call();
        }).toJS;
        if (_studentVideoEl != null) {
          _studentVideoEl!.srcObject = remoteStream;
          _playRemoteVideo(_studentVideoEl!);
        }
        onStreamReady?.call();
      }).toJS;

      void updateConnState() {
        final cState = pc.connectionState;
        final iState = pc.iceConnectionState;
        if (cState == 'connected' ||
            iState == 'connected' ||
            iState == 'completed') {
          _joinRetryTimer?.cancel();
          _joinRetryTimer = null;
          _onStatusChangedCb?.call('Connected to live stream');
          onStreamReady?.call();
        } else if (cState == 'failed' || iState == 'failed') {
          _onStatusChangedCb?.call('Stream connection failed — retrying...');
          _activeStudentOfferId = null;
          sendJoinSignal();
        } else if (cState == 'connecting' || iState == 'checking') {
          _onStatusChangedCb?.call('Establishing video & audio stream...');
        }
      }

      pc.onconnectionstatechange = ((web.Event _) => updateConnState()).toJS;
      pc.oniceconnectionstatechange = ((web.Event _) => updateConnState()).toJS;

      pc.onicecandidate = ((web.RTCPeerConnectionIceEvent ev) {
        final cand = ev.candidate;
        if (cand != null && cand.candidate.isNotEmpty) {
          channel.sendBroadcastMessage(
            event: 'ice-candidate',
            payload: {
              'to': 'host',
              'from': viewerId,
              'offerId': offerId,
              'candidate': cand.candidate,
              'sdpMid': cand.sdpMid,
              'sdpMLineIndex': cand.sdpMLineIndex,
            },
          );
        }
      }).toJS;
    }

    channel
        .onBroadcast(
          event: 'rtc-offer',
          callback: (raw) async {
            final payload = _unwrapBroadcast(raw);
            final target = payload['to']?.toString();
            if (target != viewerId && target != studentId) return;
            final offerId =
                payload['offerId']?.toString() ?? 'default-$studentId';
            if (_activeStudentOfferId == offerId) return;
            final sdp = payload['sdp']?.toString();
            final rawType = payload['sdpType']?.toString();
            final type = (rawType == 'offer' ||
                    rawType == 'pranswer' ||
                    rawType == 'rollback')
                ? rawType!
                : 'offer';
            if (sdp == null) return;

            _activeStudentOfferId = offerId;
            _onStatusChangedCb?.call('Offer received — handshaking media...');
            setupStudentPeer(offerId);
            final pc = _studentPeer!;

            try {
              await pc
                  .setRemoteDescription(
                    web.RTCSessionDescriptionInit(type: type, sdp: sdp),
                  )
                  .toDart;
              if (_pendingStudentCandidates.isNotEmpty) {
                final queued = List<web.RTCIceCandidateInit>.from(
                    _pendingStudentCandidates);
                _pendingStudentCandidates.clear();
                for (final c in queued) {
                  try {
                    await pc.addIceCandidate(c).toDart;
                  } catch (_) {}
                }
              }
              final answer = await pc.createAnswer().toDart;
              if (answer == null) return;
              await pc
                  .setLocalDescription(
                      answer as web.RTCLocalSessionDescriptionInit)
                  .toDart;
              await _gatherIceBriefly(pc);
              final localSdp = pc.localDescription;
              channel.sendBroadcastMessage(
                event: 'rtc-answer',
                payload: {
                  'from': viewerId,
                  'offerId': offerId,
                  'sdp': localSdp?.sdp ?? answer.sdp,
                  'sdpType': localSdp?.type ?? answer.type,
                },
              );
            } catch (e) {
              _activeStudentOfferId = null;
              _onStatusChangedCb?.call('WebRTC handshake error: $e');
            }
          },
        )
        .onBroadcast(
          event: 'ice-candidate',
          callback: (raw) async {
            final payload = _unwrapBroadcast(raw);
            final target = payload['to']?.toString();
            if (target != viewerId && target != studentId) return;
            final offerId = payload['offerId']?.toString();
            if (offerId != null &&
                _activeStudentOfferId != null &&
                offerId != _activeStudentOfferId) {
              return;
            }
            final cand = payload['candidate']?.toString();
            if (cand == null || cand.isEmpty) return;
            final init = web.RTCIceCandidateInit(
              candidate: cand,
              sdpMid: payload['sdpMid']?.toString(),
              sdpMLineIndex: _parseSdpMLineIndex(payload['sdpMLineIndex']),
            );
            final pc = _studentPeer;
            if (pc != null && pc.remoteDescription != null) {
              try {
                await pc.addIceCandidate(init).toDart;
              } catch (_) {}
            } else {
              _pendingStudentCandidates.add(init);
            }
          },
        )
        .onBroadcast(
          event: 'host-ready',
          callback: (_) {
            if (!isPeerConnected()) {
              sendJoinSignal();
            }
          },
        )
        .onBroadcast(
          event: 'host-ended',
          callback: (raw) {
            final payload = _unwrapBroadcast(raw);
            final reason = payload['reason']?.toString() ??
                'Instructor ended the live session.';
            fireSessionEnded(reason);
          },
        )
        .onPresenceSync((_) {
          if (hostStillPresent()) {
            _sawHostPresence = true;
            _hostLeaveGraceTimer?.cancel();
            _hostLeaveGraceTimer = null;
          }
        })
        .onPresenceLeave((payload) {
          final leftHost =
              payload.leftPresences.any((p) => p.payload['role'] == 'host');
          if (!leftHost && !_sawHostPresence) return;
          _hostLeaveGraceTimer?.cancel();
          _hostLeaveGraceTimer = Timer(const Duration(seconds: 2), () {
            if (!hostStillPresent()) {
              fireSessionEnded('Instructor disconnected from the live class.');
            }
          });
        })
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'live_workshops',
          callback: (payload) {
            final newRow = payload.newRecord;
            final updatedTitle =
                (newRow['title'] ?? '').toString().trim().toLowerCase();
            final updatedStatus =
                (newRow['status'] ?? '').toString().trim().toLowerCase();
            if (updatedTitle == roomKey.trim().toLowerCase() &&
                updatedStatus.isNotEmpty &&
                updatedStatus != 'live') {
              fireSessionEnded('The live class has ended.');
            }
          },
        )
        .onBroadcast(
          event: 'chat-message',
          callback: (raw) {
            final payload = _unwrapBroadcast(raw);
            if (onChatMessage != null) {
              onChatMessage(
                payload['sender']?.toString() ?? 'Host',
                payload['text']?.toString() ?? '',
                payload['isHost'] == true,
              );
            }
          },
        )
        .subscribe((status, [_]) {
      if (status == RealtimeSubscribeStatus.subscribed) {
        _onStatusChangedCb?.call('Joined workshop • Waiting for instructor stream...');
        sendJoinSignal();
        _joinRetryTimer?.cancel();
        _joinRetryTimer = Timer.periodic(const Duration(seconds: 6), (_) {
          if (isPeerConnected()) {
            _joinRetryTimer?.cancel();
            _joinRetryTimer = null;
            return;
          }
          sendJoinSignal();
        });
      }
    });

    _rtcChannel = channel;
  } catch (e) {
    _onStatusChangedCb?.call('Connection setup error: $e');
  }
}

Future<void> sendLiveRoomChat({
  required String roomKey,
  required String sender,
  required String text,
  required bool isHost,
}) async {
  try {
    await _rtcChannel?.sendBroadcastMessage(
      event: 'chat-message',
      payload: {
        'sender': sender,
        'text': text,
        'isHost': isHost,
      },
    );
  } catch (_) {}
}

void setStudentRemoteAudioMuted(bool muted) {
  _studentAudioMuted = muted;
  final video = _studentVideoEl;
  if (video != null) {
    video.muted = muted;
    video.volume = muted ? 0.0 : 1.0;
    if (!muted) {
      video.play();
    }
  }
}

Widget? buildStudentRemoteVideoWidget() {
  if (_studentRemoteStream == null) return null;
  _ensureStudentViewRegistered();
  return const HtmlElementView(viewType: _studentRemoteViewType);
}

Future<void> stopRtcSession() async {
  _joinRetryTimer?.cancel();
  _joinRetryTimer = null;
  _hostLeaveGraceTimer?.cancel();
  _hostLeaveGraceTimer = null;
  if (_beforeUnloadListener != null) {
    web.window.removeEventListener('beforeunload', _beforeUnloadListener);
    _beforeUnloadListener = null;
  }
  if (_pageHideListener != null) {
    web.window.removeEventListener('pagehide', _pageHideListener);
    _pageHideListener = null;
  }
  _onPeersChangedCb = null;
  _onStatusChangedCb = null;
  _onAutoplayMutedCb = null;
  _onSessionEndedCb = null;
  _activeStudentOfferId = null;
  _pendingHostCandidates.clear();
  _pendingStudentCandidates.clear();

  for (final session in _hostSessions.values) {
    try {
      session.pc.close();
    } catch (_) {}
  }
  _hostSessions.clear();

  try {
    _studentPeer?.close();
  } catch (_) {}
  _studentPeer = null;
  _studentRemoteStream = null;
  _studentVideoEl = null;

  final ch = _rtcChannel;
  _rtcChannel = null;
  if (ch != null) {
    try {
      await Supabase.instance.client.removeChannel(ch);
    } catch (_) {}
  }
}

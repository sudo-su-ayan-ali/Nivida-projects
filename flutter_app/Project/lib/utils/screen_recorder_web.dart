import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

class ScreenRecordingStartResult {
  final bool hasScreen;
  final bool hasCamera;

  const ScreenRecordingStartResult({
    this.hasScreen = false,
    this.hasCamera = false,
  });

  bool get anyActive => hasScreen || hasCamera;
}

const _screenViewType = 'vrlearners-screen-preview';
const _cameraViewType = 'vrlearners-camera-preview';

web.MediaStream? _screenStream;
web.MediaStream? _cameraStream;
web.MediaRecorder? _recorder;
web.AudioContext? _audioCtx;
web.AnalyserNode? _micAnalyser;
web.AnalyserNode? _sysAnalyser;
final List<web.Blob> _chunks = [];
web.HTMLVideoElement? _screenVideoEl;
web.HTMLVideoElement? _cameraVideoEl;
bool _viewsRegistered = false;
String? _lastMediaError;

String? get lastMediaError => _lastMediaError;

void _ensureViewsRegistered() {
  if (_viewsRegistered) return;
  _viewsRegistered = true;

  ui_web.platformViewRegistry.registerViewFactory(_screenViewType, (int id) {
    final video = web.document.createElement('video') as web.HTMLVideoElement
      ..autoplay = true
      ..muted = true
      ..playsInline = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'contain'
      ..style.backgroundColor = '#0b0f17';
    _screenVideoEl = video;
    if (_screenStream != null) {
      video.srcObject = _screenStream;
      video.play();
    }
    return video;
  });

  ui_web.platformViewRegistry.registerViewFactory(_cameraViewType, (int id) {
    final video = web.document.createElement('video') as web.HTMLVideoElement
      ..autoplay = true
      ..muted = true
      ..playsInline = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.backgroundColor = '#111827';
    _cameraVideoEl = video;
    if (_cameraStream != null) {
      video.srcObject = _cameraStream;
      video.play();
    }
    return video;
  });
}

void _startOrRestartRecorder() {
  final combinedTracks = <web.MediaStreamTrack>[];
  if (_screenStream != null) {
    combinedTracks.addAll(_screenStream!.getTracks().toDart);
  }
  if (_cameraStream != null) {
    combinedTracks.addAll(_cameraStream!.getTracks().toDart);
  }
  if (combinedTracks.isEmpty) return;

  _initAudioAnalysers();
  if (_recorder != null && _recorder!.state == 'recording') {
    return;
  }
  final combinedStream = web.MediaStream(combinedTracks.toJS);
  _chunks.clear();
  final recorder = web.MediaRecorder(combinedStream);
  recorder.ondataavailable = (web.BlobEvent event) {
    if (event.data.size > 0) {
      _chunks.add(event.data);
    }
  }.toJS;
  recorder.start(1000);
  _recorder = recorder;
}

bool hasLiveScreenTrack() {
  final screen = _screenStream;
  if (screen == null) return false;
  return screen.getVideoTracks().toDart.any((t) => t.readyState == 'live');
}

bool hasLiveAudioTrack() {
  final camHas = _cameraStream
          ?.getAudioTracks()
          .toDart
          .any((t) => t.readyState == 'live') ??
      false;
  if (camHas) return true;
  return _screenStream
          ?.getAudioTracks()
          .toDart
          .any((t) => t.readyState == 'live') ??
      false;
}

Future<bool> requestScreenShareStream() async {
  _ensureViewsRegistered();
  if (!web.window.isSecureContext) {
    _lastMediaError =
        'Screen share requires HTTPS (or localhost). Open the ngrok HTTPS URL.';
    return false;
  }
  try {
    try {
      _screenStream = await web.window.navigator.mediaDevices
          .getDisplayMedia(
            web.DisplayMediaStreamOptions(video: true.toJS, audio: true.toJS),
          )
          .toDart;
    } catch (_) {
      _screenStream = await web.window.navigator.mediaDevices
          .getDisplayMedia(
            web.DisplayMediaStreamOptions(video: true.toJS),
          )
          .toDart;
    }
    if (_screenVideoEl != null && _screenStream != null) {
      _screenVideoEl!.srcObject = _screenStream;
      _screenVideoEl!.play();
    }
    _startOrRestartRecorder();
    if (hasLiveScreenTrack()) {
      _lastMediaError = null;
      return true;
    }
    return false;
  } catch (e) {
    _lastMediaError = 'Screen share error: $e';
    return false;
  }
}

Future<bool> ensureMicCameraStream({bool requireVideo = false}) async {
  _ensureViewsRegistered();
  if (_cameraStream != null && _cameraStream!.getTracks().toDart.isNotEmpty) {
    return true;
  }
  if (!web.window.isSecureContext) {
    _lastMediaError =
        'Mic & camera require HTTPS (or localhost). Open the ngrok HTTPS URL.';
    return false;
  }
  try {
    _cameraStream = await web.window.navigator.mediaDevices
        .getUserMedia(
          web.MediaStreamConstraints(video: true.toJS, audio: true.toJS),
        )
        .toDart;
  } catch (e) {
    if (!requireVideo) {
      try {
        _cameraStream = await web.window.navigator.mediaDevices
            .getUserMedia(
              web.MediaStreamConstraints(video: false.toJS, audio: true.toJS),
            )
            .toDart;
      } catch (e2) {
        _cameraStream = null;
        _lastMediaError = 'Mic/camera error: $e2';
      }
    } else {
      _cameraStream = null;
      _lastMediaError = 'Camera error: $e';
    }
  }
  if (_cameraVideoEl != null && _cameraStream != null) {
    _cameraVideoEl!.srcObject = _cameraStream;
    _cameraVideoEl!.play();
  }
  _startOrRestartRecorder();
  if (_cameraStream != null) {
    _lastMediaError = null;
    return true;
  }
  return false;
}

/// Requests browser screen capture and teacher camera/microphone feed,
/// recording from session start until [stopScreenRecording] is called.
Future<ScreenRecordingStartResult> startScreenRecording() async {
  _ensureViewsRegistered();
  try {
    await requestScreenShareStream();
    await ensureMicCameraStream();

    return ScreenRecordingStartResult(
      hasScreen: hasLiveScreenTrack(),
      hasCamera: _cameraStream != null,
    );
  } catch (_) {
    return const ScreenRecordingStartResult();
  }
}

web.MediaStream? get activeScreenStream => _screenStream;
web.MediaStream? get activeCameraStream => _cameraStream;

Widget? buildScreenPreviewWidget() {
  if (_screenStream == null) return null;
  _ensureViewsRegistered();
  return const HtmlElementView(viewType: _screenViewType);
}

Widget? buildCameraPreviewWidget() {
  if (_cameraStream == null) return null;
  _ensureViewsRegistered();
  return const HtmlElementView(viewType: _cameraViewType);
}

void setMicMuted(bool muted) {
  final camera = _cameraStream;
  if (camera == null) return;
  for (final track in camera.getAudioTracks().toDart) {
    track.enabled = !muted;
  }
}

void setCameraOff(bool off) {
  final camera = _cameraStream;
  if (camera == null) return;
  for (final track in camera.getVideoTracks().toDart) {
    track.enabled = !off;
  }
}

void setRecordingPaused(bool paused) {
  final recorder = _recorder;
  if (recorder == null) return;
  try {
    if (paused && recorder.state == 'recording') {
      recorder.pause();
    } else if (!paused && recorder.state == 'paused') {
      recorder.resume();
    }
  } catch (_) {}
}

void setScreenShareEnabled(bool enabled) {
  final screen = _screenStream;
  if (screen == null) return;
  for (final track in screen.getVideoTracks().toDart) {
    track.enabled = enabled;
  }
}

void setSystemAudioMuted(bool muted) {
  final screen = _screenStream;
  if (screen == null) return;
  for (final track in screen.getAudioTracks().toDart) {
    track.enabled = !muted;
  }
}

void _initAudioAnalysers() {
  try {
    final ctx = web.AudioContext();
    _audioCtx = ctx;
    if (_cameraStream != null && _cameraStream!.getAudioTracks().toDart.isNotEmpty) {
      final analyser = ctx.createAnalyser()..fftSize = 64;
      final micOnly = web.MediaStream(_cameraStream!.getAudioTracks());
      ctx.createMediaStreamSource(micOnly).connect(analyser);
      _micAnalyser = analyser;
    }
    if (_screenStream != null && _screenStream!.getAudioTracks().toDart.isNotEmpty) {
      final analyser = ctx.createAnalyser()..fftSize = 64;
      final sysOnly = web.MediaStream(_screenStream!.getAudioTracks());
      ctx.createMediaStreamSource(sysOnly).connect(analyser);
      _sysAnalyser = analyser;
    }
  } catch (_) {}
}

double _readAnalyserLevel(web.AnalyserNode? analyser) {
  if (analyser == null) return 0.0;
  try {
    final data = JSUint8Array.withLength(analyser.frequencyBinCount);
    analyser.getByteFrequencyData(data);
    final list = data.toDart;
    if (list.isEmpty) return 0.0;
    var sum = 0;
    for (final v in list) {
      sum += v;
    }
    return (sum / (list.length * 180.0)).clamp(0.0, 1.0);
  } catch (_) {
    return 0.0;
  }
}

double getMicAudioLevel() => _readAnalyserLevel(_micAnalyser);

double getSystemAudioLevel() => _readAnalyserLevel(_sysAnalyser);

/// Stops recording, triggers automatic `.webm` download to the coordinator's
/// computer, and returns a blob URL if a recording was captured.
Future<String?> stopScreenRecording() async {
  final recorder = _recorder;
  final screen = _screenStream;
  final camera = _cameraStream;
  final audioCtx = _audioCtx;
  _recorder = null;
  _screenStream = null;
  _cameraStream = null;
  _audioCtx = null;
  _micAnalyser = null;
  _sysAnalyser = null;
  try {
    audioCtx?.close();
  } catch (_) {}

  if (recorder == null) return null;

  try {
    if (recorder.state != 'inactive') {
      recorder.stop();
    }
    for (final stream in [screen, camera]) {
      if (stream != null) {
        for (final track in stream.getTracks().toDart) {
          track.stop();
        }
      }
    }
    if (_chunks.isEmpty) return null;

    final blob = web.Blob(
      _chunks.toJS,
      web.BlobPropertyBag(type: 'video/webm'),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..download = 'vrlearners-live-session-${DateTime.now().millisecondsSinceEpoch}.webm';
    anchor.click();
    _chunks.clear();
    return url;
  } catch (_) {
    return null;
  }
}

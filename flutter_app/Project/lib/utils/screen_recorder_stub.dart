import 'package:flutter/widgets.dart';

class ScreenRecordingStartResult {
  final bool hasScreen;
  final bool hasCamera;

  const ScreenRecordingStartResult({
    this.hasScreen = false,
    this.hasCamera = false,
  });

  bool get anyActive => hasScreen || hasCamera;
}

String? get lastMediaError => null;

Future<ScreenRecordingStartResult> startScreenRecording() async =>
    const ScreenRecordingStartResult();

Future<bool> requestScreenShareStream() async => false;

bool hasLiveScreenTrack() => false;

bool hasLiveAudioTrack() => false;

Future<bool> ensureMicCameraStream({bool requireVideo = false}) async => false;

Future<String?> stopScreenRecording() async => null;

Widget? buildScreenPreviewWidget() => null;

Widget? buildCameraPreviewWidget() => null;

void setMicMuted(bool muted) {}

void setCameraOff(bool off) {}

void setRecordingPaused(bool paused) {}

void setScreenShareEnabled(bool enabled) {}

void setSystemAudioMuted(bool muted) {}

double getMicAudioLevel() => 0.0;

double getSystemAudioLevel() => 0.0;

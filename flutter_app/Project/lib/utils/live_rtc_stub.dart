import 'package:flutter/widgets.dart';

typedef LiveChatCallback = void Function(String sender, String text, bool isHost);

Future<void> startHostRtcBroadcast({
  required String roomKey,
  LiveChatCallback? onChatMessage,
  void Function(int connected, int total)? onPeersChanged,
}) async {}

Future<void> notifyHostStreamsReady({bool preferScreen = true}) async {}

Future<void> endHostRtcSession({
  String reason = 'Instructor ended the live session.',
}) async {}

Future<void> startStudentRtcViewer({
  required String roomKey,
  required String studentId,
  VoidCallback? onStreamReady,
  LiveChatCallback? onChatMessage,
  void Function(String status)? onStatusChanged,
  VoidCallback? onAutoplayMuted,
  void Function(String reason)? onSessionEnded,
}) async {}

Future<void> sendLiveRoomChat({
  required String roomKey,
  required String sender,
  required String text,
  required bool isHost,
}) async {}

void setStudentRemoteAudioMuted(bool muted) {}

Widget? buildStudentRemoteVideoWidget() => null;

Future<void> stopRtcSession() async {}

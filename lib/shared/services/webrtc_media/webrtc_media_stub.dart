import 'dart:async';
import 'package:flutter/material.dart';

class WebRtcMediaStatus {
  final bool hasVideoStream;
  final bool hasAudioStream;
  final bool hasScreenStream;
  final String cameraLabel;
  final String microphoneLabel;
  final String? errorMessage;

  const WebRtcMediaStatus({
    this.hasVideoStream = false,
    this.hasAudioStream = false,
    this.hasScreenStream = false,
    this.cameraLabel = 'Simulated HD Camera',
    this.microphoneLabel = 'Simulated Studio Microphone',
    this.errorMessage,
  });
}

class OrbitWebRtcController {
  final String viewId;
  final String screenViewId;

  OrbitWebRtcController({String? sessionKey})
      : viewId = 'orbit-cam-${sessionKey ?? DateTime.now().millisecondsSinceEpoch}',
        screenViewId = 'orbit-screen-${sessionKey ?? DateTime.now().millisecondsSinceEpoch}';

  Future<WebRtcMediaStatus> startLocalMedia({
    bool video = true,
    bool audio = true,
  }) async {
    return const WebRtcMediaStatus();
  }

  void setCameraEnabled(bool enabled) {}

  void setMicrophoneEnabled(bool enabled) {}

  void setMicLoopback(bool enabled) {}

  double sampleMicrophoneLevel() => 0.0;

  Future<bool> startScreenShare({VoidCallback? onStopped}) async => true;

  void stopScreenShare() {}

  Widget buildLocalVideoView({bool mirror = true}) {
    return const SizedBox.shrink();
  }

  Widget buildScreenShareView() {
    return const SizedBox.shrink();
  }

  void dispose() {}
}

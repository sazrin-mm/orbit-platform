// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;
import 'dart:js' as js;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;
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
    this.cameraLabel = 'Browser Camera',
    this.microphoneLabel = 'Browser Microphone',
    this.errorMessage,
  });
}

class OrbitWebRtcController {
  static int _instanceCounter = 0;

  final String viewId;
  final String screenViewId;

  late final html.VideoElement _videoElement;
  late final html.VideoElement _screenVideoElement;

  html.MediaStream? _localStream;
  html.MediaStream? _screenStream;

  js.JsObject? _audioContext;
  js.JsObject? _analyserNode;
  Uint8List? _freqData;
  bool _disposed = false;

  OrbitWebRtcController({String? sessionKey})
      : viewId = 'orbit-cam-${sessionKey ?? ''}-${++_instanceCounter}-${DateTime.now().millisecondsSinceEpoch}',
        screenViewId = 'orbit-screen-${sessionKey ?? ''}-$_instanceCounter-${DateTime.now().millisecondsSinceEpoch}' {
    _videoElement = html.VideoElement()
      ..autoplay = true
      ..muted = true
      ..controls = false
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.borderRadius = '12px'
      ..style.backgroundColor = '#0F172A'
      ..style.transform = 'scaleX(-1)';
    _videoElement.setAttribute('playsinline', 'true');
    _videoElement.setAttribute('webkit-playsinline', 'true');

    _screenVideoElement = html.VideoElement()
      ..autoplay = true
      ..muted = true
      ..controls = false
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'contain'
      ..style.borderRadius = '10px'
      ..style.backgroundColor = '#020617';
    _screenVideoElement.setAttribute('playsinline', 'true');

    ui_web.platformViewRegistry.registerViewFactory(
      viewId,
      (int id) => _videoElement,
    );

    ui_web.platformViewRegistry.registerViewFactory(
      screenViewId,
      (int id) => _screenVideoElement,
    );
  }

  Future<WebRtcMediaStatus> startLocalMedia({
    bool video = true,
    bool audio = true,
  }) async {
    if (_disposed) return const WebRtcMediaStatus();

    final mediaDevices = html.window.navigator.mediaDevices;
    if (mediaDevices == null) {
      return const WebRtcMediaStatus(
        errorMessage: 'Browser mediaDevices API is unavailable in this context.',
      );
    }

    html.MediaStream? stream;
    String? errorMsg;

    // 1. Try combined video + audio first
    try {
      stream = await mediaDevices.getUserMedia({
        'video': video
            ? {
                'width': {'ideal': 1280},
                'height': {'ideal': 720},
                'facingMode': 'user',
              }
            : false,
        'audio': audio
            ? {
                'echoCancellation': true,
                'noiseSuppression': true,
                'autoGainControl': true,
              }
            : false,
      });
    } catch (e) {
      // 2. Fallback: try video only if audio failed, or audio only if video failed
      if (video) {
        try {
          stream = await mediaDevices.getUserMedia({'video': true, 'audio': false});
        } catch (_) {}
      }
      if (stream == null && audio) {
        try {
          stream = await mediaDevices.getUserMedia({'video': false, 'audio': true});
        } catch (err) {
          errorMsg = err.toString();
        }
      } else if (stream == null) {
        errorMsg = e.toString();
      }
    }

    if (stream == null || _disposed) {
      return WebRtcMediaStatus(
        hasVideoStream: false,
        hasAudioStream: false,
        errorMessage: errorMsg ?? 'Camera / Microphone permission denied or no hardware device found.',
      );
    }

    _stopStream(_localStream);
    _localStream = stream;

    final videoTracks = stream.getVideoTracks();
    final audioTracks = stream.getAudioTracks();

    if (videoTracks.isNotEmpty) {
      _videoElement.srcObject = stream;
      try {
        await _videoElement.play();
      } catch (_) {}
    }

    if (audioTracks.isNotEmpty) {
      _setupAudioAnalyser(stream);
    }

    final camLabel = videoTracks.isNotEmpty && (videoTracks.first.label?.isNotEmpty ?? false)
        ? videoTracks.first.label!
        : (videoTracks.isNotEmpty ? 'HD Web Camera (Connected)' : 'No Camera Detected');
    final micLabel = audioTracks.isNotEmpty && (audioTracks.first.label?.isNotEmpty ?? false)
        ? audioTracks.first.label!
        : (audioTracks.isNotEmpty ? 'Digital Microphone (Connected)' : 'No Microphone Detected');

    return WebRtcMediaStatus(
      hasVideoStream: videoTracks.isNotEmpty,
      hasAudioStream: audioTracks.isNotEmpty,
      hasScreenStream: _screenStream != null,
      cameraLabel: camLabel,
      microphoneLabel: micLabel,
    );
  }

  void _setupAudioAnalyser(html.MediaStream stream) {
    try {
      _closeAudioAnalyser();
      final audioCtxCtor = js.context['AudioContext'] ?? js.context['webkitAudioContext'];
      if (audioCtxCtor == null) return;

      final ctx = js.JsObject(audioCtxCtor as js.JsFunction, const []);
      final source = ctx.callMethod('createMediaStreamSource', [stream]) as js.JsObject;
      final analyser = ctx.callMethod('createAnalyser', const []) as js.JsObject;
      analyser['fftSize'] = 256;
      analyser['smoothingTimeConstant'] = 0.65;
      source.callMethod('connect', [analyser]);

      final binCount = (analyser['frequencyBinCount'] as num?)?.toInt() ?? 128;
      _audioContext = ctx;
      _analyserNode = analyser;
      _freqData = Uint8List(binCount);
    } catch (_) {}
  }

  void _closeAudioAnalyser() {
    if (_audioContext != null) {
      try {
        _audioContext!.callMethod('close', const []);
      } catch (_) {}
      _audioContext = null;
      _analyserNode = null;
      _freqData = null;
    }
  }

  void setCameraEnabled(bool enabled) {
    final stream = _localStream;
    if (stream == null) return;
    for (final track in stream.getVideoTracks()) {
      track.enabled = enabled;
    }
    if (enabled) {
      try {
        _videoElement.play();
      } catch (_) {}
    }
  }

  void setMicrophoneEnabled(bool enabled) {
    final stream = _localStream;
    if (stream == null) return;
    for (final track in stream.getAudioTracks()) {
      track.enabled = enabled;
    }
    if (enabled && _audioContext != null) {
      try {
        final state = _audioContext!['state']?.toString();
        if (state == 'suspended') {
          _audioContext!.callMethod('resume', const []);
        }
      } catch (_) {}
    }
  }

  void setMicLoopback(bool enabled) {
    _videoElement.muted = !enabled;
  }

  double sampleMicrophoneLevel() {
    final stream = _localStream;
    if (stream == null) return 0.0;
    final audioTracks = stream.getAudioTracks();
    if (audioTracks.isEmpty || !(audioTracks.first.enabled ?? false)) {
      return 0.0;
    }
    final analyser = _analyserNode;
    final data = _freqData;
    if (analyser == null || data == null) return 0.0;

    try {
      final state = _audioContext?['state']?.toString();
      if (state == 'suspended') {
        _audioContext?.callMethod('resume', const []);
      }
      analyser.callMethod('getByteFrequencyData', [data]);
      double sum = 0;
      final limit = math.min(data.length, 48);
      for (int i = 0; i < limit; i++) {
        sum += data[i];
      }
      final avg = sum / limit;
      return (avg / 140.0).clamp(0.0, 1.0);
    } catch (_) {
      return 0.0;
    }
  }

  Future<bool> startScreenShare({VoidCallback? onStopped}) async {
    final mediaDevices = html.window.navigator.mediaDevices;
    if (mediaDevices == null) return false;
    try {
      final dynamic dynDevices = mediaDevices;
      final html.MediaStream stream = await dynDevices.getDisplayMedia({
        'video': true,
        'audio': false,
      });
      if (_disposed) {
        _stopStream(stream);
        return false;
      }
      _stopStream(_screenStream);
      _screenStream = stream;
      _screenVideoElement.srcObject = stream;
      try {
        await _screenVideoElement.play();
      } catch (_) {}

      final tracks = stream.getVideoTracks();
      if (tracks.isNotEmpty) {
        tracks.first.onEnded.first.then((_) {
          stopScreenShare();
          onStopped?.call();
        });
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  void stopScreenShare() {
    _stopStream(_screenStream);
    _screenStream = null;
    _screenVideoElement.srcObject = null;
  }

  Widget buildLocalVideoView({bool mirror = true}) {
    _videoElement.style.transform = mirror ? 'scaleX(-1)' : 'none';
    return HtmlElementView(viewType: viewId);
  }

  Widget buildScreenShareView() {
    return HtmlElementView(viewType: screenViewId);
  }

  void _stopStream(html.MediaStream? stream) {
    if (stream == null) return;
    try {
      for (final track in stream.getTracks()) {
        track.stop();
      }
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    _closeAudioAnalyser();
    _stopStream(_localStream);
    _stopStream(_screenStream);
    _localStream = null;
    _screenStream = null;
    _videoElement.srcObject = null;
    _screenVideoElement.srcObject = null;
  }
}

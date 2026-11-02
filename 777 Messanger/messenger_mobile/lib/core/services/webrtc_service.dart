import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class WebRtcService {
  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;

  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  bool isMuted = false;
  bool isCameraOff = false;
  bool isScreenSharing = false;

  Function(RTCIceCandidate candidate)? onIceCandidate;
  Function(MediaStream stream)? onRemoteStreamAdded;

  Future<void> initRenderers() async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();
  }

  Future<void> startLocalStream({bool isVideo = true}) async {
    final Map<String, dynamic> mediaConstraints = {
      'audio': true,
      'video': isVideo
          ? {
              'mandatory': {
                'minWidth': '640',
                'minHeight': '480',
                'minFrameRate': '30',
              },
              'facingMode': 'user',
              'optional': [],
            }
          : false,
    };

    try {
      _localStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
      localRenderer.srcObject = _localStream;
    } catch (e) {
      if (kDebugMode) print('[WebRtcService] getUserMedia error: $e');
    }
  }

  Future<RTCPeerConnection> createPeerConnectionInstance() async {
    final Map<String, dynamic> configuration = {
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
        {'urls': 'stun:stun1.l.google.com:19302'},
        {'urls': 'stun:stun2.l.google.com:19302'},
      ],
      'sdpSemantics': 'unified-plan',
    };

    final pc = await createPeerConnection(configuration);
    _peerConnection = pc;

    if (_localStream != null) {
      for (final track in _localStream!.getTracks()) {
        await pc.addTrack(track, _localStream!);
      }
    }

    pc.onIceCandidate = (candidate) {
      if (onIceCandidate != null) {
        onIceCandidate!(candidate);
      }
    };

    pc.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams[0];
        remoteRenderer.srcObject = _remoteStream;
        if (onRemoteStreamAdded != null) {
          onRemoteStreamAdded!(_remoteStream!);
        }
      }
    };

    return pc;
  }

  Future<RTCSessionDescription> createOffer({bool isVideo = true}) async {
    final pc = _peerConnection ?? await createPeerConnectionInstance();
    final offer = await pc.createOffer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': isVideo,
    });
    await pc.setLocalDescription(offer);
    return offer;
  }

  Future<RTCSessionDescription> createAnswer(RTCSessionDescription offer, {bool isVideo = true}) async {
    final pc = _peerConnection ?? await createPeerConnectionInstance();
    await pc.setRemoteDescription(offer);
    final answer = await pc.createAnswer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': isVideo,
    });
    await pc.setLocalDescription(answer);
    return answer;
  }

  Future<void> setRemoteDescription(RTCSessionDescription sdp) async {
    await _peerConnection?.setRemoteDescription(sdp);
  }

  Future<void> addCandidate(RTCIceCandidate candidate) async {
    await _peerConnection?.addCandidate(candidate);
  }

  void toggleMute() {
    if (_localStream != null) {
      final audioTracks = _localStream!.getAudioTracks();
      if (audioTracks.isNotEmpty) {
        isMuted = !isMuted;
        audioTracks[0].enabled = !isMuted;
      }
    }
  }

  void toggleCamera() {
    if (_localStream != null) {
      final videoTracks = _localStream!.getVideoTracks();
      if (videoTracks.isNotEmpty) {
        isCameraOff = !isCameraOff;
        videoTracks[0].enabled = !isCameraOff;
      }
    }
  }

  void switchCamera() {
    if (_localStream != null) {
      final videoTracks = _localStream!.getVideoTracks();
      if (videoTracks.isNotEmpty) {
        Helper.switchCamera(videoTracks[0]);
      }
    }
  }

  Future<void> toggleScreenShare() async {
    try {
      if (!isScreenSharing) {
        final screenStream = await navigator.mediaDevices.getDisplayMedia({
          'video': true,
          'audio': false,
        });

        final screenTrack = screenStream.getVideoTracks().first;
        if (_peerConnection != null) {
          final senders = await _peerConnection!.getSenders();
          for (final sender in senders) {
            if (sender.track?.kind == 'video') {
              await sender.replaceTrack(screenTrack);
            }
          }
        }
        localRenderer.srcObject = screenStream;
        isScreenSharing = true;
      } else {
        // Revert to camera
        if (_localStream != null) {
          final camTrack = _localStream!.getVideoTracks().first;
          if (_peerConnection != null) {
            final senders = await _peerConnection!.getSenders();
            for (final sender in senders) {
              if (sender.track?.kind == 'video') {
                await sender.replaceTrack(camTrack);
              }
            }
          }
          localRenderer.srcObject = _localStream;
        }
        isScreenSharing = false;
      }
    } catch (e) {
      if (kDebugMode) print('[WebRtcService] toggleScreenShare error: $e');
    }
  }

  Future<void> dispose() async {
    _localStream?.getTracks().forEach((track) => track.stop());
    await _localStream?.dispose();
    await _remoteStream?.dispose();
    await _peerConnection?.close();
    _peerConnection = null;
    localRenderer.srcObject = null;
    remoteRenderer.srcObject = null;
    await localRenderer.dispose();
    await remoteRenderer.dispose();
  }
}


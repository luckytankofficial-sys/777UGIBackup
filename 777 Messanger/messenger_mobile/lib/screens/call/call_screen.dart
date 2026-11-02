import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/call_provider.dart';

class CallScreen extends ConsumerWidget {
  const CallScreen({super.key});

  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final callState = ref.watch(callProvider);
    final callNotifier = ref.read(callProvider.notifier);
    final session = callState.currentSession;
    final myId = ref.watch(authProvider).agent?.id ?? '';

    if (session == null && !callState.isInCall) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Navigator.canPop(context)) Navigator.pop(context);
      });
      return const SizedBox.shrink();
    }

    final isCaller = session?.isCaller(myId) ?? true;
    final otherPartyName = isCaller
        ? ((session?.receiverName.isNotEmpty == true && session!.receiverName != 'Partner')
            ? session.receiverName
            : 'Partner Agent')
        : ((session?.callerName.isNotEmpty == true && session!.callerName != 'Agent')
            ? session.callerName
            : 'Partner Agent');
    final isVideo = session?.callType != 'audio';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          callNotifier.endCall();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              // 1. Remote Video / Background Avatar
              Positioned.fill(
                child: isVideo && !callState.isIncoming
                    ? RTCVideoView(
                        callNotifier.webrtc.remoteRenderer,
                        objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                      )
                    : Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0xFF0F172A),
                              Colors.black,
                              AppTheme.primaryDark.withValues(alpha: 0.3),
                            ],
                          ),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppTheme.primaryColor, width: 2),
                                ),
                                child: Center(
                                  child: Text(
                                    otherPartyName.isNotEmpty ? otherPartyName[0].toUpperCase() : '7',
                                    style: const TextStyle(
                                      fontSize: 48,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                otherPartyName,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                callState.statusText,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: callState.statusText == 'Connected'
                                      ? AppTheme.primaryLight
                                      : Colors.white70,
                                ),
                              ),
                              if (callState.callDurationSeconds > 0) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white10,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    _formatDuration(callState.callDurationSeconds),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
              ),

              // 2. Picture-in-Picture Local Video (If Video Call)
              if (isVideo && !callState.isIncoming && !callState.isCameraOff)
                Positioned(
                  top: 20,
                  right: 20,
                  width: 110,
                  height: 160,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: AppTheme.primaryColor, width: 2),
                        borderRadius: BorderRadius.circular(14),
                        color: Colors.black,
                      ),
                      child: RTCVideoView(
                        callNotifier.webrtc.localRenderer,
                        mirror: true,
                        objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                      ),
                    ),
                  ),
                ),

              // 3. Top Call Info Header (Overlay on video)
              if (isVideo && !callState.isIncoming)
                Positioned(
                  top: 20,
                  left: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          otherPartyName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          callState.callDurationSeconds > 0
                              ? _formatDuration(callState.callDurationSeconds)
                              : callState.statusText,
                          style: const TextStyle(color: AppTheme.primaryLight, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),

              // 4. Bottom Call Controls
              Positioned(
                left: 0,
                right: 0,
                bottom: 30,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: callState.isIncoming
                      ? _buildIncomingControls(callNotifier)
                      : _buildActiveControls(callState, callNotifier, isVideo),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIncomingControls(CallNotifier notifier) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Decline Call
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingActionButton(
              heroTag: 'decline_btn',
              onPressed: () => notifier.rejectCall(),
              backgroundColor: Colors.redAccent,
              child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 8),
            const Text('Decline', style: TextStyle(color: Colors.white70, fontSize: 13)),
          ],
        ),
        // Accept Call
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingActionButton(
              heroTag: 'accept_btn',
              onPressed: () => notifier.acceptCall(),
              backgroundColor: AppTheme.primaryColor,
              child: const Icon(Icons.call_rounded, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 8),
            const Text('Accept', style: TextStyle(color: Colors.white70, fontSize: 13)),
          ],
        ),
      ],
    );
  }

  Widget _buildActiveControls(CallUiState state, CallNotifier notifier, bool isVideo) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white12),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Mute Button
          IconButton(
            icon: Icon(
              state.isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
              color: state.isMuted ? Colors.redAccent : Colors.white,
              size: 26,
            ),
            onPressed: () => notifier.toggleMute(),
          ),

          // Camera On/Off (if video)
          if (isVideo)
            IconButton(
              icon: Icon(
                state.isCameraOff ? Icons.videocam_off_rounded : Icons.videocam_rounded,
                color: state.isCameraOff ? Colors.redAccent : Colors.white,
                size: 26,
              ),
              onPressed: () => notifier.toggleCamera(),
            ),

          // Switch Front/Back Camera (if video)
          if (isVideo)
            IconButton(
              icon: const Icon(Icons.flip_camera_ios_rounded, color: Colors.white, size: 24),
              onPressed: () => notifier.switchCamera(),
            ),

          // Screen Share Button
          IconButton(
            icon: Icon(
              Icons.screen_share_rounded,
              color: state.isScreenSharing ? AppTheme.primaryColor : Colors.white,
              size: 26,
            ),
            onPressed: () => notifier.toggleScreenShare(),
          ),

          // End Call Button
          Container(
            decoration: const BoxDecoration(
              color: Colors.redAccent,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.call_end_rounded, color: Colors.white, size: 26),
              onPressed: () => notifier.endCall(),
            ),
          ),
        ],
      ),
    );
  }
}

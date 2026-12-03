import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../shared/services/webrtc_media/webrtc_media.dart';
import '../../../../shared/services/window_launcher/window_launcher.dart';

class SupervisionCallParticipant {
  final String name;
  final String roleBadge;
  final Color roleColor;
  final bool isSelf;
  final bool isSpeaking;

  const SupervisionCallParticipant({
    required this.name,
    required this.roleBadge,
    required this.roleColor,
    this.isSelf = false,
    this.isSpeaking = false,
  });
}

/// Interactive in-app Video Call / Online Meeting modal with built-in
/// MUNIRA AI Notetaker for Progression and Decision Recording, plus
/// Minimize, Maximize/Restore, Free Drag/Resize, and Multi-Screen Pop-Out window support:
/// 1. Private Supervision Channel (Main Supervisor + Co-Supervisor + Specific Supervisee)
/// 2. Main Supervisor & All Supervisees Group Channel (Main Supervisor + All Supervisees only; Co-Supervisors excluded)
class SupervisionVideoCallModal extends StatefulWidget {
  final String roomTitle;
  final String roomSubtitle;
  final String meetingCode;
  final bool isGroupCall;
  final List<SupervisionCallParticipant> participants;
  final String activeUserName;
  final String activeUserRole;
  final void Function(String message)? onLogMeetingMessage;
  final bool isStandaloneWindow;
  final VoidCallback? onCloseStandalone;

  const SupervisionVideoCallModal({
    super.key,
    required this.roomTitle,
    required this.roomSubtitle,
    required this.meetingCode,
    required this.isGroupCall,
    required this.participants,
    required this.activeUserName,
    required this.activeUserRole,
    this.onLogMeetingMessage,
    this.isStandaloneWindow = false,
    this.onCloseStandalone,
  });

  static Future<void> showPrivateSupervisionCall(
    BuildContext context, {
    required String candidateName,
    required String candidateId,
    required String mainSupervisorName,
    required String coSupervisorName,
    required String activeUserName,
    required String activeUserRole,
    void Function(String message)? onLogMeetingMessage,
  }) {
    final sanitizedCode = candidateId.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final shortCode = sanitizedCode.length > 6 ? sanitizedCode.substring(sanitizedCode.length - 6) : sanitizedCode;
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SupervisionVideoCallModal(
        roomTitle: 'Private Supervision Video Meeting — $candidateName',
        roomSubtitle: 'Private Supervision Channel • Main Supervisor, Co-Supervisor & Supervisee • AI Notetaker Active',
        meetingCode: 'meet.google.com/orb-sup-$shortCode',
        isGroupCall: false,
        activeUserName: activeUserName,
        activeUserRole: activeUserRole,
        onLogMeetingMessage: onLogMeetingMessage,
        participants: [
          SupervisionCallParticipant(
            name: mainSupervisorName,
            roleBadge: 'Main Supervisor',
            roleColor: const Color(0xFF2563EB),
            isSelf: activeUserName.toLowerCase().contains(mainSupervisorName.toLowerCase().split(' ').last),
            isSpeaking: true,
          ),
          SupervisionCallParticipant(
            name: coSupervisorName,
            roleBadge: 'Co-Supervisor',
            roleColor: const Color(0xFF7C3AED),
            isSelf: activeUserName.toLowerCase().contains(coSupervisorName.toLowerCase().split(' ').last),
          ),
          SupervisionCallParticipant(
            name: candidateName,
            roleBadge: 'Supervisee ($candidateId)',
            roleColor: const Color(0xFF059669),
            isSelf: activeUserName.toLowerCase().contains(candidateName.toLowerCase().split(' ').first),
          ),
        ],
      ),
    );
  }

  static Future<void> showGroupSupervisionCall(
    BuildContext context, {
    required String supervisorName,
    List<String> coSupervisors = const [],
    required List<String> superviseeNames,
    required String activeUserName,
    required String activeUserRole,
    void Function(String message)? onLogMeetingMessage,
  }) {
    // Group Call is strictly for Main Supervisor + All Supervisees under their supervision
    final participants = <SupervisionCallParticipant>[
      SupervisionCallParticipant(
        name: supervisorName,
        roleBadge: 'Main Supervisor (Host)',
        roleColor: const Color(0xFF2563EB),
        isSelf: activeUserName.toLowerCase() == supervisorName.toLowerCase(),
        isSpeaking: true,
      ),
      ...superviseeNames.map(
        (cand) => SupervisionCallParticipant(
          name: cand,
          roleBadge: 'Supervisee',
          roleColor: const Color(0xFF059669),
          isSelf: activeUserName.toLowerCase() == cand.toLowerCase(),
        ),
      ),
    ];

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SupervisionVideoCallModal(
        roomTitle: '$supervisorName — All Supervisees Group Online Meeting',
        roomSubtitle:
            'Main Supervisor & ${superviseeNames.length} Supervisees Cohort Room • AI Notetaker Active',
        meetingCode: 'meet.google.com/orb-cohort-group',
        isGroupCall: true,
        activeUserName: activeUserName,
        activeUserRole: activeUserRole,
        onLogMeetingMessage: onLogMeetingMessage,
        participants: participants,
      ),
    );
  }

  @override
  State<SupervisionVideoCallModal> createState() => _SupervisionVideoCallModalState();
}

class _SupervisionVideoCallModalState extends State<SupervisionVideoCallModal> {
  bool _micEnabled = true;
  bool _cameraEnabled = true;
  bool _mirrorCamera = true;
  bool _micLoopback = false;
  bool _screenSharing = false;
  bool _isRecording = false;
  bool _handRaised = false;
  bool _aiNotetakerActive = true;
  bool _showSidePanel = true;
  int _sidePanelTab = 0; // 0: AI Notetaker (Progression & Decisions), 1: In-Call Chat
  int _elapsedSeconds = 0;
  Timer? _timer;
  Timer? _audioMeterTimer;

  late final OrbitWebRtcController _mediaController;
  WebRtcMediaStatus _mediaStatus = const WebRtcMediaStatus();
  double _micLevel = 0.0;
  bool _isConnectingMedia = true;

  // Window state: Minimize, Maximize/Restore, Free Drag & Resize
  bool _isMinimised = false;
  bool _isMaximised = false;
  Offset _dragOffset = Offset.zero;
  Offset _miniDragOffset = Offset.zero;
  double _customWidth = 1180;
  double _customHeight = 750;

  final TextEditingController _chatCtrl = TextEditingController();
  final TextEditingController _progressionNoteCtrl = TextEditingController();
  final TextEditingController _decisionNoteCtrl = TextEditingController();

  late final List<Map<String, String>> _inCallMessages;
  late final List<String> _aiProgressionNotes;
  late final List<String> _aiDecisionNotes;

  @override
  void initState() {
    super.initState();
    _mediaController = OrbitWebRtcController(sessionKey: widget.meetingCode);
    _initHardwareMedia();

    _inCallMessages = [
      {
        'sender': widget.participants.first.name,
        'role': widget.participants.first.roleBadge,
        'time': '00:01',
        'text': widget.isGroupCall
            ? 'Welcome everyone to our Group Supervision Online Meeting. MUNIRA AI Notetaker is active to record progression and decisions.'
            : 'Welcome to our Private Supervision Video Call. MUNIRA AI Notetaker is active to record candidate progression and supervisory decisions.',
      },
      if (widget.participants.length > 1)
        {
          'sender': widget.participants.last.name,
          'role': widget.participants.last.roleBadge,
          'time': '00:05',
          'text': 'Audio and video connected clearly. Ready to review our research progression and confirm next milestone decisions.',
        },
    ];

    if (widget.isGroupCall) {
      _aiProgressionNotes = [
        'Cohort milestone check-in completed across ${widget.participants.length - 1} active doctoral supervisees.',
        'Reviewed APA 7th edition formatting standards and Chapter 2–3 methodological alignment across supervisees.',
      ];
      _aiDecisionNotes = [
        'All supervisees to upload updated PGR03 bi-annual progress logs into ORBIT prior to monthly review cutoff.',
        'Next Main Supervisor & All Supervisees group methodology clinic scheduled in 2 weeks.',
      ];
    } else {
      final candidateLabel = widget.participants.last.name;
      _aiProgressionNotes = [
        '$candidateLabel presented current manuscript progress (Chapters 1–3 alignment and empirical instrument readiness).',
        'Main Supervisor & Co-Supervisor verified literature synthesis and theoretical framework operationalization.',
      ];
      _aiDecisionNotes = [
        'Approved progression to next draft milestone; candidate to incorporate Co-Supervisor feedback on sampling matrix.',
        'Target submission date for revised chapter draft confirmed within 14 days via Private Supervision Channel.',
      ];
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsedSeconds++);
      }
    });

    _audioMeterTimer = Timer.periodic(const Duration(milliseconds: 120), (t) {
      if (!mounted) return;
      if (!_micEnabled) {
        if (_micLevel != 0.0) {
          setState(() => _micLevel = 0.0);
        }
        return;
      }
      final hwLevel = _mediaController.sampleMicrophoneLevel();
      if (_mediaStatus.hasAudioStream) {
        setState(() => _micLevel = hwLevel);
      } else {
        // Simulated active voice wave when mic is unmuted on systems without hardware mic input
        final wave = (0.28 + 0.24 * math.sin(t.tick * 0.45) + 0.12 * math.cos(t.tick * 0.9)).clamp(0.08, 0.85);
        setState(() => _micLevel = wave);
      }
    });
  }

  Future<void> _initHardwareMedia() async {
    setState(() => _isConnectingMedia = true);
    final status = await _mediaController.startLocalMedia(
      video: _cameraEnabled,
      audio: _micEnabled,
    );
    if (!mounted) return;
    setState(() {
      _mediaStatus = status;
      _isConnectingMedia = false;
    });
    _mediaController.setCameraEnabled(_cameraEnabled);
    _mediaController.setMicrophoneEnabled(_micEnabled);
  }

  Future<void> _toggleMicrophone() async {
    final next = !_micEnabled;
    setState(() {
      _micEnabled = next;
      if (!next) {
        _micLevel = 0.0;
        _micLoopback = false;
        _mediaController.setMicLoopback(false);
      }
    });
    _mediaController.setMicrophoneEnabled(next);
    if (next && !_mediaStatus.hasAudioStream) {
      await _initHardwareMedia();
    }
  }

  Future<void> _toggleCamera() async {
    final next = !_cameraEnabled;
    setState(() => _cameraEnabled = next);
    _mediaController.setCameraEnabled(next);
    if (next && !_mediaStatus.hasVideoStream) {
      await _initHardwareMedia();
    }
  }

  Future<void> _toggleScreenShare() async {
    if (_screenSharing) {
      _mediaController.stopScreenShare();
      setState(() => _screenSharing = false);
      return;
    }
    final started = await _mediaController.startScreenShare(
      onStopped: () {
        if (mounted) {
          setState(() => _screenSharing = false);
        }
      },
    );
    if (!mounted) return;
    setState(() => _screenSharing = true);
    if (!started) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: OrbitColors.primary,
          content: Text('Sharing ORBIT Research Proposal / Thesis Draft Workspace View.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioMeterTimer?.cancel();
    _mediaController.dispose();
    _chatCtrl.dispose();
    _progressionNoteCtrl.dispose();
    _decisionNoteCtrl.dispose();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _initialsFor(String name) {
    final cleaned = name
        .replaceAll(RegExp(r'(Prof\.|Assoc\.|Dr\.|Ts\.|Ir\.)', caseSensitive: false), '')
        .trim();
    final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'OR';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  String _buildAiSummaryLogText() {
    final progText = _aiProgressionNotes.asMap().entries.map((e) => '${e.key + 1}. ${e.value}').join(' | ');
    final decText = _aiDecisionNotes.asMap().entries.map((e) => '${e.key + 1}. ${e.value}').join(' | ');
    return '✨ [MUNIRA AI Meeting Notetaker — ${_formatDuration(_elapsedSeconds)} Call Summary]\n'
        '• PROGRESSION RECORDED: $progText\n'
        '• DECISIONS & NEXT ACTIONS: $decText';
  }

  void _sendInCallMessage() {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _inCallMessages.add({
        'sender': widget.activeUserName,
        'role': widget.activeUserRole,
        'time': _formatDuration(_elapsedSeconds),
        'text': text,
      });
      _chatCtrl.clear();
    });
    widget.onLogMeetingMessage?.call('[Video Meeting Chat] $text');
  }

  void _addProgressionItem() {
    final text = _progressionNoteCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _aiProgressionNotes.add(text);
      _progressionNoteCtrl.clear();
    });
  }

  void _addDecisionItem() {
    final text = _decisionNoteCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _aiDecisionNotes.add(text);
      _decisionNoteCtrl.clear();
    });
  }

  void _endCallAndClose() {
    if (_aiNotetakerActive) {
      widget.onLogMeetingMessage?.call(_buildAiSummaryLogText());
    } else {
      widget.onLogMeetingMessage?.call(
        'Completed online video supervision meeting (${_formatDuration(_elapsedSeconds)}) via ${widget.meetingCode}.',
      );
    }
    if (widget.isStandaloneWindow) {
      widget.onCloseStandalone?.call();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _popOutToMultiScreenWindow() {
    final encodedParticipants = widget.participants
        .map((p) => '${Uri.encodeComponent(p.name)}|${Uri.encodeComponent(p.roleBadge)}|${p.isSelf ? "1" : "0"}')
        .join(';');
    final query = Uri(
      queryParameters: {
        'title': widget.roomTitle,
        'subtitle': widget.roomSubtitle,
        'code': widget.meetingCode,
        'group': widget.isGroupCall ? '1' : '0',
        'user': widget.activeUserName,
        'role': widget.activeUserRole,
        'participants': encodedParticipants,
      },
    ).query;
    final launched = launchWebWindow(
      'video_call?$query',
      'orbit_video_call_window',
      'width=1240,height=820,left=80,top=60,resizable=yes,scrollbars=yes',
    );
    if (launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: OrbitColors.success,
          content: Text(
            'Popped out Video Meeting into a separate browser window — you can now drag it onto your second screen/monitor.',
          ),
        ),
      );
      setState(() => _isMinimised = true);
    }
  }

  Widget _buildWindowControlIcon({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color iconColor = const Color(0xFFCBD5E1),
    Color hoverBg = const Color(0xFF334155),
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          hoverColor: hoverBg,
          child: Container(
            width: 30,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Icon(icon, size: 15, color: iconColor),
          ),
        ),
      ),
    );
  }

  Widget _buildMinimisedFloatingBar() {
    return Stack(
      children: [
        Positioned(
          right: (24 - _miniDragOffset.dx).clamp(8.0, 1200.0),
          bottom: (24 - _miniDragOffset.dy).clamp(8.0, 800.0),
          child: GestureDetector(
            onPanUpdate: (details) {
              setState(() {
                _miniDragOffset += details.delta;
              });
            },
            child: Material(
              color: Colors.transparent,
              elevation: 18,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 480,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF3B82F6), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.videocam_rounded, color: Color(0xFF34D399), size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.roomTitle,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Text(
                                'LIVE • ${_formatDuration(_elapsedSeconds)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF6EE7B7),
                                ),
                              ),
                              if (_aiNotetakerActive) ...[
                                const SizedBox(width: 8),
                                const Icon(Icons.auto_awesome_rounded, size: 11, color: Color(0xFFA78BFA)),
                                const SizedBox(width: 3),
                                const Flexible(
                                  child: Text(
                                    'AI Notetaker Recording (Drag to move)',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFDDD6FE),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _toggleMicrophone,
                      tooltip: _micEnabled ? 'Mute Microphone' : 'Unmute Microphone',
                      icon: Icon(
                        _micEnabled ? Icons.mic_rounded : Icons.mic_off_rounded,
                        size: 16,
                        color: _micEnabled ? const Color(0xFF34D399) : const Color(0xFFEF4444),
                      ),
                      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                      padding: EdgeInsets.zero,
                    ),
                    IconButton(
                      onPressed: _toggleCamera,
                      tooltip: _cameraEnabled ? 'Stop Video Camera' : 'Start Video Camera',
                      icon: Icon(
                        _cameraEnabled ? Icons.videocam_rounded : Icons.videocam_off_rounded,
                        size: 16,
                        color: _cameraEnabled ? const Color(0xFF60A5FA) : const Color(0xFFEF4444),
                      ),
                      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                      padding: EdgeInsets.zero,
                    ),
                    IconButton(
                      onPressed: _popOutToMultiScreenWindow,
                      tooltip: 'Pop Out to Separate Window (Drag to 2nd Screen)',
                      icon: const Icon(Icons.open_in_new_rounded, size: 16, color: Color(0xFF93C5FD)),
                      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                      padding: EdgeInsets.zero,
                    ),
                    IconButton(
                      onPressed: () => setState(() => _isMinimised = false),
                      tooltip: 'Restore Meeting Window',
                      icon: const Icon(Icons.open_in_full_rounded, size: 16, color: Color(0xFF60A5FA)),
                      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                      padding: EdgeInsets.zero,
                    ),
                    IconButton(
                      onPressed: _endCallAndClose,
                      tooltip: 'End Call & Save AI Notes',
                      icon: const Icon(Icons.call_end_rounded, size: 16, color: Color(0xFFEF4444)),
                      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isStandaloneWindow && _isMinimised) {
      return _buildMinimisedFloatingBar();
    }

    final screenSize = MediaQuery.of(context).size;
    final bool effectiveMax = widget.isStandaloneWindow || _isMaximised;
    final double targetWidth = effectiveMax
        ? (widget.isStandaloneWindow ? screenSize.width : screenSize.width * 0.98)
        : _customWidth.clamp(760.0, screenSize.width * 0.98);
    final double targetHeight = effectiveMax
        ? (widget.isStandaloneWindow ? screenSize.height : screenSize.height * 0.96)
        : _customHeight.clamp(500.0, screenSize.height * 0.96);

    final windowContent = Container(
      width: targetWidth,
      height: targetHeight,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(widget.isStandaloneWindow ? 0 : 16),
        border: widget.isStandaloneWindow
            ? null
            : Border.all(color: const Color(0xFF334155), width: 1.2),
        boxShadow: widget.isStandaloneWindow
            ? const []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
      ),
      child: Column(
        children: [
          // Draggable Top Window Bar with Multi-Screen Pop-Out, Minimize, Maximize/Restore, Close
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onDoubleTap: widget.isStandaloneWindow
                ? null
                : () {
                    setState(() {
                      _isMaximised = !_isMaximised;
                      if (_isMaximised) _dragOffset = Offset.zero;
                    });
                  },
            onPanUpdate: (widget.isStandaloneWindow || _isMaximised)
                ? null
                : (details) {
                    setState(() {
                      _dragOffset += details.delta;
                    });
                  },
            child: MouseRegion(
              cursor: (widget.isStandaloneWindow || _isMaximised)
                  ? SystemMouseCursors.basic
                  : SystemMouseCursors.move,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(widget.isStandaloneWindow ? 0 : 16),
                  ),
                  border: const Border(bottom: BorderSide(color: Color(0xFF334155))),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.videocam_rounded, color: Color(0xFF60A5FA), size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                widget.roomTitle,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF059669).withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: const Color(0xFF10B981)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF10B981),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'LIVE • ${_formatDuration(_elapsedSeconds)}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF6EE7B7),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_aiNotetakerActive)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF7C3AED).withValues(alpha: 0.28),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: const Color(0xFFA78BFA)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Icon(Icons.auto_awesome_rounded, size: 12, color: Color(0xFFDDD6FE)),
                                      SizedBox(width: 4),
                                      Text(
                                        'AI Notetaker: Recording Progression & Decisions',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFDDD6FE),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (_isRecording)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDC2626).withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: const Color(0xFFEF4444)),
                                  ),
                                  child: const Text(
                                    '● REC',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFFCA5A5),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.roomSubtitle} • Drag header to move or Pop Out to 2nd Screen',
                            style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                          ),
                        ],
                      ),
                    ),
                    // Copy Meeting Link
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: 'https://${widget.meetingCode}'));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: OrbitColors.success,
                            content: Text('Meeting link copied: https://${widget.meetingCode}'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 13, color: Color(0xFF93C5FD)),
                      label: Text(
                        widget.meetingCode,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF93C5FD), fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF334155)),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!widget.isStandaloneWindow) ...[
                      // Pop Out to Second Screen / Multi-Monitor Browser Window
                      Tooltip(
                        message: 'Pop Out to Separate Browser Window (Drag onto 2nd Screen / Multiple Monitors)',
                        child: OutlinedButton.icon(
                          onPressed: _popOutToMultiScreenWindow,
                          icon: const Icon(Icons.open_in_new_rounded, size: 13, color: Color(0xFF38BDF8)),
                          label: const Text(
                            '2nd Screen / Pop Out',
                            style: TextStyle(fontSize: 11, color: Color(0xFF38BDF8), fontWeight: FontWeight.w700),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF0284C7)),
                            backgroundColor: const Color(0xFF0284C7).withValues(alpha: 0.15),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Minimize Button
                      _buildWindowControlIcon(
                        icon: Icons.remove_rounded,
                        tooltip: 'Minimize Video Call Window',
                        onTap: () => setState(() => _isMinimised = true),
                      ),
                      const SizedBox(width: 4),
                      // Maximize / Restore Button
                      _buildWindowControlIcon(
                        icon: _isMaximised ? Icons.filter_none_rounded : Icons.crop_square_rounded,
                        tooltip: _isMaximised ? 'Restore Window Size' : 'Maximize Window',
                        onTap: () {
                          setState(() {
                            _isMaximised = !_isMaximised;
                            if (_isMaximised) _dragOffset = Offset.zero;
                          });
                        },
                      ),
                      const SizedBox(width: 4),
                    ],
                    // Close / End Call Button
                    _buildWindowControlIcon(
                      icon: Icons.close_rounded,
                      tooltip: 'End Call & Save AI Notes',
                      iconColor: const Color(0xFFFCA5A5),
                      hoverBg: const Color(0xFFDC2626),
                      onTap: _endCallAndClose,
                    ),
                  ],
                ),
              ),
            ),
          ),

            // Main Stage: Video Grid + Side Panel (AI Notetaker & In-Call Chat)
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    flex: _showSidePanel ? 6 : 10,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          // Hardware Camera & Microphone Status Bar + Live Mic Level Meter
                          _buildMediaHardwareStatusBar(),
                          const SizedBox(height: 10),
                          if (_screenSharing)
                            Container(
                              width: double.infinity,
                              height: 185,
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF020617),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFF3B82F6), width: 1.5),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(11),
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: _mediaController.buildScreenShareView(),
                                    ),
                                    Positioned(
                                      top: 8,
                                      left: 10,
                                      right: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0F172A).withValues(alpha: 0.85),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: const Color(0xFF3B82F6)),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.present_to_all_rounded, color: Color(0xFF60A5FA), size: 16),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                '${widget.activeUserName} is sharing screen (Research Proposal / Thesis Draft View)',
                                                style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                                              ),
                                            ),
                                            TextButton(
                                              onPressed: _toggleScreenShare,
                                              style: TextButton.styleFrom(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                minimumSize: Size.zero,
                                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                              ),
                                              child: const Text('Stop Sharing', style: TextStyle(color: Color(0xFFFCA5A5), fontSize: 11.5, fontWeight: FontWeight.w700)),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final hasExplicitSelf = widget.participants.any((p) => p.isSelf);
                                return GridView.builder(
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: widget.participants.length <= 3 ? 1.15 : 1.35,
                                  ),
                                  itemCount: widget.participants.length,
                                  itemBuilder: (context, idx) {
                                    final p = widget.participants[idx];
                                    final isSelfTile = p.isSelf || (!hasExplicitSelf && idx == 0);
                                    final cameraOff = isSelfTile && !_cameraEnabled;
                                    final micOff = isSelfTile && !_micEnabled;
                                    final bool isTileSpeaking = isSelfTile
                                        ? (_micEnabled && _micLevel > 0.14)
                                        : (p.isSpeaking && (_elapsedSeconds % 5 != 0));

                                    return Container(
                                      clipBehavior: Clip.antiAlias,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isTileSpeaking
                                              ? const Color(0xFF10B981)
                                              : (isSelfTile && _cameraEnabled
                                                  ? const Color(0xFF3B82F6)
                                                  : const Color(0xFF334155)),
                                          width: isTileSpeaking ? 2.2 : 1.2,
                                        ),
                                      ),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          // 1. Background Video Layer (Hardware WebRTC Camera or Live Video Stream)
                                          if (isSelfTile && _cameraEnabled && _mediaStatus.hasVideoStream)
                                            Positioned.fill(
                                              child: _mediaController.buildLocalVideoView(mirror: _mirrorCamera),
                                            )
                                          else if (isSelfTile && _cameraEnabled)
                                            Positioned.fill(
                                              child: _buildActiveStudioCameraFeed(p),
                                            )
                                          else if (!isSelfTile)
                                            Positioned.fill(
                                              child: _buildRemoteParticipantFeed(p, idx, isTileSpeaking),
                                            ),

                                          // 2. Camera Off Center Overlay (when user clicks Stop Video)
                                          if (cameraOff)
                                            Center(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  CircleAvatar(
                                                    radius: 30,
                                                    backgroundColor: const Color(0xFFDC2626).withValues(alpha: 0.2),
                                                    child: const Icon(Icons.videocam_off_rounded, color: Color(0xFFFCA5A5), size: 26),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    '${p.name} (You)',
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: Colors.white,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFFDC2626).withValues(alpha: 0.25),
                                                      borderRadius: BorderRadius.circular(999),
                                                    ),
                                                    child: const Text(
                                                      'Camera Off • Click "Start Video" below',
                                                      style: TextStyle(fontSize: 9.5, color: Color(0xFFFCA5A5), fontWeight: FontWeight.w600),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),

                                          // 3. Top Left Role Badge & LIVE HD Indicator
                                          Positioned(
                                            top: 10,
                                            left: 10,
                                            right: 10,
                                            child: Row(
                                              children: [
                                                Flexible(
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFF0F172A).withValues(alpha: 0.78),
                                                      borderRadius: BorderRadius.circular(6),
                                                      border: Border.all(color: p.roleColor.withValues(alpha: 0.75)),
                                                    ),
                                                    child: Text(
                                                      p.roleBadge,
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.w700,
                                                        color: Colors.white,
                                                      ),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                if (!cameraOff)
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFF059669).withValues(alpha: 0.85),
                                                      borderRadius: BorderRadius.circular(5),
                                                    ),
                                                    child: Text(
                                                      isSelfTile && _mediaStatus.hasVideoStream ? '● WEBCAM HD' : '● LIVE HD',
                                                      style: const TextStyle(
                                                        fontSize: 9,
                                                        fontWeight: FontWeight.w800,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                const Spacer(),
                                                if (isSelfTile && _cameraEnabled && _mediaStatus.hasVideoStream)
                                                  Tooltip(
                                                    message: 'Flip Camera Mirror',
                                                    child: InkWell(
                                                      onTap: () => setState(() => _mirrorCamera = !_mirrorCamera),
                                                      child: Container(
                                                        padding: const EdgeInsets.all(4),
                                                        decoration: BoxDecoration(
                                                          color: const Color(0xFF0F172A).withValues(alpha: 0.75),
                                                          borderRadius: BorderRadius.circular(6),
                                                        ),
                                                        child: const Icon(Icons.flip_camera_ios_rounded, size: 13, color: Colors.white),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),

                                          // 4. Bottom Name Label + Live Microphone Audio VU Meter
                                          Positioned(
                                            left: 10,
                                            right: 10,
                                            bottom: 10,
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFF0F172A).withValues(alpha: 0.82),
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: Text(
                                                      isSelfTile ? '${p.name} (You)' : p.name,
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight: FontWeight.w700,
                                                        color: Colors.white,
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                if (isSelfTile && _handRaised)
                                                  Container(
                                                    margin: const EdgeInsets.only(right: 6),
                                                    padding: const EdgeInsets.all(5),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFFF59E0B),
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: const Icon(Icons.front_hand_rounded, size: 13, color: Colors.white),
                                                  ),
                                                InkWell(
                                                  onTap: isSelfTile ? _toggleMicrophone : null,
                                                  borderRadius: BorderRadius.circular(6),
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                                                    decoration: BoxDecoration(
                                                      color: micOff ? const Color(0xFFDC2626) : const Color(0xFF059669),
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          micOff ? Icons.mic_off_rounded : Icons.mic_rounded,
                                                          size: 13,
                                                          color: Colors.white,
                                                        ),
                                                        if (isSelfTile && _micEnabled) ...[
                                                          const SizedBox(width: 4),
                                                          _buildMiniVoiceBars(_micLevel),
                                                        ] else if (!isSelfTile && isTileSpeaking) ...[
                                                          const SizedBox(width: 4),
                                                          _buildMiniVoiceBars(0.55),
                                                        ],
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Right Side Panel: Tab 0 = AI Notetaker (Progression & Decisions), Tab 1 = In-Call Chat
                  if (_showSidePanel)
                    Container(
                      width: 390,
                      decoration: const BoxDecoration(
                        color: Color(0xFF1E293B),
                        border: Border(left: BorderSide(color: Color(0xFF334155))),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Side Panel Mode Switcher
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: Color(0xFF334155))),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => setState(() => _sidePanelTab = 0),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                      decoration: BoxDecoration(
                                        color: _sidePanelTab == 0
                                            ? const Color(0xFF7C3AED).withValues(alpha: 0.35)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: _sidePanelTab == 0
                                              ? const Color(0xFFA78BFA)
                                              : const Color(0xFF334155),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: const [
                                          Icon(Icons.auto_awesome_rounded, size: 14, color: Color(0xFFDDD6FE)),
                                          SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              'AI Notetaker',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: InkWell(
                                    onTap: () => setState(() => _sidePanelTab = 1),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                      decoration: BoxDecoration(
                                        color: _sidePanelTab == 1
                                            ? const Color(0xFF2563EB).withValues(alpha: 0.35)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: _sidePanelTab == 1
                                              ? const Color(0xFF60A5FA)
                                              : const Color(0xFF334155),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.chat_bubble_outline_rounded, size: 14, color: Color(0xFF93C5FD)),
                                          const SizedBox(width: 5),
                                          Text(
                                            'In-Call Chat (${_inCallMessages.length})',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (_sidePanelTab == 0)
                            Expanded(child: _buildAiNotetakerPanel())
                          else
                            Expanded(child: _buildInCallChatPanel()),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Bottom Control Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFF1E293B),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
                border: Border(top: BorderSide(color: Color(0xFF334155))),
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  _buildControlBtn(
                    icon: _micEnabled ? Icons.mic_rounded : Icons.mic_off_rounded,
                    label: _micEnabled ? 'Mute Mic' : 'Unmute Mic',
                    active: _micEnabled,
                    highlightColor: const Color(0xFF059669),
                    trailingWidget: _micEnabled ? _buildMiniVoiceBars(_micLevel) : null,
                    onTap: _toggleMicrophone,
                  ),
                  _buildControlBtn(
                    icon: _cameraEnabled ? Icons.videocam_rounded : Icons.videocam_off_rounded,
                    label: _cameraEnabled ? 'Stop Video' : 'Start Video',
                    active: _cameraEnabled,
                    highlightColor: const Color(0xFF2563EB),
                    onTap: _toggleCamera,
                  ),
                  _buildControlBtn(
                    icon: Icons.present_to_all_rounded,
                    label: _screenSharing ? 'Sharing' : 'Share Screen',
                    active: _screenSharing,
                    highlightColor: const Color(0xFF2563EB),
                    onTap: _toggleScreenShare,
                  ),
                  _buildControlBtn(
                    icon: Icons.auto_awesome_rounded,
                    label: _aiNotetakerActive ? 'AI Notetaker: ON' : 'AI Notetaker: OFF',
                    active: _aiNotetakerActive,
                    highlightColor: const Color(0xFF7C3AED),
                    onTap: () {
                      setState(() {
                        _aiNotetakerActive = !_aiNotetakerActive;
                        if (_aiNotetakerActive) {
                          _showSidePanel = true;
                          _sidePanelTab = 0;
                        }
                      });
                    },
                  ),
                  _buildControlBtn(
                    icon: Icons.fiber_manual_record_rounded,
                    label: _isRecording ? 'Recording' : 'Record',
                    active: _isRecording,
                    highlightColor: const Color(0xFFDC2626),
                    onTap: () => setState(() => _isRecording = !_isRecording),
                  ),
                  _buildControlBtn(
                    icon: Icons.front_hand_rounded,
                    label: _handRaised ? 'Lower Hand' : 'Raise Hand',
                    active: _handRaised,
                    highlightColor: const Color(0xFFF59E0B),
                    onTap: () => setState(() => _handRaised = !_handRaised),
                  ),
                  _buildControlBtn(
                    icon: Icons.dock_rounded,
                    label: _showSidePanel ? 'Hide Panel' : 'Show Panel',
                    active: _showSidePanel,
                    highlightColor: const Color(0xFF2563EB),
                    onTap: () => setState(() => _showSidePanel = !_showSidePanel),
                  ),
                  ElevatedButton.icon(
                    onPressed: _endCallAndClose,
                    icon: const Icon(Icons.call_end_rounded, size: 16),
                    label: const Text('End Call & Save AI Notes', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

    if (widget.isStandaloneWindow) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        body: windowContent,
      );
    }

    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: Transform.translate(
          offset: effectiveMax ? Offset.zero : _dragOffset,
          child: Stack(
            children: [
              windowContent,
              if (!effectiveMax)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (details) {
                      setState(() {
                        _customWidth = (_customWidth + details.delta.dx).clamp(760.0, screenSize.width * 0.98);
                        _customHeight = (_customHeight + details.delta.dy).clamp(500.0, screenSize.height * 0.96);
                      });
                    },
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeUpLeftDownRight,
                      child: Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.bottomRight,
                        padding: const EdgeInsets.all(4),
                        child: const Icon(
                          Icons.drag_handle_rounded,
                          size: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAiNotetakerPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: const Color(0xFF0F172A),
          child: Row(
            children: [
              const Icon(Icons.psychology_rounded, size: 16, color: Color(0xFFA78BFA)),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'MUNIRA AI Notetaker — Live Progression & Decision Recorder',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFDDD6FE)),
                ),
              ),
              Switch(
                value: _aiNotetakerActive,
                activeThumbColor: const Color(0xFFA78BFA),
                onChanged: (v) => setState(() => _aiNotetakerActive = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              // Section 1: Progression Recording
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.trending_up_rounded, size: 15, color: Color(0xFF34D399)),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '1. PROGRESSION RECORDING (MILESTONES & CHAPTERS)',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF6EE7B7),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ..._aiProgressionNotes.asMap().entries.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '• ',
                                  style: TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.bold),
                                ),
                                Expanded(
                                  child: Text(
                                    entry.value,
                                    style: const TextStyle(fontSize: 11.5, color: Color(0xFFE2E8F0), height: 1.35),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => setState(() => _aiProgressionNotes.removeAt(entry.key)),
                                  child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          ),
                        ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _progressionNoteCtrl,
                            style: const TextStyle(fontSize: 11.5, color: Colors.white),
                            onSubmitted: (_) => _addProgressionItem(),
                            decoration: InputDecoration(
                              hintText: 'Add progression note (e.g., Ch. 2 verified)...',
                              hintStyle: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                              isDense: true,
                              filled: true,
                              fillColor: const Color(0xFF1E293B),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: const BorderSide(color: Color(0xFF334155)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          onPressed: _addProgressionItem,
                          icon: const Icon(Icons.add_circle_rounded, color: Color(0xFF34D399), size: 20),
                          tooltip: 'Record Progression Item',
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Section 2: Decisions & Action Items Recording
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF60A5FA).withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.gavel_rounded, size: 15, color: Color(0xFF60A5FA)),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '2. DECISIONS & ACTION ITEMS RECORDING',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF93C5FD),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ..._aiDecisionNotes.asMap().entries.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '✓ ',
                                  style: TextStyle(color: Color(0xFF60A5FA), fontWeight: FontWeight.bold),
                                ),
                                Expanded(
                                  child: Text(
                                    entry.value,
                                    style: const TextStyle(fontSize: 11.5, color: Color(0xFFE2E8F0), height: 1.35),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => setState(() => _aiDecisionNotes.removeAt(entry.key)),
                                  child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          ),
                        ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _decisionNoteCtrl,
                            style: const TextStyle(fontSize: 11.5, color: Colors.white),
                            onSubmitted: (_) => _addDecisionItem(),
                            decoration: InputDecoration(
                              hintText: 'Add decision / deadline agreed...',
                              hintStyle: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                              isDense: true,
                              filled: true,
                              fillColor: const Color(0xFF1E293B),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: const BorderSide(color: Color(0xFF334155)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          onPressed: _addDecisionItem,
                          icon: const Icon(Icons.add_circle_rounded, color: Color(0xFF60A5FA), size: 20),
                          tooltip: 'Record Decision Item',
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFF334155))),
          ),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    final summary = _buildAiSummaryLogText();
                    widget.onLogMeetingMessage?.call(summary);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: OrbitColors.success,
                        content: Text('AI Notetaker Progression & Decision Summary posted to Supervision Channel.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.post_add_rounded, size: 15),
                  label: const Text(
                    'Post AI Summary to Channel Now',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _buildAiSummaryLogText()));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: OrbitColors.success,
                      content: Text('AI Progression & Decision Notes copied to clipboard.'),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_all_rounded, size: 18, color: Color(0xFFDDD6FE)),
                tooltip: 'Copy AI Notes',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInCallChatPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _inCallMessages.length,
            itemBuilder: (context, i) {
              final msg = _inCallMessages[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            msg['sender'] ?? '',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF93C5FD),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          msg['time'] ?? '',
                          style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      msg['text'] ?? '',
                      style: const TextStyle(fontSize: 12, color: Color(0xFFE2E8F0)),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFF334155))),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _chatCtrl,
                  style: const TextStyle(fontSize: 12, color: Colors.white),
                  onSubmitted: (_) => _sendInCallMessage(),
                  decoration: InputDecoration(
                    hintText: 'Message meeting participants...',
                    hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFF0F172A),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF334155)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: _sendInCallMessage,
                icon: const Icon(Icons.send_rounded, size: 18, color: Color(0xFF60A5FA)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMediaHardwareStatusBar() {
    final camActive = _cameraEnabled;
    final micActive = _micEnabled;
    final camText = !camActive
        ? 'Camera: Off (Stopped)'
        : (_mediaStatus.hasVideoStream
            ? 'Camera: ${_mediaStatus.cameraLabel}'
            : 'Camera: HD Studio Video Active');
    final micText = !micActive
        ? 'Mic: Muted'
        : (_mediaStatus.hasAudioStream
            ? 'Mic: ${_mediaStatus.microphoneLabel}'
            : 'Mic: Digital Voice Input Active');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 6,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: _toggleCamera,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: camActive
                        ? const Color(0xFF2563EB).withValues(alpha: 0.2)
                        : const Color(0xFFDC2626).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: camActive ? const Color(0xFF60A5FA) : const Color(0xFFEF4444),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        camActive ? Icons.videocam_rounded : Icons.videocam_off_rounded,
                        size: 14,
                        color: camActive ? const Color(0xFF60A5FA) : const Color(0xFFFCA5A5),
                      ),
                      const SizedBox(width: 5),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 210),
                        child: Text(
                          camText,
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _toggleMicrophone,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: micActive
                        ? const Color(0xFF059669).withValues(alpha: 0.22)
                        : const Color(0xFFDC2626).withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: micActive ? const Color(0xFF34D399) : const Color(0xFFEF4444),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        micActive ? Icons.mic_rounded : Icons.mic_off_rounded,
                        size: 14,
                        color: micActive ? const Color(0xFF34D399) : const Color(0xFFFCA5A5),
                      ),
                      const SizedBox(width: 5),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 200),
                        child: Text(
                          micText,
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (micActive) ...[
                        const SizedBox(width: 6),
                        _buildMiniVoiceBars(_micLevel),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_mediaStatus.hasAudioStream && _micEnabled)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _micLoopback = !_micLoopback;
                        _mediaController.setMicLoopback(_micLoopback);
                      });
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _micLoopback
                            ? const Color(0xFFF59E0B).withValues(alpha: 0.25)
                            : const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: _micLoopback ? const Color(0xFFFBBF24) : const Color(0xFF334155),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _micLoopback ? Icons.hearing_rounded : Icons.headphones_rounded,
                            size: 12,
                            color: _micLoopback ? const Color(0xFFFDE68A) : const Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _micLoopback ? 'Mic Test ON (Hear Self)' : 'Test Mic Audio',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: _micLoopback ? const Color(0xFFFDE68A) : const Color(0xFFCBD5E1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              InkWell(
                onTap: _initHardwareMedia,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF475569)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isConnectingMedia ? Icons.sync_rounded : Icons.perm_camera_mic_rounded,
                        size: 12,
                        color: const Color(0xFF93C5FD),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _mediaStatus.hasVideoStream || _mediaStatus.hasAudioStream
                            ? 'Refresh Camera / Mic'
                            : 'Connect Browser Webcam & Mic',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF93C5FD),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActiveStudioCameraFeed(SupervisionCallParticipant p) {
    final pulse = 0.92 + 0.08 * math.sin(_elapsedSeconds * 1.4);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF0F2A4A),
            const Color(0xFF1E3A8A).withValues(alpha: 0.85),
            const Color(0xFF0F172A),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Subtle studio grid lines
          Positioned.fill(
            child: Opacity(
              opacity: 0.14,
              child: CustomPaint(
                painter: _LiveVideoFramePainter(
                  tick: _elapsedSeconds,
                  voiceLevel: _micEnabled ? _micLevel : 0.0,
                  accentColor: const Color(0xFF38BDF8),
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.scale(
                scale: _micEnabled && _micLevel > 0.15 ? pulse : 1.0,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        p.roleColor,
                        const Color(0xFF0284C7),
                      ],
                    ),
                    border: Border.all(
                      color: _micEnabled ? const Color(0xFF34D399) : Colors.white54,
                      width: 2.5,
                    ),
                    boxShadow: [
                      if (_micEnabled)
                        BoxShadow(
                          color: const Color(0xFF10B981).withValues(alpha: 0.45),
                          blurRadius: 16,
                          spreadRadius: 2,
                        ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.person_rounded, color: Colors.white, size: 30),
                      Text(
                        _initialsFor(p.name),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.5)),
                ),
                child: const Text(
                  '720p HD Video Stream Active',
                  style: TextStyle(fontSize: 9.5, color: Color(0xFFBAE6FD), fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRemoteParticipantFeed(SupervisionCallParticipant p, int idx, bool isSpeaking) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF1E293B),
            p.roleColor.withValues(alpha: 0.18),
            const Color(0xFF0F172A),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.10,
              child: CustomPaint(
                painter: _LiveVideoFramePainter(
                  tick: _elapsedSeconds + idx * 3,
                  voiceLevel: isSpeaking ? 0.5 : 0.05,
                  accentColor: p.roleColor,
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.roleColor.withValues(alpha: 0.28),
                  border: Border.all(
                    color: isSpeaking ? const Color(0xFF10B981) : p.roleColor.withValues(alpha: 0.65),
                    width: isSpeaking ? 2.5 : 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_rounded, color: Colors.white, size: 26),
                    Text(
                      _initialsFor(p.name),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isSpeaking ? 'Speaking...' : 'Video Connected',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: isSpeaking ? const Color(0xFF6EE7B7) : const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniVoiceBars(double level) {
    final norm = level.clamp(0.08, 1.0);
    final factors = [0.45, 0.85, 1.0, 0.7];
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(factors.length, (i) {
        final h = (3.0 + 9.0 * norm * factors[i]).clamp(3.0, 12.0);
        return Container(
          width: 2.5,
          height: h,
          margin: const EdgeInsets.symmetric(horizontal: 0.8),
          decoration: BoxDecoration(
            color: const Color(0xFF6EE7B7),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }

  Widget _buildControlBtn({
    required IconData icon,
    required String label,
    required bool active,
    Color? highlightColor,
    Widget? trailingWidget,
    required VoidCallback onTap,
  }) {
    final bg = active
        ? (highlightColor ?? const Color(0xFF334155))
        : const Color(0xFFDC2626).withValues(alpha: 0.85);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
            ),
            if (trailingWidget != null) ...[
              const SizedBox(width: 6),
              trailingWidget,
            ],
          ],
        ),
      ),
    );
  }
}

class _LiveVideoFramePainter extends CustomPainter {
  final int tick;
  final double voiceLevel;
  final Color accentColor;

  const _LiveVideoFramePainter({
    required this.tick,
    required this.voiceLevel,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = math.min(size.width, size.height) * 0.28;
    for (int i = 1; i <= 3; i++) {
      final r = baseRadius + (i * 14) + (voiceLevel * 12) + ((tick % 4) * 2);
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _LiveVideoFramePainter oldDelegate) {
    return oldDelegate.tick != tick || oldDelegate.voiceLevel != voiceLevel;
  }
}

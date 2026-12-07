import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/institution_config.dart';
import '../../design_system/orbit_colors.dart';
import '../services/shared_storage/shared_storage.dart';

class OrbitAccountDirectoryEntry {
  final String id;
  final String displayName;
  final String roleTitle;
  final String email;
  final String category; // 'Candidate', 'Academic / Supervisor / Assessor', 'OUMGC Admin / Staff'
  final String? identifierCode; // Matric / Staff ID

  const OrbitAccountDirectoryEntry({
    required this.id,
    required this.displayName,
    required this.roleTitle,
    required this.email,
    required this.category,
    this.identifierCode,
  });

  String get initials {
    final parts = displayName
        .replaceAll(RegExp(r'(Prof\.|Assoc\.|Dr\.|Puan|Tan Sri|bin|binti|A/L|a/p)', caseSensitive: false), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'OR';
    if (parts.length == 1) return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}

/// Universal Reset / Change Account Password Modal available for ALL ORBIT accounts:
/// 1. Self-Service Account Password Reset (Change Password Now or Email Reset Link / OTP)
/// 2. Admin User Password Reset Console (Allows Admin to reset any other user's forgotten password)
/// 3. Login Page Forgotten Password Recovery (Self-Service OTP / Reset Link or Request Admin Reset)
class OrbitResetPasswordModal extends StatefulWidget {
  final OrbitUserProfile profile;
  final int initialTopTab; // 0: My Account Password, 1: Admin Reset Other User's Password
  final bool isForgotPasswordFromLogin;
  final String? initialLoginIdentifier;

  const OrbitResetPasswordModal({
    super.key,
    required this.profile,
    this.initialTopTab = 0,
    this.isForgotPasswordFromLogin = false,
    this.initialLoginIdentifier,
  });

  static Future<void> show(
    BuildContext context, {
    OrbitUserProfile? profile,
    int initialTopTab = 0,
  }) {
    final activeProf = profile ?? InstitutionConfig.activeProfile;
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => OrbitResetPasswordModal(
        profile: activeProf,
        initialTopTab: initialTopTab,
      ),
    );
  }

  static Future<void> showAdminResetOtherUser(
    BuildContext context, {
    OrbitUserProfile? profile,
  }) {
    final activeProf = profile ?? InstitutionConfig.activeProfile;
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => OrbitResetPasswordModal(
        profile: activeProf,
        initialTopTab: 1,
      ),
    );
  }

  static Future<void> showForgotPasswordFromLogin(
    BuildContext context, {
    String? initialIdentifier,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => OrbitResetPasswordModal(
        profile: InstitutionConfig.activeProfile,
        isForgotPasswordFromLogin: true,
        initialLoginIdentifier: initialIdentifier,
      ),
    );
  }

  static String? getCustomPasswordForAccount(String accountIdOrEmail) {
    return SharedStorageService.getString('orbit_custom_pwd_${accountIdOrEmail.toLowerCase()}');
  }

  static void setCustomPasswordForAccount(OrbitAccountDirectoryEntry account, String newPassword) {
    SharedStorageService.setString('orbit_custom_pwd_${account.id.toLowerCase()}', newPassword);
    SharedStorageService.setString('orbit_custom_pwd_${account.email.toLowerCase()}', newPassword);
    if (account.identifierCode != null) {
      SharedStorageService.setString(
        'orbit_custom_pwd_${account.identifierCode!.toLowerCase()}',
        newPassword,
      );
    }
  }

  /// Canonical directory of all ORBIT user accounts across Candidates, Supervisors,
  /// Co-Supervisors, Programme Directors, Assessors, Examiners, and OUMGC Staff.
  static List<OrbitAccountDirectoryEntry> get allSystemAccounts {
    final list = <OrbitAccountDirectoryEntry>[];
    final seenEmails = <String>{};

    for (final p in InstitutionConfig.availableProfiles) {
      final emailKey = p.email.toLowerCase();
      if (seenEmails.add(emailKey)) {
        list.add(
          OrbitAccountDirectoryEntry(
            id: p.id,
            displayName: p.displayName,
            roleTitle: p.roleTitle,
            email: p.email,
            category: p.isCandidate
                ? 'Candidate'
                : (p.isAcademicRole ? 'Academic / Supervisor / Examiner' : 'OUMGC Admin / Staff'),
            identifierCode: p.candidateId ?? p.academicId ?? p.id.toUpperCase(),
          ),
        );
      }
    }

    const additionalUsers = [
      OrbitAccountDirectoryEntry(
        id: 'cand_kavitha',
        displayName: 'Kavitha a/p Rajan',
        roleTitle: 'Doctoral Candidate — DBA',
        email: 'kavitha.rajan@oum.edu.my',
        category: 'Candidate',
        identifierCode: 'CGS-2022-9011',
      ),
      OrbitAccountDirectoryEntry(
        id: 'cand_siti_sarah',
        displayName: 'Siti Sarah binti Wan',
        roleTitle: 'Doctoral Candidate — PhD (BA)',
        email: 'siti.sarah@oum.edu.my',
        category: 'Candidate',
        identifierCode: 'CAND-8823',
      ),
      OrbitAccountDirectoryEntry(
        id: 'cand_david_tan',
        displayName: 'David Tan Wei Lun',
        roleTitle: 'Doctoral Candidate — DBA',
        email: 'david.tan@oum.edu.my',
        category: 'Candidate',
        identifierCode: 'CGS-2024-8891',
      ),
      OrbitAccountDirectoryEntry(
        id: 'cand_edwin_soo',
        displayName: 'Edwin Soo Kim Seng',
        roleTitle: 'Doctoral Candidate — PhD (Education)',
        email: 'edwin.soo@oum.edu.my',
        category: 'Candidate',
        identifierCode: 'CGS00549611',
      ),
      OrbitAccountDirectoryEntry(
        id: 'cand_tan_wei_ming',
        displayName: 'Tan Wei Ming',
        roleTitle: 'Doctoral Candidate — EdD',
        email: 'tan.weiming@oum.edu.my',
        category: 'Candidate',
        identifierCode: 'CAND-8802',
      ),
      OrbitAccountDirectoryEntry(
        id: 'cand_tan_siew_ling',
        displayName: 'Tan Siew Ling',
        roleTitle: 'Doctoral Candidate — PhD (IT)',
        email: 'tan.siewling@oum.edu.my',
        category: 'Candidate',
        identifierCode: 'CAND-8813',
      ),
      OrbitAccountDirectoryEntry(
        id: 'cand_harun_mat',
        displayName: 'Harun bin Mat',
        roleTitle: 'Doctoral Candidate — PhD (IT)',
        email: 'harun.mat@oum.edu.my',
        category: 'Candidate',
        identifierCode: 'CAND-8822',
      ),
      OrbitAccountDirectoryEntry(
        id: 'cand_nurul_ain',
        displayName: 'Nurul Ain binti Hassan',
        roleTitle: 'Doctoral Candidate — PhD (IT)',
        email: 'nurul.ain@oum.edu.my',
        category: 'Candidate',
        identifierCode: 'CAND-8837',
      ),
      OrbitAccountDirectoryEntry(
        id: 'cand_ramesh',
        displayName: 'Ramesh A/L Surianarayanan',
        roleTitle: 'Doctoral Candidate — DBA',
        email: 'ramesh.s@oum.edu.my',
        category: 'Candidate',
        identifierCode: 'CGS02193629',
      ),
      OrbitAccountDirectoryEntry(
        id: 'acad_mahani',
        displayName: 'Assoc. Prof. Dr. Mahani binti Abdul Malik',
        roleTitle: 'Main Supervisor & Dean (FoE)',
        email: 'mahani_malik@oum.edu.my',
        category: 'Academic / Supervisor / Examiner',
        identifierCode: 'ACAD-MAHANI',
      ),
      OrbitAccountDirectoryEntry(
        id: 'acad_chiam',
        displayName: 'Dr. Chiam Chooi Chea',
        roleTitle: 'Main Supervisor (FBM)',
        email: 'chiam_chooichea@oum.edu.my',
        category: 'Academic / Supervisor / Examiner',
        identifierCode: 'ACAD-CHIAM',
      ),
      OrbitAccountDirectoryEntry(
        id: 'acad_harun_ahmad',
        displayName: 'Assoc. Prof. Dr. Harun bin Ahmad',
        roleTitle: 'Main Supervisor & Dean (FCA)',
        email: 'harun_ahmad@oum.edu.my',
        category: 'Academic / Supervisor / Examiner',
        identifierCode: 'ACAD-HARUN-AHMAD',
      ),
      OrbitAccountDirectoryEntry(
        id: 'acad_hamidah_mat',
        displayName: 'Assoc. Prof. Dr. Hamidah binti Mat',
        roleTitle: 'Main Supervisor (FoE)',
        email: 'hamidah_mat@oum.edu.my',
        category: 'Academic / Supervisor / Examiner',
        identifierCode: 'ACAD-HAMIDAH-MAT',
      ),
      OrbitAccountDirectoryEntry(
        id: 'acad_vighnarajah',
        displayName: 'Dr. S. Vighnarajah',
        roleTitle: 'Main Supervisor (FoE)',
        email: 'vighnarajah@oum.edu.my',
        category: 'Academic / Supervisor / Examiner',
        identifierCode: 'ACAD-VIGHNARAJAH',
      ),
    ];

    for (final u in additionalUsers) {
      if (seenEmails.add(u.email.toLowerCase())) {
        list.add(u);
      }
    }
    return list;
  }

  @override
  State<OrbitResetPasswordModal> createState() => _OrbitResetPasswordModalState();
}

class _OrbitResetPasswordModalState extends State<OrbitResetPasswordModal> {
  late int _topTabIndex; // 0: My Account Password, 1: Admin Reset Other User's Password
  int _modeIndex = 0; // 0: Reset / Change Password Now, 1: Send Reset Link / OTP to Email

  // Self-service controllers
  final TextEditingController _currentPwdCtrl = TextEditingController();
  final TextEditingController _newPwdCtrl = TextEditingController();
  final TextEditingController _confirmPwdCtrl = TextEditingController();
  final TextEditingController _otpCtrl = TextEditingController();

  // Login Forgot Password controllers
  late TextEditingController _forgotIdentifierCtrl;
  final TextEditingController _forgotNewPwdCtrl = TextEditingController();
  final TextEditingController _forgotConfirmPwdCtrl = TextEditingController();
  final TextEditingController _forgotOtpCtrl = TextEditingController(text: '849201');
  bool _forgotOtpSent = false;
  bool _forgotResetDone = false;
  OrbitAccountDirectoryEntry? _matchedForgotAccount;

  // Admin Reset Other User controllers
  final TextEditingController _adminSearchCtrl = TextEditingController();
  final TextEditingController _adminTempPwdCtrl = TextEditingController(text: 'OumOrbit@2026!');
  final TextEditingController _adminReasonCtrl = TextEditingController(
    text: 'User reported forgotten password — verified identity via institutional email/ID.',
  );
  String _adminCategoryFilter = 'All';
  late OrbitAccountDirectoryEntry _selectedTargetUser;
  bool _adminRequireChangeOnNextLogin = true;
  bool _adminNotifyUserByEmail = true;

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _otpSent = false;
  String? _errorText;
  String? _successMessage;

  static const String _kAdminResetAuditStorageKey = 'orbit_admin_pwd_reset_audit_log_v1';

  @override
  void initState() {
    super.initState();
    _topTabIndex = widget.initialTopTab;
    final accounts = OrbitResetPasswordModal.allSystemAccounts;
    _selectedTargetUser = accounts.firstWhere(
      (a) => a.id == 'candidate_sazrin',
      orElse: () => accounts.first,
    );
    _forgotIdentifierCtrl = TextEditingController(
      text: widget.initialLoginIdentifier?.trim().isNotEmpty == true
          ? widget.initialLoginIdentifier!.trim()
          : widget.profile.email,
    );
    _resolveForgotAccount(_forgotIdentifierCtrl.text);
  }

  void _resolveForgotAccount(String raw) {
    final q = raw.trim().toLowerCase();
    final accounts = OrbitResetPasswordModal.allSystemAccounts;
    if (q.isEmpty) {
      _matchedForgotAccount = accounts.first;
      return;
    }
    _matchedForgotAccount = accounts.firstWhere(
      (a) =>
          a.email.toLowerCase() == q ||
          a.displayName.toLowerCase().contains(q) ||
          (a.identifierCode?.toLowerCase() == q) ||
          a.id.toLowerCase() == q,
      orElse: () => OrbitAccountDirectoryEntry(
        id: 'custom_user',
        displayName: raw.contains('@') ? raw.split('@').first : raw,
        roleTitle: 'Registered ORBIT Account',
        email: raw.contains('@') ? raw : '$q@oum.edu.my',
        category: 'Registered User',
        identifierCode: raw.toUpperCase(),
      ),
    );
  }

  String get _storageKey => 'orbit_pwd_last_reset_${widget.profile.id}';

  String? get _lastResetTimestamp {
    return SharedStorageService.getString(_storageKey);
  }

  List<Map<String, String>> get _adminAuditLogs {
    final raw = SharedStorageService.getString(_kAdminResetAuditStorageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        return decoded.map((e) => Map<String, String>.from(e as Map)).toList();
      } catch (_) {}
    }
    return [
      {
        'timestamp': '12/11/2026 09:15',
        'targetName': 'Sazrin bin Mohd',
        'targetEmail': 'sazrin.mohd@oum.edu.my',
        'targetRole': 'Doctoral Candidate — DBA',
        'adminName': 'Prototype Manager (OUMGC Admin)',
        'action': 'Temporary Password Issued & Reset Link Sent',
      },
    ];
  }

  void _appendAdminAuditLog({
    required OrbitAccountDirectoryEntry target,
    required String actionLabel,
  }) {
    final current = _adminAuditLogs;
    final now = DateTime.now();
    final formatted =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final updated = [
      {
        'timestamp': formatted,
        'targetName': target.displayName,
        'targetEmail': target.email,
        'targetRole': target.roleTitle,
        'adminName': '${widget.profile.displayName} (${widget.profile.roleTitle})',
        'action': actionLabel,
      },
      ...current,
    ];
    SharedStorageService.setString(_kAdminResetAuditStorageKey, jsonEncode(updated.take(15).toList()));
    SharedStorageService.setString(
      'orbit_pwd_last_reset_${target.id}',
      '$formatted (Reset by Admin: ${widget.profile.displayName})',
    );
  }

  bool get _hasMinLength => _newPwdCtrl.text.length >= 8;
  bool get _hasUpperAndLower =>
      RegExp(r'[A-Z]').hasMatch(_newPwdCtrl.text) && RegExp(r'[a-z]').hasMatch(_newPwdCtrl.text);
  bool get _hasNumberOrSymbol => RegExp(r'[0-9!@#\$%^&*(),.?":{}|<>_\-]').hasMatch(_newPwdCtrl.text);
  bool get _passwordsMatch =>
      _newPwdCtrl.text.isNotEmpty && _newPwdCtrl.text == _confirmPwdCtrl.text;

  @override
  void dispose() {
    _currentPwdCtrl.dispose();
    _newPwdCtrl.dispose();
    _confirmPwdCtrl.dispose();
    _otpCtrl.dispose();
    _forgotIdentifierCtrl.dispose();
    _forgotNewPwdCtrl.dispose();
    _forgotConfirmPwdCtrl.dispose();
    _forgotOtpCtrl.dispose();
    _adminSearchCtrl.dispose();
    _adminTempPwdCtrl.dispose();
    _adminReasonCtrl.dispose();
    super.dispose();
  }

  void _handleSaveNewPassword() {
    setState(() {
      _errorText = null;
      _successMessage = null;
    });

    if (!_hasMinLength || !_hasUpperAndLower || !_hasNumberOrSymbol) {
      setState(() {
        _errorText =
            'New password must be at least 8 characters and include uppercase, lowercase, and a number or symbol.';
      });
      return;
    }

    if (!_passwordsMatch) {
      setState(() {
        _errorText = 'Confirmation password does not match the new password.';
      });
      return;
    }

    final now = DateTime.now();
    final formatted =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    SharedStorageService.setString(_storageKey, formatted);
    SharedStorageService.setString(
      'orbit_custom_pwd_${widget.profile.id.toLowerCase()}',
      _newPwdCtrl.text,
    );
    SharedStorageService.setString(
      'orbit_custom_pwd_${widget.profile.email.toLowerCase()}',
      _newPwdCtrl.text,
    );

    setState(() {
      _successMessage =
          'Password successfully reset for ${widget.profile.displayName} (${widget.profile.email}) on $formatted.';
      _currentPwdCtrl.clear();
      _newPwdCtrl.clear();
      _confirmPwdCtrl.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text('Account password updated for ${widget.profile.displayName}.'),
      ),
    );
  }

  void _handleSendResetLink() {
    final now = DateTime.now();
    final formatted =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    SharedStorageService.setString(_storageKey, '$formatted (Email OTP Verified)');

    setState(() {
      _otpSent = true;
      _errorText = null;
      _successMessage =
          'Password reset link & 6-digit verification code dispatched to ${widget.profile.email}.';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.blueHorizon,
        content: Text('Password reset link sent to ${widget.profile.email}.'),
      ),
    );
  }

  void _handleAdminResetOtherUserPassword({bool sendResetLinkOnly = false}) {
    setState(() {
      _errorText = null;
      _successMessage = null;
    });

    final target = _selectedTargetUser;
    if (!sendResetLinkOnly && _adminTempPwdCtrl.text.trim().length < 8) {
      setState(() {
        _errorText = 'Temporary password must be at least 8 characters.';
      });
      return;
    }

    if (!sendResetLinkOnly) {
      OrbitResetPasswordModal.setCustomPasswordForAccount(target, _adminTempPwdCtrl.text.trim());
    }

    final actionText = sendResetLinkOnly
        ? 'Password Reset Link Dispatched to ${target.email}'
        : 'Password Reset by Admin (Temp Password: ${_adminTempPwdCtrl.text.trim()})'
            '${_adminRequireChangeOnNextLogin ? " • Force Change on Next Login" : ""}';

    _appendAdminAuditLog(target: target, actionLabel: actionText);

    setState(() {
      _successMessage = sendResetLinkOnly
          ? 'Official password recovery link & OTP sent to ${target.displayName} (${target.email}).'
          : 'Password for ${target.displayName} (${target.email}) has been reset by Admin to "${_adminTempPwdCtrl.text.trim()}". '
              '${_adminNotifyUserByEmail ? "Notification email dispatched to user." : ""}';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text(
          sendResetLinkOnly
              ? 'Reset link dispatched to ${target.displayName} (${target.email}).'
              : 'Admin reset password for ${target.displayName} (${target.email}).',
        ),
      ),
    );
  }

  void _generateRandomTempPassword() {
    final stamp = (DateTime.now().millisecondsSinceEpoch % 9000) + 1000;
    setState(() {
      _adminTempPwdCtrl.text = 'OumReset#$stamp!';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isForgotPasswordFromLogin) {
      return _buildForgotPasswordFromLoginDialog(context);
    }

    final lastReset = _lastResetTimestamp;

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F2A4A).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.lock_reset_rounded, color: Color(0xFF0F2A4A), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ORBIT Password Reset & Identity Recovery Centre',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'Self-Service Account Password Reset & Admin User Password Recovery Console',
                          style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Top-level Switcher: My Account Password vs Admin: Reset Other User's Password
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() {
                          _topTabIndex = 0;
                          _errorText = null;
                          _successMessage = null;
                        }),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                          decoration: BoxDecoration(
                            color: _topTabIndex == 0 ? const Color(0xFF0F2A4A) : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.person_outline_rounded,
                                size: 16,
                                color: _topTabIndex == 0 ? Colors.white : const Color(0xFF334155),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'My Account Password (${widget.profile.displayName})',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _topTabIndex == 0 ? Colors.white : const Color(0xFF334155),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: InkWell(
                        key: const Key('admin_reset_other_user_tab'),
                        onTap: () => setState(() {
                          _topTabIndex = 1;
                          _errorText = null;
                          _successMessage = null;
                        }),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                          decoration: BoxDecoration(
                            color: _topTabIndex == 1 ? const Color(0xFF0F2A4A) : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.admin_panel_settings_outlined,
                                size: 16,
                                color: _topTabIndex == 1 ? Colors.white : const Color(0xFF334155),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  "Admin: Reset Other User's Password",
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _topTabIndex == 1 ? Colors.white : const Color(0xFF334155),
                                  ),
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
              const SizedBox(height: 16),

              if (_errorText != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 16, color: Color(0xFFDC2626)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorText!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF991B1B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_successMessage != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF6EE7B7)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline_rounded, size: 16, color: Color(0xFF059669)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _successMessage!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF065F46),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_topTabIndex == 0)
                _buildSelfServicePasswordTab(lastReset)
              else
                _buildAdminResetOtherUserTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelfServicePasswordTab(String? lastReset) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Account Summary Banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: const Color(0xFF0F2A4A),
                    child: Text(
                      widget.profile.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.profile.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          '${widget.profile.roleTitle} • ${widget.profile.email}',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (lastReset != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.verified_user_outlined, size: 14, color: Color(0xFF059669)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Last Password Reset: $lastReset',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF059669),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Mode Selector
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                label: const Text('Change / Reset Password Now'),
                selected: _modeIndex == 0,
                selectedColor: const Color(0xFF0F2A4A),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _modeIndex == 0 ? Colors.white : const Color(0xFF0F2A4A),
                ),
                onSelected: (v) {
                  if (v) setState(() => _modeIndex = 0);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ChoiceChip(
                label: const Text('Email Reset Link / OTP'),
                selected: _modeIndex == 1,
                selectedColor: const Color(0xFF0F2A4A),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _modeIndex == 1 ? Colors.white : const Color(0xFF0F2A4A),
                ),
                onSelected: (v) {
                  if (v) setState(() => _modeIndex = 1);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (_modeIndex == 0) ...[
          const Text(
            'CURRENT PASSWORD (OPTIONAL FOR SELF-SERVICE RESET)',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _currentPwdCtrl,
            obscureText: _obscureCurrent,
            decoration: InputDecoration(
              hintText: 'Enter current password (or leave blank for direct reset)',
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureCurrent ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 18,
                ),
                onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'NEW PASSWORD *',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _newPwdCtrl,
            obscureText: _obscureNew,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Enter new password (min. 8 characters)',
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureNew ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 18,
                ),
                onPressed: () => setState(() => _obscureNew = !_obscureNew),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'CONFIRM NEW PASSWORD *',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _confirmPwdCtrl,
            obscureText: _obscureConfirm,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Re-enter new password',
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 18,
                ),
                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Password Policy Checklist
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Password Security Requirements:',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                ),
                const SizedBox(height: 4),
                _buildPolicyRow('Minimum 8 characters', _hasMinLength),
                _buildPolicyRow('Includes uppercase & lowercase letters', _hasUpperAndLower),
                _buildPolicyRow('Includes at least 1 number or symbol', _hasNumberOrSymbol),
                _buildPolicyRow('Confirmation matches new password', _passwordsMatch),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _handleSaveNewPassword,
                icon: const Icon(Icons.lock_reset_rounded, size: 16),
                label: const Text('Reset Password Now', style: TextStyle(fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F2A4A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Registered Institutional Email Recovery',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF1E3A8A)),
                ),
                const SizedBox(height: 4),
                Text(
                  'Send a one-time password (OTP) and secure password reset link to ${widget.profile.email}.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF1E40AF)),
                ),
                if (_otpSent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _otpCtrl,
                    decoration: InputDecoration(
                      labelText: 'Enter 6-Digit Verification OTP (e.g., 482910)',
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _handleSendResetLink,
                icon: const Icon(Icons.mark_email_read_outlined, size: 16),
                label: Text(
                  _otpSent ? 'Resend Reset Link & OTP' : 'Send Password Reset Link',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F2A4A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildAdminResetOtherUserTab() {
    final allAccounts = OrbitResetPasswordModal.allSystemAccounts;
    final query = _adminSearchCtrl.text.trim().toLowerCase();
    final filteredAccounts = allAccounts.where((acc) {
      if (_adminCategoryFilter != 'All' && acc.category != _adminCategoryFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return acc.displayName.toLowerCase().contains(query) ||
          acc.email.toLowerCase().contains(query) ||
          acc.roleTitle.toLowerCase().contains(query) ||
          (acc.identifierCode?.toLowerCase().contains(query) ?? false);
    }).toList();

    final targetLastReset = SharedStorageService.getString('orbit_pwd_last_reset_${_selectedTargetUser.id}');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Row(
            children: [
              const Icon(Icons.admin_panel_settings_rounded, color: Color(0xFFB45309), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'OUMGC Admin User Password Reset Authority: Select any Candidate, Supervisor, Co-Supervisor, '
                  'Assessor, Examiner, Programme Director, or Staff account below to reset their forgotten password '
                  'or issue a temporary recovery password.',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF92400E), fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Category Filter + Search
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _adminSearchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search user by name, email, matric/staff ID, or role...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final cat in [
              'All',
              'Candidate',
              'Academic / Supervisor / Examiner',
              'OUMGC Admin / Staff',
            ])
              ChoiceChip(
                label: Text(cat, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                selected: _adminCategoryFilter == cat,
                selectedColor: const Color(0xFF0F2A4A),
                labelStyle: TextStyle(
                  color: _adminCategoryFilter == cat ? Colors.white : const Color(0xFF334155),
                ),
                onSelected: (v) {
                  if (v) setState(() => _adminCategoryFilter = cat);
                },
              ),
          ],
        ),
        const SizedBox(height: 10),

        // User Directory List
        const Text(
          '1. SELECT TARGET USER ACCOUNT TO RESET',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF475569)),
        ),
        const SizedBox(height: 6),
        Container(
          constraints: const BoxConstraints(maxHeight: 175),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFCBD5E1)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: filteredAccounts.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      'No user accounts match the search filter.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: filteredAccounts.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final acc = filteredAccounts[index];
                    final isSelected = acc.email == _selectedTargetUser.email;
                    return InkWell(
                      onTap: () => setState(() {
                        _selectedTargetUser = acc;
                        _errorText = null;
                        _successMessage = null;
                      }),
                      child: Container(
                        color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 13,
                              backgroundColor: isSelected
                                  ? const Color(0xFF1D4ED8)
                                  : const Color(0xFF64748B),
                              child: Text(
                                acc.initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${acc.displayName} (${acc.identifierCode ?? acc.id})',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                  Text(
                                    '${acc.roleTitle} • ${acc.email}',
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                acc.category.split(' ').first,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                            if (isSelected) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.check_circle_rounded, size: 16, color: Color(0xFF1D4ED8)),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 12),

        // Selected User Target Card + Temporary Password Setting
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.manage_accounts_rounded, size: 18, color: Color(0xFF0F2A4A)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Selected Account: ${_selectedTargetUser.displayName} (${_selectedTargetUser.email})',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
              if (targetLastReset != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Last Reset Status: $targetLastReset',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF059669),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const Text(
                '2. SET NEW / TEMPORARY PASSWORD FOR USER *',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _adminTempPwdCtrl,
                      decoration: InputDecoration(
                        hintText: 'Enter new or temporary password',
                        filled: true,
                        fillColor: Colors.white,
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _generateRandomTempPassword,
                    icon: const Icon(Icons.autorenew_rounded, size: 15),
                    label: const Text('Generate', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _adminTempPwdCtrl.text.trim()));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Temporary password copied to clipboard.')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: const Text('Copy', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      value: _adminRequireChangeOnNextLogin,
                      onChanged: (v) => setState(() => _adminRequireChangeOnNextLogin = v ?? true),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Require password change on next login',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  Expanded(
                    child: CheckboxListTile(
                      value: _adminNotifyUserByEmail,
                      onChanged: (v) => setState(() => _adminNotifyUserByEmail = v ?? true),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Email new credentials to user',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _handleAdminResetOtherUserPassword(sendResetLinkOnly: true),
                    icon: const Icon(Icons.mark_email_read_outlined, size: 15),
                    label: const Text(
                      'Send Recovery Link to User',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    key: const Key('admin_confirm_reset_user_password_btn'),
                    onPressed: () => _handleAdminResetOtherUserPassword(sendResetLinkOnly: false),
                    icon: const Icon(Icons.lock_reset_rounded, size: 16),
                    label: Text(
                      "Reset ${_selectedTargetUser.displayName.split(' ').first}'s Password",
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F2A4A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Recent Admin Password Reset Audit Trail
        const Text(
          'RECENT ADMIN PASSWORD RESET AUDIT LOG',
          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 4),
        Container(
          constraints: const BoxConstraints(maxHeight: 110),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: _adminAuditLogs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final log = _adminAuditLogs[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    const Icon(Icons.history_rounded, size: 14, color: Color(0xFF059669)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${log["timestamp"]} • ${log["targetName"]} (${log["targetEmail"]}) — ${log["action"]}',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF334155)),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildForgotPasswordFromLoginDialog(BuildContext context) {
    final matched = _matchedForgotAccount;
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F2A4A).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.lock_reset_rounded, color: Color(0xFF0F2A4A), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Forgot Password? — Self-Service Account Recovery',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'Reset your forgotten password to sign in to OUM | ORBIT',
                          style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_errorText != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Text(
                    _errorText!,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B), fontWeight: FontWeight.w600),
                  ),
                ),

              if (_successMessage != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF6EE7B7)),
                  ),
                  child: Text(
                    _successMessage!,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF065F46), fontWeight: FontWeight.w600),
                  ),
                ),

              const Text(
                '1. ENTER YOUR INSTITUTIONAL EMAIL, MATRIC NO., OR STAFF ID *',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _forgotIdentifierCtrl,
                      onChanged: (v) => setState(() => _resolveForgotAccount(v)),
                      decoration: InputDecoration(
                        hintText: 'e.g. sazrin.mohd@oum.edu.my or CGS-2026-PROP',
                        prefixIcon: const Icon(Icons.badge_outlined, size: 18),
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      _resolveForgotAccount(_forgotIdentifierCtrl.text);
                      setState(() {
                        _forgotOtpSent = true;
                        _errorText = null;
                        _successMessage =
                            '6-digit recovery OTP (849201) & reset link sent to ${_matchedForgotAccount?.email ?? _forgotIdentifierCtrl.text}.';
                      });
                    },
                    icon: const Icon(Icons.send_rounded, size: 15),
                    label: Text(_forgotOtpSent ? 'Resend OTP' : 'Send OTP'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
              if (matched != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_user_outlined, size: 16, color: Color(0xFF0F2A4A)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Matched Account: ${matched.displayName} (${matched.roleTitle}) • ${matched.email}',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),

              const Text(
                '2. VERIFICATION CODE (OTP) & NEW PASSWORD *',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _forgotOtpCtrl,
                decoration: InputDecoration(
                  labelText: '6-Digit Email Recovery OTP',
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _forgotNewPwdCtrl,
                obscureText: _obscureNew,
                decoration: InputDecoration(
                  labelText: 'New Password (min. 8 characters)',
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureNew ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                    onPressed: () => setState(() => _obscureNew = !_obscureNew),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _forgotConfirmPwdCtrl,
                obscureText: _obscureConfirm,
                decoration: InputDecoration(
                  labelText: 'Confirm New Password',
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                    onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () {
                      final target = _matchedForgotAccount ?? OrbitResetPasswordModal.allSystemAccounts.first;
                      _appendAdminAuditLog(
                        target: target,
                        actionLabel: 'User Requested Admin Password Reset Assistance from Login Page',
                      );
                      setState(() {
                        _errorText = null;
                        _successMessage =
                            'Admin Password Reset Request submitted to OUMGC Admin for ${target.displayName} (${target.email}).';
                      });
                    },
                    icon: const Icon(Icons.support_agent_rounded, size: 16),
                    label: const Text(
                      'Request Admin Password Reset',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(_forgotResetDone ? 'Return to Login' : 'Cancel'),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          if (_forgotNewPwdCtrl.text.trim().length < 8) {
                            setState(() {
                              _errorText = 'New password must be at least 8 characters.';
                            });
                            return;
                          }
                          if (_forgotNewPwdCtrl.text != _forgotConfirmPwdCtrl.text) {
                            setState(() {
                              _errorText = 'Confirmation password does not match.';
                            });
                            return;
                          }
                          final target = _matchedForgotAccount ?? OrbitResetPasswordModal.allSystemAccounts.first;
                          OrbitResetPasswordModal.setCustomPasswordForAccount(target, _forgotNewPwdCtrl.text.trim());
                          _appendAdminAuditLog(
                            target: target,
                            actionLabel: 'Self-Service Forgotten Password Reset Completed at Login Page',
                          );
                          setState(() {
                            _errorText = null;
                            _forgotResetDone = true;
                            _successMessage =
                                'Password successfully reset for ${target.displayName} (${target.email})! You may now sign in with your new password.';
                          });
                        },
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                        label: const Text('Reset Password Now', style: TextStyle(fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F2A4A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPolicyRow(String text, bool met) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(
            met ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 14,
            color: met ? const Color(0xFF059669) : const Color(0xFF94A3B8),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              color: met ? const Color(0xFF065F46) : const Color(0xFF64748B),
              fontWeight: met ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

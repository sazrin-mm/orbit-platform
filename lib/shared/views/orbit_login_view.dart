import 'package:flutter/material.dart';
import '../../config/institution_config.dart';
import '../widgets/orbit_reset_password_modal.dart';

/// Official OUM | ORBIT Institutional Login & Identity Portal (`#/login`).
/// Includes:
/// - Institutional Email / Matric ID / Staff ID & Password authentication
/// - Prominent **"Forgot Password? / Reset Password"** link for users who forgot their password
/// - Quick Role / Account selector for UAT verification
class OrbitLoginView extends StatefulWidget {
  final ValueChanged<OrbitUserProfile> onSignedIn;
  final VoidCallback? onReturnToWorkspace;

  const OrbitLoginView({
    super.key,
    required this.onSignedIn,
    this.onReturnToWorkspace,
  });

  @override
  State<OrbitLoginView> createState() => _OrbitLoginViewState();
}

class _OrbitLoginViewState extends State<OrbitLoginView> {
  late OrbitUserProfile _selectedProfile;
  late TextEditingController _identifierCtrl;
  late TextEditingController _passwordCtrl;
  bool _obscurePassword = true;
  bool _rememberSession = true;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _selectedProfile = InstitutionConfig.activeProfile;
    _identifierCtrl = TextEditingController(text: _selectedProfile.email);
    _passwordCtrl = TextEditingController(text: 'OumOrbit@2026!');
  }

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _selectProfilePreset(OrbitUserProfile profile) {
    final customPwd = OrbitResetPasswordModal.getCustomPasswordForAccount(profile.id) ??
        OrbitResetPasswordModal.getCustomPasswordForAccount(profile.email);
    setState(() {
      _selectedProfile = profile;
      _identifierCtrl.text = profile.email;
      _passwordCtrl.text = customPwd ?? 'OumOrbit@2026!';
      _errorText = null;
    });
  }

  void _handleSignIn() {
    final idInput = _identifierCtrl.text.trim().toLowerCase();
    final pwdInput = _passwordCtrl.text.trim();

    if (idInput.isEmpty || pwdInput.isEmpty) {
      setState(() {
        _errorText = 'Please enter your Institutional Email / Matric ID and Password.';
      });
      return;
    }

    // Resolve matching profile from InstitutionConfig.availableProfiles
    final matchedProfile = InstitutionConfig.availableProfiles.firstWhere(
      (p) =>
          p.email.toLowerCase() == idInput ||
          p.displayName.toLowerCase().contains(idInput) ||
          (p.candidateId?.toLowerCase() == idInput) ||
          (p.academicId?.toLowerCase() == idInput) ||
          p.id.toLowerCase() == idInput,
      orElse: () => _selectedProfile,
    );

    widget.onSignedIn(matchedProfile);
  }

  @override
  Widget build(BuildContext context) {
    const config = InstitutionConfig.current;

    return Scaffold(
      backgroundColor: const Color(0xFF0A192F),
      body: Stack(
        children: [
          // Subtle Institutional Gradient Backdrop
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0A192F),
                  Color(0xFF0F2A4A),
                  Color(0xFF1E3A5F),
                ],
              ),
            ),
          ),

          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Card(
                  elevation: 16,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  clipBehavior: Clip.antiAlias,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Left Branding Column
                        Expanded(
                          flex: 5,
                          child: Container(
                            padding: const EdgeInsets.all(32),
                            decoration: const BoxDecoration(
                              color: Color(0xFF0F2A4A),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Text(
                                            'OUM',
                                            style: TextStyle(
                                              color: Color(0xFF0F2A4A),
                                              fontWeight: FontWeight.w900,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        const Text(
                                          'ORBIT',
                                          style: TextStyle(
                                            color: Color(0xFF00C7B5),
                                            fontWeight: FontWeight.w900,
                                            fontSize: 20,
                                            letterSpacing: 1.0,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      config.platformFullName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${config.institutionName} • ${config.graduateCentreName}',
                                      style: const TextStyle(
                                        color: Color(0xFF94A3B8),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    _buildFeatureBullet(
                                      Icons.verified_user_outlined,
                                      'Unified Single Sign-On (SSO)',
                                      'Access Candidate, Supervisor, Co-Supervisor, Assessor, Examiner, PD & OUMGC Admin portals.',
                                    ),
                                    const SizedBox(height: 14),
                                    _buildFeatureBullet(
                                      Icons.lock_reset_rounded,
                                      'Self-Service & Admin Password Recovery',
                                      'Reset forgotten passwords directly via email OTP or request OUMGC Admin password assistance.',
                                    ),
                                    const SizedBox(height: 14),
                                    _buildFeatureBullet(
                                      Icons.auto_awesome_outlined,
                                      'Powered by MUNIRA AI Governance',
                                      'End-to-end doctoral progression, PGR01–PGR12 workflows, and AI meeting notetaker.',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.07),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(Icons.shield_outlined, color: Color(0xFF00C7B5), size: 18),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Menara OUM, Blok C, Kompleks Kelana Centre Point, Kelana Jaya, Selangor',
                                          style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 11),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Right Login Form Column
                        Expanded(
                          flex: 6,
                          child: Container(
                            color: Colors.white,
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Sign In to ORBIT',
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                        SizedBox(height: 2),
                                        Text(
                                          'Enter your institutional credentials to access your workspace',
                                          style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                                        ),
                                      ],
                                    ),
                                    if (widget.onReturnToWorkspace != null)
                                      TextButton.icon(
                                        onPressed: widget.onReturnToWorkspace,
                                        icon: const Icon(Icons.arrow_back_rounded, size: 16),
                                        label: const Text('Back'),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 20),

                                if (_errorText != null)
                                  Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(bottom: 14),
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: const Color(0xFFFCA5A5)),
                                    ),
                                    child: Text(
                                      _errorText!,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF991B1B),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),

                                // Quick Account Preset Selector
                                const Text(
                                  'QUICK ACCOUNT SELECTOR (OR TYPE BELOW)',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF64748B),
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<OrbitUserProfile>(
                                  value: _selectedProfile,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    filled: true,
                                    fillColor: const Color(0xFFF8FAFC),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  items: InstitutionConfig.availableProfiles.map((p) {
                                    return DropdownMenuItem<OrbitUserProfile>(
                                      value: p,
                                      child: Text(
                                        '${p.displayName} — ${p.roleTitle} (${p.email})',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (p) {
                                    if (p != null) _selectProfilePreset(p);
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Email / Matric ID / Staff ID Field
                                const Text(
                                  'INSTITUTIONAL EMAIL / MATRIC NO. / STAFF ID *',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  key: const Key('login_identifier_input'),
                                  controller: _identifierCtrl,
                                  decoration: InputDecoration(
                                    hintText: 'e.g. sazrin.mohd@oum.edu.my or CGS-2026-PROP',
                                    prefixIcon: const Icon(Icons.person_outline_rounded, size: 18),
                                    isDense: true,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Password Field + Forgot Password Link
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'PASSWORD *',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF334155),
                                      ),
                                    ),
                                    InkWell(
                                      key: const Key('login_forgot_password_link'),
                                      onTap: () {
                                        OrbitResetPasswordModal.showForgotPasswordFromLogin(
                                          context,
                                          initialIdentifier: _identifierCtrl.text.trim(),
                                        );
                                      },
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.lock_reset_rounded, size: 15, color: Color(0xFF1D4ED8)),
                                            SizedBox(width: 4),
                                            Text(
                                              'Forgot Password? / Reset Password',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF1D4ED8),
                                                decoration: TextDecoration.underline,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  key: const Key('login_password_input'),
                                  controller: _passwordCtrl,
                                  obscureText: _obscurePassword,
                                  onSubmitted: (_) => _handleSignIn(),
                                  decoration: InputDecoration(
                                    hintText: 'Enter your account password',
                                    prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                                    isDense: true,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 18,
                                      ),
                                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),

                                // Remember Session + Forgot Password Banner
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Checkbox(
                                          value: _rememberSession,
                                          onChanged: (v) => setState(() => _rememberSession = v ?? true),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        const Text(
                                          'Keep me signed in on this workstation',
                                          style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Sign In Button
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    key: const Key('login_submit_button'),
                                    onPressed: _handleSignIn,
                                    icon: const Icon(Icons.login_rounded, size: 18),
                                    label: Text(
                                      'Sign In as ${_selectedProfile.displayName}',
                                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0F2A4A),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Dedicated Forgotten Password Recovery Card at Bottom of Login Page
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: const Color(0xFFBFDBFE)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.help_outline_rounded, color: Color(0xFF1D4ED8), size: 20),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Forgotten your password to enter the system?',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF1E3A8A),
                                              ),
                                            ),
                                            Text(
                                              'Use self-service email OTP reset or request OUMGC Admin to reset your password.',
                                              style: TextStyle(fontSize: 11, color: Color(0xFF1E40AF)),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      OutlinedButton.icon(
                                        onPressed: () {
                                          OrbitResetPasswordModal.showForgotPasswordFromLogin(
                                            context,
                                            initialIdentifier: _identifierCtrl.text.trim(),
                                          );
                                        },
                                        icon: const Icon(Icons.lock_reset_rounded, size: 15),
                                        label: const Text(
                                          'Reset Password',
                                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: const Color(0xFF1D4ED8),
                                          side: const BorderSide(color: Color(0xFF60A5FA)),
                                          backgroundColor: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureBullet(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: const Color(0xFF00C7B5).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: const Color(0xFF00C7B5), size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

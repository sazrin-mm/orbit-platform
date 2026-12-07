import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../config/institution_config.dart';
import '../../design_system/orbit_colors.dart';
import '../services/shared_storage/shared_storage.dart';
import '../widgets/orbit_reset_password_modal.dart';

/// Prototype sign-in entry point for the existing ORBIT workspaces.
class OrbitLoginView extends StatefulWidget {
  const OrbitLoginView({
    super.key,
    this.onSignedIn,
    this.onReturnToWorkspace,
    this.onAuthenticate,
    this.onRegister,
    this.notice,
    this.demoAccounts = const {},
  });

  final ValueChanged<OrbitUserProfile>? onSignedIn;
  final VoidCallback? onReturnToWorkspace;
  final Future<String?> Function(
    String identifier,
    String password,
    bool remember,
  )?
  onAuthenticate;
  final VoidCallback? onRegister;
  final String? notice;
  final Map<String, String> demoAccounts;

  @override
  State<OrbitLoginView> createState() => _OrbitLoginViewState();
}

class _OrbitLoginViewState extends State<OrbitLoginView> {
  static const _rememberedDemoAccount = 'orbit_login_remembered_demo_account';

  final _form = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  late OrbitUserProfile _demoAccount;
  bool _hidePassword = true;
  bool _remember = false;
  bool _busy = false;
  String? _failure;
  bool get _isMock => widget.onAuthenticate == null;

  @override
  void initState() {
    super.initState();
    _demoAccount = InstitutionConfig.activeProfile;
    if (!_isMock) return;
    final remembered = SharedStorageService.getString(_rememberedDemoAccount);
    for (final profile in InstitutionConfig.availableProfiles) {
      if (profile.id == remembered) {
        _demoAccount = profile;
        _identifier.text = profile.email;
        _remember = true;
        break;
      }
    }
  }

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  OrbitUserProfile? _matchingDemoAccount(String identifier) {
    final normalized = identifier.trim().toLowerCase();
    final matches = InstitutionConfig.availableProfiles
        .where(
          (profile) => [
            profile.email,
            profile.candidateId,
            profile.academicId,
            profile.id,
          ].any((value) => value?.toLowerCase() == normalized),
        )
        .toList();
    return matches.contains(_demoAccount) ? _demoAccount : matches.singleOrNull;
  }

  Future<void> _signIn() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) return;
    if (widget.onAuthenticate case final authenticate?) {
      setState(() {
        _busy = true;
        _failure = null;
      });
      final error = await authenticate(
        _identifier.text.trim(),
        _password.text,
        _remember,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = error;
        if (error == null) _password.clear();
      });
      return;
    }
    final profile = _matchingDemoAccount(_identifier.text);
    if (profile != null) _openWorkspace(profile);
  }

  void _openWorkspace(OrbitUserProfile profile) {
    if (_remember) {
      SharedStorageService.setString(_rememberedDemoAccount, profile.id);
    } else {
      SharedStorageService.remove(_rememberedDemoAccount);
    }
    _password.clear();
    widget.onSignedIn?.call(profile);
  }

  Future<void> _showRegistrationNotice() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Create an account'),
      content: const Text(
        'Account registration is not available in this preview.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Future<void> _showRecoveryNotice() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Forgot Password?'),
      content: const Text(
        'Recovery email is unavailable in this development environment. '
        'Contact the development administrator for help with a synthetic account.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OrbitColors.sidebarBackground,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [OrbitColors.sidebarBackground, Color(0xFF193766)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final padding = constraints.maxWidth < 560 ? 16.0 : 32.0;
              final form = _buildForm(wide ? 36 : 20);
              return SingleChildScrollView(
                padding: EdgeInsets.all(padding),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, constraints.maxHeight - 2 * padding),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: wide ? 1040 : 560),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFF132F55),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x40000000),
                              blurRadius: 48,
                              offset: Offset(0, 20),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: wide
                              ? Row(
                                  children: [
                                    const Expanded(
                                      flex: 4,
                                      child: _LoginBranding(compact: false),
                                    ),
                                    Expanded(flex: 5, child: form),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const _LoginBranding(compact: true),
                                    form,
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildForm(double padding) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: OrbitColors.surface,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Sign in', style: text.headlineMedium),
              const SizedBox(height: 8),
              Text(
                _isMock
                    ? 'Prototype access. Use a demo account and a test password.'
                    : 'Development access. Use a synthetic account.',
                style: text.bodyMedium?.copyWith(
                  color: OrbitColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              if (widget.notice case final notice?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Semantics(liveRegion: true, child: Text(notice)),
                ),
              TextFormField(
                key: const Key('login_identifier_input'),
                controller: _identifier,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: _isMock
                      ? 'Email Address / Student ID'
                      : 'Username, email or student ID',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return _isMock
                        ? 'Enter an email address or student ID.'
                        : 'Enter your username, email or student ID.';
                  }
                  return _isMock && _matchingDemoAccount(value) == null
                      ? 'Choose a demo account or enter its email or student ID.'
                      : null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('login_password_input'),
                controller: _password,
                obscureText: _hidePassword,
                autocorrect: false,
                enableSuggestions: false,
                enableIMEPersonalizedLearning: false,
                textInputAction: TextInputAction.go,
                onFieldSubmitted: (_) => _signIn(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: _hidePassword ? 'Show password' : 'Hide password',
                    onPressed: () =>
                        setState(() => _hidePassword = !_hidePassword),
                    icon: Icon(
                      _hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? (_isMock
                          ? 'Enter a test password.'
                          : 'Enter your password.')
                    : null,
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: _remember,
                        semanticLabel: 'Remember Me',
                        onChanged: (value) =>
                            setState(() => _remember = value ?? false),
                      ),
                      Flexible(
                        child: GestureDetector(
                          onTap: () => setState(() => _remember = !_remember),
                          child: const Text('Remember Me'),
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    key: const Key('login_forgot_password_link'),
                    onPressed: !_isMock
                        ? _showRecoveryNotice
                        : () =>
                              OrbitResetPasswordModal.showForgotPasswordFromLogin(
                                context,
                                initialIdentifier: _identifier.text.trim(),
                              ),
                    child: const Text('Forgot Password?'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_failure case final message?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      message,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              FilledButton(
                key: const Key('login_submit_button'),
                onPressed: _busy ? null : _signIn,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(_busy ? 'Signing in…' : 'Sign In'),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  onPressed: _busy
                      ? null
                      : (widget.onRegister ?? _showRegistrationNotice),
                  child: const Text('Create Account'),
                ),
              ),
              if (!_isMock && widget.demoAccounts.isNotEmpty)
                ExpansionTile(
                  title: const Text('Demo Accounts'),
                  children: [
                    for (final account in widget.demoAccounts.entries)
                      ListTile(
                        title: Text(account.key),
                        subtitle: Text(account.value),
                        onTap: _busy ? null : () {
                          _identifier.text = account.key;
                          _password.clear();
                        },
                      ),
                  ],
                ),
              if (_isMock) const Divider(height: 24),
              if (_isMock)
                ExpansionTile(
                  title: const Text('Demo accounts'),
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  children: [
                    DropdownButtonFormField<OrbitUserProfile>(
                      initialValue:
                          InstitutionConfig.availableProfiles.contains(
                            _demoAccount,
                          )
                          ? _demoAccount
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Demo account',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final profile
                            in InstitutionConfig.availableProfiles)
                          DropdownMenuItem(
                            value: profile,
                            child: Text(
                              '${profile.displayName} · ${profile.roleTitle}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (profile) {
                        if (profile == null) return;
                        setState(() {
                          _demoAccount = profile;
                          _identifier.text = profile.email;
                          _password.clear();
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: () => _openWorkspace(_demoAccount),
                        child: const Text('Continue as demo account'),
                      ),
                    ),
                  ],
                ),
              if (widget.onReturnToWorkspace != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: widget.onReturnToWorkspace,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Return to workspace'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginBranding extends StatelessWidget {
  const _LoginBranding({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.all(compact ? 24 : 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 60,
            constraints: const BoxConstraints(minWidth: 64, maxWidth: 132),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: OrbitColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Image.asset(
              InstitutionConfig.current.logoAssetPath,
              semanticLabel: 'Open University Malaysia',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Center(
                child: Text(
                  'OUM',
                  semanticsLabel: 'OUM logo placeholder',
                  style: text.titleLarge?.copyWith(
                    color: const Color(0xFF132F55),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: compact ? 16 : 34),
          Container(width: 38, height: 3, color: OrbitColors.sunset),
          const SizedBox(height: 14),
          Text(
            'ORBIT – OUM Graduate Centre',
            style: (compact ? text.headlineSmall : text.displaySmall)?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              height: 1.12,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Postgraduate research and supervision portal',
            style: text.bodyLarge?.copyWith(color: const Color(0xFFD6E4F7)),
          ),
        ],
      ),
    );
  }
}

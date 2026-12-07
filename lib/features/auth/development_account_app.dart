import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:orbit_registration/registration_rules.dart';

import '../../config/institution_config.dart';
import '../../design_system/orbit_theme.dart';
import '../../shared/views/orbit_login_view.dart';
import '../../shared/widgets/orbit_card.dart';
import 'development_account_api.dart';
import 'doctoral_workspace.dart';

class DevelopmentAccountApp extends StatefulWidget {
  const DevelopmentAccountApp({
    super.key, this.client, this.openWorkspace, this.openDoctoralWorkspace,
  });

  final http.Client? client;
  final Widget Function(OrbitUserProfile, WidgetBuilder, VoidCallback)?
  openWorkspace;
  final Widget Function(DoctoralWorkspace, VoidCallback)? openDoctoralWorkspace;

  @override
  State<DevelopmentAccountApp> createState() => _DevelopmentAccountAppState();
}

class _DevelopmentAccountAppState extends State<DevelopmentAccountApp> {
  late final _api = DevelopmentAccountApi(widget.client ?? http.Client());
  Map<String, dynamic>? _profile;
  OrbitUserProfile? _orbitProfile;
  DoctoralWorkspace? _doctoralProfile;
  bool _registration = false;

  bool _busy = false;
  String? _notice;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<String?> _signIn(
    String identifier,
    String password,
    bool remember,
  ) async {
    try {
      final profile = await _api.signIn(identifier, password, remember);
      DoctoralWorkspace? doctoralProfile;
      if (widget.openDoctoralWorkspace != null) {
        try {
          doctoralProfile = DoctoralWorkspace(await _api.doctoralWorkspace());
        } on Object catch (error) {
          try {
            await _api.signOut();
          } on AccountApiException {
            // The API adapter clears the local token even if revocation fails.
          }
          return error is AccountApiException
              ? error.message
              : 'The verified doctoral workspace response was invalid.';
        }
      }
      if (mounted)
        setState(() {
          _profile = profile;
          _notice = null;
          _orbitProfile = widget.openDoctoralWorkspace == null
              ? _resolveProfile(profile) : null;
          _doctoralProfile = doctoralProfile;
        });
      return null;
    } on AccountApiException catch (error) {
      return error.message;
    }
  }

  OrbitUserProfile? _resolveProfile(Map<String, dynamic> account) {
    if (account['role'] != 'member' ||
        account['orbitProfileId'] != account['username']) return null;
    return InstitutionConfig.availableProfiles
        .where((profile) => profile.id == account['orbitProfileId'])
        .singleOrNull;
  }

  bool _endsSession(AccountApiException error) => const {
    'session_expired',
    'pending_approval',
    'account_disabled',
  }.contains(error.code);

  void _loggedOut(String? notice) {
    setState(() {
      _profile = null;
      _orbitProfile = null;
      _doctoralProfile = null;

      _notice = notice;
    });
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await _api.signOut();
      if (mounted) _loggedOut(null);
    } on AccountApiException catch (error) {
      if (mounted) {
        _loggedOut(
          _endsSession(error) ? null : 'Signed out on this device. The server could not confirm session revocation.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final doctoralProfile = _doctoralProfile;
    if (doctoralProfile != null) {
      return widget.openDoctoralWorkspace!(doctoralProfile, _signOut);
    }
    final profile = _orbitProfile;
    final openWorkspace = widget.openWorkspace;
    if (profile != null && openWorkspace != null) {
      return openWorkspace(profile, (_) => _accountPage(), _signOut);
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ORBIT – OUM Graduate Centre',
      theme: OrbitTheme.lightTheme,
      builder: OrbitTheme.textScaleBuilder,
      home: _profile == null
          ? (_registration
                ? _AccountForm(
                    title: 'Create your ORBIT account',
                    submitLabel: 'Create account',
                    description: 'Use fictional details for this development account. Workspace access requires separate approval.',
                    fields: const [
                      ('fullName', 'Full name'),
                      ('email', 'Email address'),
                      ('username', 'Username'),
                      ('contact', 'Mobile number'),
                      (
                        'claimedId',
                        'Synthetic student or staff ID, if applicable',
                      ),
                      ('password', 'Password'),
                      ('confirm', 'Confirm password'),
                    ],
                    registration: true,
                    onBack: () => setState(() => _registration = false),
                    submit: (fields) async {
                      await _api.register(fields);
                      if (mounted)
                        setState(() {
                          _registration = false;
                          _notice =
                              'Synthetic account created. You can sign in now.';
                        });
                    },
                  )
                : OrbitLoginView(
                    onAuthenticate: _signIn,
                    onRegister: () => setState(() => _registration = true),
                    notice: _notice,
                    demoAccounts: {
                      if (widget.openDoctoralWorkspace == null)
                        for (final profile in InstitutionConfig.availableProfiles)
                          profile.id: '${profile.displayName} · ${profile.roleTitle}',
                    },
                  ))
          : Scaffold(
              appBar: AppBar(title: const Text('ORBIT')),
              body: _AccountBody(
                child: OrbitCard(
                  title: 'Identity verification pending',
                  child: Column(
                    children: [
                      const Text('This account has no verified ORBIT persona or workspace permissions.'),
                      TextButton(onPressed: _busy ? null : _signOut, child: const Text('Sign Out')),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _accountPage({bool showSignOut = false}) => Scaffold(
    appBar: AppBar(
      title: const Text('My Profile'),
      actions: [
        if (showSignOut)
          IconButton(
            tooltip: 'Sign Out',
            onPressed: _busy ? null : _signOut,
            icon: const Icon(Icons.logout),
          ),
      ],
    ),
    body: _OwnAccountProfile(
      initial: _profile!,
      identity: _orbitProfile,
      api: _api,
      onUpdate: (value) => _profile = value,
      onSessionEnded: (message) {
        if (mounted) _loggedOut(message);
      },
    ),
  );
}

class _OwnAccountProfile extends StatefulWidget {
  const _OwnAccountProfile({
    required this.initial,
    required this.identity,
    required this.api,
    required this.onUpdate,
    required this.onSessionEnded,
  });
  final Map<String, dynamic> initial;
  final OrbitUserProfile? identity;
  final DevelopmentAccountApi api;
  final ValueChanged<Map<String, dynamic>> onUpdate;
  final ValueChanged<String> onSessionEnded;

  @override
  State<_OwnAccountProfile> createState() => _OwnAccountProfileState();
}

class _OwnAccountProfileState extends State<_OwnAccountProfile> {
  late var _profile = widget.initial;

  @override
  Widget build(BuildContext context) => _ProfilePage(
    profile: {
      ..._profile,
      if (widget.identity case final identity?)
        'orbitIdentity': identity.displayName,
    },
    save: (name, contact) async {
      final updated = await widget.api.update(name, contact);
      if (!mounted) return;
      setState(() => _profile = updated);
      widget.onUpdate(updated);
    },
    change: (current, password, confirm) async {
      await widget.api.changePassword(current, password, confirm);
      if (mounted) widget.onSessionEnded('Password changed. Sign in again.');
    },
    onSessionEnded: widget.onSessionEnded,
  );
}

class _AccountBody extends StatelessWidget {
  const _AccountBody({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: child,
        ),
      ),
    ),
  );
}

class _AccountForm extends StatefulWidget {
  const _AccountForm({
    required this.title,
    required this.submitLabel,
    required this.fields,
    required this.submit,
    this.onBack,
    this.description,
    this.initial = const {},
    this.registration = false,
    this.onSessionEnded,
  });
  final String title;
  final String submitLabel;
  final String? description;
  final List<(String, String)> fields;
  final Map<String, String> initial;
  final bool registration;
  final Future<void> Function(Map<String, Object>) submit;
  final VoidCallback? onBack;
  final ValueChanged<String>? onSessionEnded;

  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  final _form = GlobalKey<FormState>();
  final _emailField = GlobalKey<FormFieldState<String>>();
  static final _programmeCode = RegExp(r'^(.*?) \(((?:[^()]|\([^()]*\))+)\)$');
  static const _facultyColors = {
    'FBM': Color(0xFF244C90),
    'FSSH': Color(0xFF903954),
    'FoE': Color(0xFF306238),
    'FTAS': Color(0xFF81511B),
    'FCA': Color(0xFF12666B),
  };
  late final _controllers = {
    for (final (key, _) in widget.fields)
      key: TextEditingController(text: widget.initial[key]),
  };
  String? _category;
  String? _faculty;
  String? _programme;
  String? _message;
  bool _busy = false;

  bool get _showAffiliation => _category == 'student' || _category == 'external';

  bool _secret(String key) =>
      const {'current', 'password', 'confirm'}.contains(key);

  String? _validate(String key, String? raw) {
    final value = raw ?? '';
    if (key == 'claimedId') {
      if (value.trim().isEmpty) {
        return _category == 'student' || _category == 'staff'
            ? 'Enter a synthetic ID.'
            : null;
      }
      return RegExp(r'^SYN-[A-Z0-9-]{2,35}$')
              .hasMatch(value.trim().toUpperCase())
          ? null
          : 'Use a synthetic ID beginning with SYN-.';
    }
    if (value.trim().isEmpty) return 'Required.';
    if (key == 'email') {
      if (!validRegistrationEmail(value, 'external')) {
        return 'Enter a valid email address.';
      }
      if (_category != null && !validRegistrationEmail(value, _category!)) {
        return 'Change this to an @oum.edu.my email address to continue.';
      }
    }
    if (key == 'username' &&
        !RegExp(r'^[a-z][a-z0-9_.-]{2,31}$')
            .hasMatch(value.trim().toLowerCase())) {
      return 'Use 3–32 letters, digits, dots, hyphens or underscores, starting with a letter.';
    }
    if (key == 'contact' &&
        normalizeMalaysianMobile(value) == null &&
        (widget.registration || !legacyScenarioContact.hasMatch(value.trim()))) {
      return 'Enter a Malaysian mobile number beginning with 01 or +601.';
    }
    if (key == 'password' &&
        (value.runes.length < 12 || utf8.encode(value).length > 72)) {
      return 'Use at least 12 characters and at most 72 UTF-8 bytes.';
    }
    if (key == 'confirm' && value != _controllers['password']?.text) {
      return 'Passwords do not match.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.submit({
        for (final entry in _controllers.entries) entry.key: entry.value.text,
        if (widget.registration) 'category': _category!,
        if (_faculty case final faculty?) 'facultyDepartment': faculty,
        if (_programme case final programme?) 'programme': programme,
      });
      if (mounted) setState(() => _message = 'Changes saved.');
    } on AccountApiException catch (error) {
      if (!mounted) return;
      if (const {
            'session_expired',
            'account_disabled',
            'pending_approval',
          }.contains(error.code) &&
          widget.onSessionEnded != null) {
        widget.onSessionEnded!(error.message);
      } else {
        setState(() => _message = error.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _field(String key, String label) => TextFormField(
    key: key == 'email' ? _emailField : null,
    controller: _controllers[key],
    enabled: !_busy,
    obscureText: _secret(key),
    autocorrect: false,
    enableSuggestions: !_secret(key),
    autovalidateMode: key == 'email'
        ? AutovalidateMode.onUserInteraction
        : AutovalidateMode.disabled,
    keyboardType: switch (key) {
      'email' => TextInputType.emailAddress,
      'contact' => TextInputType.phone,
      _ => TextInputType.text,
    },
    decoration: InputDecoration(
      labelText: label,
      helperText: switch (key) {
        'email' when _category != null && _category != 'external' =>
          'Use your @oum.edu.my email address.',
        'contact' when widget.registration => 'Use 01 or +601 format.',
        _ => null,
      },
    ),
    validator: (value) => _validate(key, value),
  );

  void _selectCategory(String? value) {
    setState(() {
      _category = value;
      if (!_showAffiliation) {
        _faculty = null;
        _programme = null;
      }
    });
    if (_controllers['email']!.text.trim().isNotEmpty) {
      _emailField.currentState?.validate();
    }
  }

  (String, String?) _programmeLabel(String programme) {
    final parts = _programmeCode.firstMatch(programme);
    return (parts?.group(1) ?? programme, parts?.group(2));
  }

  Color? _programmeColor(String programme) => switch (programme.split(' ').first) {
    'Doctor' => const Color(0xFF663D96),
    'Master' || 'Sarjana' => const Color(0xFF205692),
    'Postgraduate' => const Color(0xFF80520C),
    _ => null,
  };

  Widget _option(
    (String, String?) option, {
    Color? badgeColor,
    bool selected = false,
  }) {
    final (name, code) = option;
    final text = Text(
      name,
      maxLines: selected ? 1 : null,
      overflow: selected ? TextOverflow.ellipsis : null,
    );
    if (code == null) return text;

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = badgeColor ?? colors.onSecondaryContainer;
    final background = badgeColor == null
        ? colors.secondaryContainer
        : Color.alphaBlend(badgeColor.withValues(alpha: 0.11), colors.surface);
    return Row(
      children: [
        Expanded(child: text),
        const SizedBox(width: 10),
        DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            child: Text(
              code,
              style: theme.textTheme.labelSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dropdown({
    Key? key,
    required String label,
    required String? value,
    required Map<String, (String, String?)> options,
    required ValueChanged<String?> onChanged,
    Color? Function(String)? badgeColor,
    String? hint,
    FormFieldValidator<String>? validator,
  }) => DropdownButtonFormField<String>(
    key: key,
    initialValue: value,
    isExpanded: true,
    itemHeight: null,
    decoration: InputDecoration(labelText: label, helperText: hint),
    selectedItemBuilder: (context) => [
      for (final option in options.entries)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: _option(
            option.value,
            badgeColor: badgeColor?.call(option.key),
            selected: true,
          ),
        ),
    ],
    items: [
      for (final option in options.entries)
        DropdownMenuItem(
          value: option.key,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: _option(option.value, badgeColor: badgeColor?.call(option.key)),
          ),
        ),
    ],
    validator: validator,
    onChanged: _busy || options.isEmpty ? null : onChanged,
  );

  List<Widget> _affiliationFields() {
    final programmes = registrationFaculties[_faculty]?.$2 ?? const <String>[];
    return [
      _dropdown(
        label: 'Faculty (optional)',
        badgeColor: (faculty) => _facultyColors[faculty],
        value: _faculty ?? '',
        options: {
          '': ('No faculty selected', null),
          for (final entry in registrationFaculties.entries)
            entry.key: (entry.value.$1, entry.key),
        },
        onChanged: (value) => setState(() {
          _faculty = value == '' ? null : value;
          _programme = null;
        }),
      ),
      _dropdown(
        key: ValueKey(_faculty),
        label: 'Programme (optional)',
        badgeColor: _programmeColor,
        value: programmes.isEmpty ? null : _programme ?? '',
        options: {
          if (programmes.isNotEmpty) '': ('No programme selected', null),
          for (final programme in programmes)
            programme: _programmeLabel(programme),
        },
        onChanged: (value) => setState(() {
          _programme = value == '' ? null : value;
        }),
        hint: _faculty == null
            ? 'Select a faculty first.'
            : programmes.isEmpty
            ? 'Programme choices are not available for this faculty yet.'
            : null,
      ),
    ];
  }

  Widget _section(String title, List<Widget> fields) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 16),
      ...fields.map((field) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: field,
      )),
    ],
  );

  Widget _formBody() => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.registration) ...[
          _section('Personal details', [
            _dropdown(
              label: 'Requested user category',
              value: _category,
              options: const {
                'admin': ('Admin', null),
                'student': ('Student', null),
                'staff': ('Staff', null),
                'external': ('External applicant', null),
              },
              onChanged: _selectCategory,
              validator: (value) =>
                  value == null ? 'Select a user category.' : null,
            ),
            for (final (key, label) in widget.fields)
              if (!const {'username', 'password', 'confirm'}.contains(key))
                _field(key, label),
          ]),
          if (_showAffiliation) ...[
            const Divider(height: 32),
            _section('Academic affiliation', _affiliationFields()),
          ],
          const Divider(height: 32),
          _section('Sign-in details', [
            for (final (key, label) in widget.fields)
              if (const {'username', 'password', 'confirm'}.contains(key))
                _field(key, label),
          ]),
        ] else
          for (final (key, label) in widget.fields)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _field(key, label),
            ),
        if (_message case final message?)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(liveRegion: true, child: Text(message)),
          ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy && widget.registration ? 'Creating account…' : widget.submitLabel),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!widget.registration) {
      return OrbitCard(
        title: widget.title,
        subtitle: widget.description,
        child: _formBody(),
      );
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        title: const Text('ORBIT  |  OUM Graduate Centre'),
      ),
      body: _AccountBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _busy ? null : widget.onBack,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Back to sign in'),
              ),
            ),
            const SizedBox(height: 12),
            OrbitCard(
              title: widget.title,
              subtitle: widget.description,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _formBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({
    super.key,
    required this.profile,
    required this.save,
    required this.change,
    required this.onSessionEnded,
  });
  final Map<String, dynamic> profile;
  final Future<void> Function(String, String) save;
  final Future<void> Function(String, String, String) change;
  final ValueChanged<String> onSessionEnded;

  @override
  Widget build(BuildContext context) => _AccountBody(
    child: Column(
      children: [
        OrbitCard(
          title: 'My Profile',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (key, label) in const [
                ('fullName', 'Full name'),
                ('username', 'Username'),
                ('email', 'Email'),
                ('id', 'User ID'),
                ('role', 'Assigned role'),
                ('status', 'Account status'),
                ('category', 'Requested category'),
                ('verifiedId', 'Verified synthetic ID'),
                ('orbitIdentity', 'ORBIT demo identity'),
                ('facultyDepartment', 'Self-reported faculty or department'),
                ('programme', 'Self-reported programme'),
              ])
                if (profile[key] != null) Text('$label · ${profile[key]}'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _AccountForm(
          title: 'Personal details',
          submitLabel: 'Save profile',
          initial: {
            'displayName': profile['displayName'] as String,
            'contact': profile['contact'] as String,
          },
          fields: const [
            ('displayName', 'Display name'),
            ('contact', 'Mobile number'),
          ],
          submit: (fields) => save(
            fields['displayName'] as String,
            fields['contact'] as String,
          ),
          onSessionEnded: onSessionEnded,
        ),
        const SizedBox(height: 16),
        _AccountForm(
          title: 'Change Password',
          submitLabel: 'Change password',
          fields: const [
            ('current', 'Current password'),
            ('password', 'New password'),
            ('confirm', 'Confirm new password'),
          ],
          submit: (fields) => change(
            fields['current'] as String,
            fields['password'] as String,
            fields['confirm'] as String,
          ),
          onSessionEnded: onSessionEnded,
        ),
      ],
    ),
  );
}

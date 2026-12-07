import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../data/supervision_read_repository.dart';

export '../../data/supervision_read_repository.dart' show SupervisionSurface;

/// Tokens are kept in memory and scoped to the selected development workspace.
class SyntheticSupervisionSession {
  SyntheticSupervisionSession(this.repository);

  final SupervisionReadRepository repository;
  final _tokens = {
    for (final surface in SupervisionSurface.values)
      surface: ValueNotifier<String?>(null),
  };

  ValueNotifier<String?> tokenFor(SupervisionSurface surface) =>
      _tokens[surface]!;

  void clear() {
    for (final token in _tokens.values) {
      token.value = null;
    }
  }

  void dispose() {
    for (final token in _tokens.values) {
      token.dispose();
    }
  }
}

class SyntheticSupervisionPanel extends StatefulWidget {
  const SyntheticSupervisionPanel({
    super.key,
    required this.session,
    required this.surface,
    required this.title,
    this.onOpenWorkspace,
  });

  final SyntheticSupervisionSession session;
  final SupervisionSurface surface;
  final String title;
  final VoidCallback? onOpenWorkspace;

  @override
  State<SyntheticSupervisionPanel> createState() =>
      _SyntheticSupervisionPanelState();
}

class _SyntheticSupervisionPanelState extends State<SyntheticSupervisionPanel> {
  final _entry = TextEditingController();
  final _tokenFormat = RegExp(r'^[0-9a-f]{64}$');
  late final ValueNotifier<String?> _token;
  Future<({String name, SupervisionPage page})>? _load;
  String? _inputError;
  String? _selected;

  SupervisionReadRepository get _repository => widget.session.repository;

  @override
  void initState() {
    super.initState();
    _token = widget.session.tokenFor(widget.surface)
      ..addListener(_tokenChanged);
    _firstPage();
  }

  void _firstPage() {
    final token = _token.value;
    _selected = null;
    _load = token == null ? null : _fetch(token);
  }

  void _tokenChanged() => setState(_firstPage);

  Future<({String name, SupervisionPage page})> _fetch(String token) async {
    final name = await _repository.displayName(token);
    if (!mounted || _token.value != token) {
      throw SupervisionReadFailure.unauthorized;
    }
    final page = await _repository.read(widget.surface, token);
    return (name: name, page: page);
  }

  void _connect() {
    final token = _entry.text.trim();
    if (token.length != 64 || !_tokenFormat.hasMatch(token)) {
      setState(
        () => _inputError = 'Enter a 64-character synthetic development token.',
      );
      return;
    }
    _entry.clear();
    _inputError = null;
    _token.value = token;
  }

  @override
  void dispose() {
    _token.removeListener(_tokenChanged);
    _entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();
    return OrbitCard(
      title: widget.title,
      subtitle: 'Synthetic development data · read-only',
      child: _token.value == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _entry,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: 'Synthetic development token',
                    errorText: _inputError,
                  ),
                  onSubmitted: (_) => _connect(),
                ),
                const SizedBox(height: OrbitSpacing.sm),
                FilledButton(onPressed: _connect, child: const Text('Connect')),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextButton(
                  onPressed: () => _token.value = null,
                  child: const Text('Disconnect synthetic session'),
                ),
                FutureBuilder<({String name, SupervisionPage page})>(
                  future: _load,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    if (snapshot.hasError) return _failure(snapshot.error);
                    final result = snapshot.requireData;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (_selected != null)
                          TextButton(
                            onPressed: () => setState(_firstPage),
                            child: const Text('Back to supervisees'),
                          ),
                        if (result.page.items.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: OrbitSpacing.md,
                            ),
                            child: Text(
                              'No active doctoral supervision records.',
                            ),
                          )
                        else ...[
                          Text('${result.page.total} supervision records'),
                          for (final item in result.page.items)
                            Material(
                              type: MaterialType.transparency,
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  widget.surface == SupervisionSurface.candidate
                                      ? item.supervisorName ??
                                            item.candidateName
                                      : item.candidateName,
                                ),
                                subtitle: Text(
                                  [
                                    item.programme,
                                    item.roles.join(', '),
                                    if (widget.surface ==
                                            SupervisionSurface.monitoring &&
                                        item.supervisorName != null)
                                      item.supervisorName!,
                                  ].join(' · '),
                                ),
                                onTap:
                                    widget.surface ==
                                        SupervisionSurface.supervisor
                                    ? () => _openDetail(result, item.id)
                                    : null,
                              ),
                            ),
                        ],
                        if (result.page.nextAfter case final next?)
                          TextButton(
                            onPressed: () => _nextPage(result.name, next),
                            child: const Text('Next page'),
                          ),
                        if (widget.onOpenWorkspace != null)
                          TextButton(
                            onPressed: widget.onOpenWorkspace,
                            child: const Text('Open candidate supervision'),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
    );
  }

  void _nextPage(String name, String after) {
    final token = _token.value;
    if (token == null) return;
    setState(() {
      _selected = null;
      _load = _repository
          .read(widget.surface, token, after: after)
          .then((page) => (name: name, page: page));
    });
  }

  Future<void> _openDetail(
    ({String name, SupervisionPage page}) result,
    String id,
  ) async {
    final token = _token.value;
    if (token == null) return;
    _selected = id;
    final future = _repository.supervisee(token, id);
    setState(() {
      _load = future.then((row) {
        if (_selected != id) return result;
        return (
          name: result.name,
          page: (items: [row], total: 1, nextAfter: null),
        );
      });
    });
  }

  Widget _failure(Object? error) {
    final message = switch (error) {
      SupervisionReadFailure.unauthorized =>
        'This synthetic token does not grant access to this workspace.',
      SupervisionReadFailure.notFound =>
        'The requested supervision record was not found.',
      SupervisionReadFailure.invalidResponse =>
        'The supervision API returned an unexpected response.',
      _ => 'The supervision API is unavailable.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message),
        TextButton(
          onPressed: () => setState(_firstPage),
          child: const Text('Retry'),
        ),
      ],
    );
  }
}

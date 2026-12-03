import 'package:aihubi/core/ai/ai_providers.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/presentation/catalog_state.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the sheet that saves an API key or endpoint for [credential].
Future<void> showCredentialSheet(
  BuildContext context,
  ProviderCredential credential,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => CredentialSheet(credential: credential),
  );
}

/// Bottom sheet for entering a secret key or a self-hosted endpoint.
///
/// Stateful because it owns a [TextEditingController].
class CredentialSheet extends ConsumerStatefulWidget {
  const CredentialSheet({super.key, required this.credential});

  final ProviderCredential credential;

  @override
  ConsumerState<CredentialSheet> createState() => _CredentialSheetState();
}

class _CredentialSheetState extends ConsumerState<CredentialSheet> {
  static const _minKeyLength = 8;

  final _controller = TextEditingController();
  var _obscure = true;
  var _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final credential = widget.credential;
    if (credential is EndpointCredential) {
      _obscure = false;
      _prefillEndpoint(credential);
    }
  }

  Future<void> _prefillEndpoint(EndpointCredential credential) async {
    final stored = await ref
        .read(credentialStoreProvider)
        .readEndpoint(credential.owner);
    if (!mounted) return;
    _controller.text = stored ?? credential.defaultEndpoint;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(String value) {
    final trimmed = value.trim();
    switch (widget.credential) {
      case ApiKeyCredential():
        if (trimmed.length < _minKeyLength) return 'That key looks too short.';
        if (trimmed.contains(RegExp(r'\s'))) return 'Keys never contain spaces.';
        return null;
      case EndpointCredential():
        final uri = Uri.tryParse(trimmed);
        final valid =
            uri != null &&
            (uri.scheme == 'http' || uri.scheme == 'https') &&
            uri.host.isNotEmpty;
        return valid ? null : 'Use a full address like http://localhost:11434';
      case NoCredential():
        return null;
    }
  }

  Future<void> _save() async {
    final value = _controller.text.trim();
    final error = _validate(value);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    final store = ref.read(credentialStoreProvider);
    final credential = widget.credential;
    try {
      switch (credential) {
        case ApiKeyCredential(:final owner):
          await store.writeApiKey(owner, value);
          ref.invalidate(credentialStateProvider(owner));
        case EndpointCredential(:final owner):
          await store.writeEndpoint(owner, value);
          ref.invalidate(credentialStateProvider(owner));
          ref.invalidate(capabilityCatalogProvider);
        case NoCredential():
          break;
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save to secure storage on this device.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final credential = widget.credential;

    final (title, description, hint) = switch (credential) {
      ApiKeyCredential(:final ownerName, :final keyPrefixHint) => (
        'Add your $ownerName key',
        'The key is stored in this device\'s secure keystore and only sent '
            'to $ownerName.',
        keyPrefixHint == null ? 'Paste key' : '$keyPrefixHint…',
      ),
      EndpointCredential(:final ownerName, :final defaultEndpoint) => (
        '$ownerName address',
        'Where your Ollama server listens. On an Android emulator, use '
            'http://10.0.2.2:11434 to reach your computer.',
        defaultEndpoint,
      ),
      NoCredential() => ('Nothing to set up', '', ''),
    };

    final consoleUrl = switch (credential) {
      ApiKeyCredential(:final consoleUrl) => consoleUrl,
      _ => null,
    };
    final isKey = credential is ApiKeyCredential;

    return Padding(
      padding: EdgeInsets.only(
        left: Space.xl,
        right: Space.xl,
        bottom: MediaQuery.viewInsetsOf(context).bottom + Space.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: TypeTokens.title.copyWith(color: palette.textPrimary)),
          const SizedBox(height: Space.sm),
          Text(
            description,
            style: TypeTokens.body.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: Space.lg),
          TextField(
            controller: _controller,
            autofocus: true,
            obscureText: _obscure,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: isKey ? TextInputType.visiblePassword : TextInputType.url,
            style: TypeTokens.monoStrong.copyWith(color: palette.textPrimary),
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              hintText: hint,
              errorText: _error,
              suffixIcon: isKey
                  ? IconButton(
                      tooltip: _obscure ? 'Show key' : 'Hide key',
                      icon: Icon(
                        _obscure
                            ? AppIcons.eye
                            : AppIcons.eyeSlash,
                        size: Sizes.iconMd,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    )
                  : null,
            ),
          ),
          if (consoleUrl != null) ...[
            const SizedBox(height: Space.md),
            Row(
              children: [
                Icon(
                  AppIcons.arrowUpRight,
                  size: Sizes.iconSm,
                  color: palette.textMuted,
                ),
                const SizedBox(width: Space.xs),
                Expanded(
                  child: SelectableText(
                    'Create one at $consoleUrl',
                    style: TypeTokens.bodySmall.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: Space.xl),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: Space.sm),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

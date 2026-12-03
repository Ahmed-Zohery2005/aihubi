import 'package:aihubi/core/ai/ai_providers.dart';
import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/presentation/ai_copy.dart';
import 'package:aihubi/core/ai/presentation/capability_scaffold.dart';
import 'package:aihubi/core/ai/presentation/catalog_state.dart';
import 'package:aihubi/core/ai/presentation/credential_sheet.dart';
import 'package:aihubi/core/ai/presentation/provider_logo.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/section_label.dart';
import 'package:aihubi/core/widgets/status_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Keys and endpoints for every provider, in one place.
class ProvidersScreen extends ConsumerWidget {
  const ProvidersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registry = ref.watch(aiRegistryProvider);
    final palette = context.palette;
    final credentials = registry.credentials;

    return Scaffold(
      appBar: AppBar(title: const Text('Providers and keys')),
      body: WorkspaceFrame(
        child: ListView(
          padding: const EdgeInsets.all(Space.lg),
          children: [
            Text(
              'Keys are kept in this device\'s secure keystore and sent only '
              'to the provider they belong to. Nothing is synced or logged.',
              style: TypeTokens.body.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: Space.xl),
            const SectionLabel('Connections'),
            for (final credential in credentials)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: _CredentialRow(credential: credential),
              ),
          ],
        ),
      ),
    );
  }
}

class _CredentialRow extends ConsumerWidget {
  const _CredentialRow({required this.credential});

  final ProviderCredential credential;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final ownerId = credential.ownerId!;
    final registry = ref.watch(aiRegistryProvider);
    final owner = registry.credentialOwner(ownerId);
    final state = ref.watch(credentialStateProvider(ownerId)).value;

    final capabilities = [
      for (final capability in AiCapability.values)
        if (registry
            .providersFor(capability)
            .any((p) => p.credential.ownerId == ownerId))
          capability.title,
    ];

    final (name, actionLabel) = switch (credential) {
      ApiKeyCredential(:final ownerName) => (
        ownerName,
        state == CredentialState.ready ? 'Replace key' : 'Add key',
      ),
      EndpointCredential(:final ownerName) => (ownerName, 'Set address'),
      NoCredential() => ('', ''),
    };

    final statusChip = switch ((credential, state)) {
      (ApiKeyCredential(), CredentialState.ready) => const StatusChip(
        label: 'Key saved',
        tone: ChipTone.accent,
        icon: AppIcons.lock,
      ),
      (ApiKeyCredential(), CredentialState.missing) => const StatusChip(
        label: 'No key',
      ),
      (EndpointCredential(), _) => const StatusChip(
        label: 'Local',
        tone: ChipTone.accent,
        icon: AppIcons.desktopTower,
      ),
      _ => null,
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: Radii.mdAll,
        border: Border.all(color: palette.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Row(
          children: [
            if (owner != null)
              ProviderLogo(brand: owner.brand, semanticLabel: name),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                          style: TypeTokens.subtitle.copyWith(
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                      if (statusChip != null) ...[
                        const SizedBox(width: Space.sm),
                        statusChip,
                      ],
                    ],
                  ),
                  const SizedBox(height: Space.xxs),
                  Text(
                    capabilities.join(' · '),
                    style: TypeTokens.mono.copyWith(color: palette.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            Wrap(
              spacing: Space.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (owner case final ConnectionTester tester)
                  _TestConnectionButton(tester: tester),
                OutlinedButton(
                  onPressed: () => showCredentialSheet(context, credential),
                  child: Text(actionLabel),
                ),
                if (credential is ApiKeyCredential &&
                    state == CredentialState.ready)
                  IconButton(
                    tooltip: 'Remove key',
                    onPressed: () => _confirmRemove(context, ref, ownerId, name),
                    icon: const Icon(
                      AppIcons.trash,
                      size: Sizes.iconMd,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    String ownerId,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove the $name key?'),
        content: const Text(
          'Models from this provider will stop working until you add a key '
          'again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(credentialStoreProvider).deleteApiKey(ownerId);
    ref.invalidate(credentialStateProvider(ownerId));
  }
}

/// Asks the provider to prove its configuration works.
///
/// Stateful because it tracks the in-flight check.
class _TestConnectionButton extends ConsumerStatefulWidget {
  const _TestConnectionButton({required this.tester});

  final ConnectionTester tester;

  @override
  ConsumerState<_TestConnectionButton> createState() =>
      _TestConnectionButtonState();
}

class _TestConnectionButtonState extends ConsumerState<_TestConnectionButton> {
  var _checking = false;

  Future<void> _check() async {
    setState(() => _checking = true);
    String message;
    try {
      message = await widget.tester.testConnection();
      ref.invalidate(capabilityCatalogProvider);
    } on AiFailure catch (failure) {
      message = failure.message;
    }
    if (!mounted) return;
    setState(() => _checking = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: _checking ? null : _check,
      child: Text(_checking ? 'Checking…' : 'Test'),
    );
  }
}

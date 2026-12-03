import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/presentation/ai_copy.dart';
import 'package:aihubi/core/ai/presentation/catalog_state.dart';
import 'package:aihubi/core/ai/presentation/provider_logo.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/status_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// One selectable model: glass logo, name, provider, fit and status.
class ModelCard extends ConsumerWidget {
  const ModelCard({
    super.key,
    required this.ranked,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final RankedModel ranked;
  final bool selected;
  final VoidCallback onTap;

  /// Narrow, fixed-width layout for the horizontal rail.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final model = ranked.model;
    final provider = ranked.provider;

    final status = _status(credentialStateOf(ref, provider));
    final fitChip = StatusChip(
      label: ranked.fit.label,
      tone: ranked.fit == TaskFit.best ? ChipTone.brand : ChipTone.neutral,
    );

    final title = Text(
      model.displayName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TypeTokens.subtitle.copyWith(color: palette.textPrimary),
    );
    final providerLine = Text(
      provider.displayName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TypeTokens.mono.copyWith(color: palette.textMuted),
    );
    final summary = Text(
      model.summary,
      maxLines: compact ? 1 : 2,
      overflow: TextOverflow.ellipsis,
      style: TypeTokens.bodySmall.copyWith(color: palette.textSecondary),
    );

    final logo = ProviderLogo(
      brand: provider.brand,
      size: compact ? Sizes.logoTileSm : Sizes.logoTileMd,
      highlighted: selected,
      semanticLabel: provider.displayName,
    );

    final body = compact
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  logo,
                  const Spacer(),
                  fitChip,
                  if (status != null) ...[
                    const SizedBox(width: Space.xs),
                    status,
                  ],
                ],
              ),
              const SizedBox(height: Space.sm),
              title,
              providerLine,
              const SizedBox(height: Space.xs),
              summary,
            ],
          )
        : Row(
            children: [
              logo,
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    providerLine,
                    const SizedBox(height: Space.xs),
                    summary,
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  fitChip,
                  if (status != null) ...[
                    const SizedBox(height: Space.xs),
                    status,
                  ],
                ],
              ),
            ],
          );

    return Semantics(
      selected: selected,
      button: true,
      label: '${model.displayName} by ${provider.displayName}',
      child: Material(
        color: selected ? palette.surfaceRaised : palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.mdAll,
          side: BorderSide(
            color: selected ? palette.brand : palette.border,
            width: selected ? Sizes.focusRing : Sizes.hairline,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Space.md),
            child: body,
          ),
        ),
      ),
    );
  }

  Widget? _status(CredentialState? state) {
    final model = ranked.model;
    if (ranked.provider.isMock) {
      return const StatusChip(label: 'Mock');
    }
    if (model.isLocal) {
      return const StatusChip(
        label: 'Local',
        tone: ChipTone.accent,
        icon: AppIcons.desktopTower,
      );
    }
    return switch (state) {
      CredentialState.missing => const StatusChip(
        label: 'Needs key',
        tone: ChipTone.danger,
        icon: AppIcons.key,
      ),
      _ => null,
    };
  }
}

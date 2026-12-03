import 'package:aihubi/core/ai/ai_providers.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/presentation/credential_sheet.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Explains an [AiFailure] and offers the fix when there is one.
class FailureBanner extends ConsumerWidget {
  const FailureBanner({super.key, required this.failure, this.onDismiss});

  final AiFailure failure;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;

    final ownerId = switch (failure) {
      MissingCredential(:final credentialOwnerId) => credentialOwnerId,
      InvalidCredential(:final credentialOwnerId) => credentialOwnerId,
      _ => null,
    };
    final credential = ownerId == null
        ? null
        : ref
              .watch(aiRegistryProvider)
              .credentials
              .where((c) => c.ownerId == ownerId)
              .firstOrNull;

    final title = switch (failure) {
      MissingCredential() => 'Key needed',
      InvalidCredential() => 'Key rejected',
      RateLimited() => 'Slow down',
      NetworkFailure() => 'Connection problem',
      ContentBlocked() => 'Blocked by the provider',
      UnsupportedRequest() => 'Request not supported',
      ProviderFailure() => 'Provider error',
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.dangerSoft,
        borderRadius: Radii.mdAll,
        border: Border.all(color: palette.danger.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              AppIcons.warningCircle,
              size: Sizes.iconMd,
              color: palette.danger,
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TypeTokens.label.copyWith(color: palette.textPrimary),
                  ),
                  const SizedBox(height: Space.xxs),
                  Text(
                    failure.message,
                    style: TypeTokens.bodySmall.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  if (credential != null)
                    Padding(
                      padding: const EdgeInsets.only(top: Space.sm),
                      child: OutlinedButton.icon(
                        onPressed: () => showCredentialSheet(context, credential),
                        icon: const Icon(
                          AppIcons.key,
                          size: Sizes.iconSm,
                        ),
                        label: Text(
                          failure is MissingCredential ? 'Add key' : 'Replace key',
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (onDismiss != null)
              IconButton(
                tooltip: 'Dismiss',
                onPressed: onDismiss,
                icon: const Icon(AppIcons.x, size: Sizes.iconSm),
              ),
          ],
        ),
      ),
    );
  }
}

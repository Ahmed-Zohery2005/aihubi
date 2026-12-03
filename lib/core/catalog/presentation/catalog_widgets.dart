import 'package:aihubi/app/routes.dart';
import 'package:aihubi/core/catalog/data/catalog_sources_impl.dart';
import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/presentation/catalog_copy.dart';
import 'package:aihubi/core/catalog/presentation/catalog_state.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// After this many days the data is flagged as possibly out of date.
const staleAfterDays = 30;

/// One line saying how fresh the rankings are, with a refresh action when
/// an online catalog is configured.
class FreshnessStrip extends ConsumerWidget {
  const FreshnessStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final state = ref.watch(catalogProvider).value;
    if (state == null) return const SizedBox.shrink();

    final catalog = state.catalog;
    final age = catalog.ageInDays(ref.watch(clockProvider)());
    final stale = age > staleAfterDays;
    final origin = switch (catalog.origin) {
      CatalogOrigin.bundled => 'built-in snapshot',
      CatalogOrigin.cache => 'downloaded update',
      CatalogOrigin.remote => 'latest online update',
    };
    final canRefresh = CatalogConfig.remoteCatalogUrl.isNotEmpty;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: stale ? palette.dangerSoft : palette.surface,
        borderRadius: Radii.mdAll,
        border: Border.all(color: stale ? palette.danger : palette.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.sm,
        ),
        child: Row(
          children: [
            Icon(
              stale ? AppIcons.warningCircle : AppIcons.clock,
              size: Sizes.iconSm,
              color: stale ? palette.danger : palette.accent,
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(
                stale
                    ? 'Rankings are $age days old ($origin). Newer models '
                          'may be missing.'
                    : 'Rankings verified ${formatDate(catalog.updatedOn)} · '
                          '$origin',
                style: TypeTokens.bodySmall.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
            if (state.refreshing)
              const SizedBox.square(
                dimension: Sizes.iconSm,
                child: CircularProgressIndicator(strokeWidth: Sizes.focusRing),
              )
            else if (canRefresh)
              IconButton(
                tooltip: state.refreshError ?? 'Check for newer rankings',
                visualDensity: VisualDensity.compact,
                onPressed: () => ref.read(catalogProvider.notifier).refresh(),
                icon: Icon(
                  state.refreshError == null
                      ? AppIcons.arrowClockwise
                      : AppIcons.warningCircle,
                  size: Sizes.iconSm,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// App bar action that opens the comparison, with a count badge.
class CompareAction extends ConsumerWidget {
  const CompareAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(compareProvider).keys.length;
    return IconButton(
      tooltip: count == 0 ? 'Compare models' : 'Compare $count models',
      onPressed: () => context.push(AppRoutes.compare),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        backgroundColor: context.palette.brand,
        textColor: context.palette.onBrand,
        child: const Icon(AppIcons.arrowsLeftRight, size: Sizes.iconMd),
      ),
    );
  }
}

/// App bar action that opens the sources page.
class SourcesAction extends StatelessWidget {
  const SourcesAction({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Sources and method',
      onPressed: () => context.push(AppRoutes.sources),
      icon: const Icon(AppIcons.database, size: Sizes.iconMd),
    );
  }
}

/// Big rank numeral; the top three use the brand color.
class RankNumeral extends StatelessWidget {
  const RankNumeral({super.key, required this.rank, this.large = false});

  final int rank;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final podium = rank <= 3;
    return SizedBox(
      width: large ? Sizes.rankColumnLarge : Sizes.rankColumn,
      child: Text(
        rank.toString().padLeft(2, '0'),
        textAlign: TextAlign.center,
        style: (large ? TypeTokens.headline : TypeTokens.title).copyWith(
          fontFamily: FontFamilies.mono,
          color: podium ? palette.brand : palette.textMuted,
        ),
      ),
    );
  }
}

/// A thin bar showing a score relative to the leader.
class ScoreBar extends StatelessWidget {
  const ScoreBar({super.key, required this.value, this.highlight = false});

  /// 0..1.
  final double value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ClipRRect(
      borderRadius: Radii.pillAll,
      child: LinearProgressIndicator(
        // Keep a visible sliver for the last place.
        value: 0.08 + 0.92 * value.clamp(0.0, 1.0),
        minHeight: Sizes.progressHeight,
        color: highlight ? palette.brand : palette.borderStrong,
        backgroundColor: palette.surfaceRaised,
      ),
    );
  }
}

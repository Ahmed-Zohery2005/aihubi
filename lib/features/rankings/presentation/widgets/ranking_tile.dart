import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/domain/ranking.dart';
import 'package:aihubi/core/catalog/presentation/catalog_copy.dart';
import 'package:aihubi/core/catalog/presentation/catalog_widgets.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/creator_logo.dart';
import 'package:aihubi/core/widgets/status_chip.dart';
import 'package:material_ui/material_ui.dart';

/// One numbered row of a leaderboard.
class RankingTile extends StatelessWidget {
  const RankingTile({
    super.key,
    required this.item,
    required this.board,
    required this.selected,
    required this.canSelect,
    required this.onTap,
    required this.onToggleCompare,
  });

  final RankedEntry item;
  final Leaderboard board;

  /// Picked for comparison.
  final bool selected;

  /// False when the comparison is full and this row is not in it.
  final bool canSelect;
  final VoidCallback onTap;
  final VoidCallback onToggleCompare;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final entry = item.entry;
    final podium = item.rank <= 3;

    final chips = <Widget>[
      if (entry.openWeights == true)
        const StatusChip(
          label: 'Open weights',
          tone: ChipTone.accent,
          icon: AppIcons.lockOpen,
        ),
      if (!entry.hasApi)
        StatusChip(label: entry.note ?? 'No public API', tone: ChipTone.danger),
      if (entry.price != null)
        StatusChip(
          label: formatPrice(entry.price),
          icon: AppIcons.currencyDollar,
        ),
      if (entry.released != null) StatusChip(label: formatReleased(entry.released)),
    ];

    return Semantics(
      button: true,
      label:
          'Rank ${item.rank}, ${entry.name} by ${entry.creator ?? 'unknown'}, '
          '${board.metric.label} ${board.metric.format(entry.score)}',
      child: Material(
        color: selected ? palette.surfaceRaised : palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.mdAll,
          side: BorderSide(
            color: selected
                ? palette.brand
                : podium
                ? palette.borderStrong
                : palette.border,
            width: selected ? Sizes.focusRing : Sizes.hairline,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.xs,
              Space.md,
              Space.sm,
              Space.md,
            ),
            child: Row(
              children: [
                RankNumeral(rank: item.rank),
                CreatorLogo(creator: entry.creator, highlighted: podium),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              entry.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TypeTokens.subtitle.copyWith(
                                color: palette.textPrimary,
                              ),
                            ),
                          ),
                          if (item.rank == 1) ...[
                            const SizedBox(width: Space.xs),
                            Icon(
                              AppIcons.trophy,
                              size: Sizes.iconSm,
                              color: palette.brand,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        entry.creator ?? 'Creator not listed',
                        style: TypeTokens.mono.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                      const SizedBox(height: Space.sm),
                      Row(
                        children: [
                          Expanded(
                            child: ScoreBar(
                              value: item.relativeScore,
                              highlight: podium,
                            ),
                          ),
                          const SizedBox(width: Space.sm),
                          Text(
                            '${board.metric.format(entry.score)} '
                            '${board.metric == Metric.wer ? 'WER' : board.metric.label}',
                            style: TypeTokens.monoStrong.copyWith(
                              color: podium ? palette.brand : palette.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      if (chips.isNotEmpty) ...[
                        const SizedBox(height: Space.sm),
                        Wrap(
                          spacing: Space.xs,
                          runSpacing: Space.xs,
                          children: chips,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: Space.xs),
                IconButton(
                  tooltip: selected ? 'Remove from compare' : 'Add to compare',
                  onPressed: selected || canSelect ? onToggleCompare : null,
                  icon: Icon(
                    selected ? AppIcons.checkSquare : AppIcons.square,
                    size: Sizes.iconMd,
                    color: selected ? palette.brand : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

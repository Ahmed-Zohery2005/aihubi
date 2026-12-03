import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/domain/ranking.dart';
import 'package:aihubi/core/catalog/presentation/catalog_copy.dart';
import 'package:aihubi/core/catalog/presentation/catalog_state.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/creator_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Up to three models from one leaderboard, side by side.
class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final selection = ref.watch(compareProvider);
    final task = selection.task;
    final board = task == null
        ? null
        : ref.watch(catalogProvider).value?.catalog.forTask(task);

    final picked = <RankedEntry>[];
    if (board != null) {
      final all = rankLeaderboard(board, const RankingQuery());
      for (final key in selection.keys) {
        final match = all.where((item) => item.key == key).firstOrNull;
        if (match != null) picked.add(match);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(task == null ? 'Compare' : 'Compare · ${task.label}'),
        actions: [
          if (picked.isNotEmpty)
            TextButton(
              onPressed: () => ref.read(compareProvider.notifier).clear(),
              child: const Text('Clear'),
            ),
          const SizedBox(width: Space.sm),
        ],
      ),
      body: picked.isEmpty || board == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(Space.xxl),
                child: Text(
                  'Tick the box next to up to three models on a leaderboard, '
                  'then come back here to see them side by side.',
                  textAlign: TextAlign.center,
                  style: TypeTokens.body.copyWith(color: palette.textMuted),
                ),
              ),
            )
          : _CompareTable(board: board, picked: picked),
    );
  }
}

class _CompareTable extends ConsumerWidget {
  const _CompareTable({required this.board, required this.picked});

  final Leaderboard board;
  final List<RankedEntry> picked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final bestScore = picked
        .map((p) => p.entry.score)
        .reduce(
          (a, b) => board.metric.higherIsBetter
              ? (a > b ? a : b)
              : (a < b ? a : b),
        );
    final prices = picked.map((p) => p.entry.price).whereType<double>();
    final cheapest = prices.isEmpty
        ? null
        : prices.reduce((a, b) => a < b ? a : b);

    final rows = <(String, String Function(RankedEntry), bool Function(RankedEntry))>[
      ('Rank', (p) => '#${p.rank}', (p) => p.entry.score == bestScore),
      (
        board.metric.label,
        (p) => board.metric.format(p.entry.score),
        (p) => p.entry.score == bestScore,
      ),
      (
        'Price',
        (p) => formatPrice(p.entry.price),
        (p) => cheapest != null && p.entry.price == cheapest,
      ),
      ('Released', (p) => formatReleased(p.entry.released), (_) => false),
      (
        'Open weights',
        (p) => switch (p.entry.openWeights) {
          true => 'Yes',
          false => 'No',
          null => 'Not stated',
        },
        (p) => p.entry.openWeights == true,
      ),
      ('Public API', (p) => p.entry.hasApi ? 'Yes' : 'No', (_) => false),
      ('Note', (p) => p.entry.note ?? '—', (_) => false),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${board.source} · prices in ${board.priceUnit ?? 'source units'}',
            style: TypeTokens.bodySmall.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: Space.lg),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: Sizes.compareLabelWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: Sizes.compareHeaderHeight),
                      for (final row in rows) _LabelCell(text: row.$1),
                    ],
                  ),
                ),
                for (final item in picked)
                  Container(
                    width: Sizes.compareColumnWidth,
                    margin: const EdgeInsetsDirectional.only(start: Space.sm),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: Radii.mdAll,
                      border: Border.all(
                        color: item.rank <= 3 ? palette.brand : palette.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: Sizes.compareHeaderHeight,
                          child: Padding(
                            padding: const EdgeInsets.all(Space.md),
                            child: Row(
                              children: [
                                CreatorLogo(
                                  creator: item.entry.creator,
                                  size: Sizes.logoTileSm,
                                ),
                                const SizedBox(width: Space.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        item.entry.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TypeTokens.label.copyWith(
                                          color: palette.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        item.entry.creator ?? 'Not listed',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TypeTokens.mono.copyWith(
                                          color: palette.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Remove',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => ref
                                      .read(compareProvider.notifier)
                                      .toggle(board.task, item.key),
                                  icon: const Icon(
                                    AppIcons.x,
                                    size: Sizes.iconSm,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        for (final row in rows)
                          _ValueCell(
                            text: row.$2(item),
                            best: picked.length > 1 && row.$3(item),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.lg),
          Row(
            children: [
              Icon(AppIcons.trophy, size: Sizes.iconSm, color: palette.brand),
              const SizedBox(width: Space.xs),
              Text(
                'Best value in each row',
                style: TypeTokens.bodySmall.copyWith(color: palette.textMuted),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          ScoreLegend(metric: board.metric),
        ],
      ),
    );
  }
}

class _LabelCell extends StatelessWidget {
  const _LabelCell({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Sizes.compareRowHeight,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          text,
          style: TypeTokens.bodySmall.copyWith(color: context.palette.textMuted),
        ),
      ),
    );
  }
}

class _ValueCell extends StatelessWidget {
  const _ValueCell({required this.text, required this.best});

  final String text;
  final bool best;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      height: Sizes.compareRowHeight,
      padding: const EdgeInsets.symmetric(horizontal: Space.md),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: palette.border)),
      ),
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: (best ? TypeTokens.label : TypeTokens.body).copyWith(
          color: best ? palette.brand : palette.textPrimary,
        ),
      ),
    );
  }
}

/// Explains what the score means.
class ScoreLegend extends StatelessWidget {
  const ScoreLegend({super.key, required this.metric});

  final Metric metric;

  @override
  Widget build(BuildContext context) {
    return Text(
      metric.explanation,
      style: TypeTokens.bodySmall.copyWith(color: context.palette.textMuted),
    );
  }
}

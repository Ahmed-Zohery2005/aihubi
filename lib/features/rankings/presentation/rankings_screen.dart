import 'package:aihubi/app/routes.dart';
import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/domain/ranking.dart';
import 'package:aihubi/core/catalog/presentation/catalog_copy.dart';
import 'package:aihubi/core/catalog/presentation/catalog_state.dart';
import 'package:aihubi/core/catalog/presentation/catalog_widgets.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/link_actions.dart';
import 'package:aihubi/core/widgets/section_label.dart';
import 'package:aihubi/features/rankings/presentation/widgets/model_detail_sheet.dart';
import 'package:aihubi/features/rankings/presentation/widgets/ranking_tile.dart';
import 'package:aihubi/features/rankings/presentation/widgets/trending_list.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Numbered rankings for one modality, with task tabs, filters and a live
/// trending view.
class RankingsScreen extends ConsumerWidget {
  const RankingsScreen({super.key, required this.modality});

  final Modality modality;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final view = ref.watch(modalityViewProvider(modality));
    final viewController = ref.read(modalityViewProvider(modality).notifier);
    final selection = ref.watch(compareProvider);
    final comparing = selection.task == view.task && selection.keys.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Icon(modality.icon, size: Sizes.iconLg, color: palette.brand),
            const SizedBox(width: Space.sm),
            Text(modality.title),
          ],
        ),
        actions: const [CompareAction(), SourcesAction(), SizedBox(width: Space.sm)],
      ),
      bottomNavigationBar: comparing
          ? _CompareBar(count: selection.keys.length)
          : null,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Sizes.contentMaxWidth),
          child: ListView(
            padding: const EdgeInsets.all(Space.lg),
            children: [
              const SectionLabel('What do you need?'),
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  for (final task in RankingTask.of(modality))
                    ChoiceChip(
                      selected: task == view.task,
                      onSelected: (_) => viewController.selectTask(task),
                      avatar: Icon(
                        task.icon,
                        size: Sizes.iconSm,
                        color: task == view.task
                            ? palette.brand
                            : palette.textSecondary,
                      ),
                      label: Text(task.label),
                      side: BorderSide(
                        color: task == view.task ? palette.brand : palette.border,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Space.sm),
              Text(
                view.task.hint,
                style: TypeTokens.bodySmall.copyWith(color: palette.textMuted),
              ),
              const SizedBox(height: Space.lg),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Leaderboard'),
                    icon: Icon(AppIcons.trophy, size: Sizes.iconSm),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Trending open models'),
                    icon: Icon(AppIcons.trendUp, size: Sizes.iconSm),
                  ),
                ],
                selected: {view.showTrending},
                onSelectionChanged: (value) =>
                    viewController.setTrending(value.first),
              ),
              const SizedBox(height: Space.lg),
              if (view.showTrending)
                TrendingList(task: view.task)
              else
                _Leaderboard(task: view.task),
            ],
          ),
        ),
      ),
    );
  }
}

class _Leaderboard extends ConsumerWidget {
  const _Leaderboard({required this.task});

  final RankingTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final catalog = ref.watch(catalogProvider);
    final board = catalog.value?.catalog.forTask(task);
    if (catalog.isLoading && board == null) {
      return const LinearProgressIndicator();
    }
    if (board == null) {
      return Text(
        'No leaderboard for this task yet.',
        style: TypeTokens.body.copyWith(color: palette.textMuted),
      );
    }

    final query = ref.watch(rankingQueryProvider(task));
    final queryController = ref.read(rankingQueryProvider(task).notifier);
    final ranked = ref.watch(rankedEntriesProvider(task));
    final selection = ref.watch(compareProvider);
    final sameTask = selection.task == task;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SourceLine(board: board),
        const SizedBox(height: Space.md),
        TextFormField(
          key: ValueKey(task),
          initialValue: query.search,
          onChanged: queryController.setSearch,
          style: TypeTokens.body.copyWith(color: palette.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Search model or company',
            prefixIcon: Icon(AppIcons.magnifyingGlass, size: Sizes.iconSm),
          ),
        ),
        const SizedBox(height: Space.sm),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              selected: query.openWeightsOnly,
              onSelected: (_) => queryController.toggleOpenWeights(),
              avatar: const Icon(AppIcons.lockOpen, size: Sizes.iconSm),
              label: const Text('Open weights'),
            ),
            FilterChip(
              selected: query.apiOnly,
              onSelected: (_) => queryController.toggleApiOnly(),
              avatar: const Icon(AppIcons.code, size: Sizes.iconSm),
              label: const Text('Has public API'),
            ),
            SegmentedButton<RankingSort>(
              showSelectedIcon: false,
              segments: [
                for (final sort in RankingSort.values)
                  ButtonSegment(value: sort, label: Text(sort.label)),
              ],
              selected: {query.sort},
              onSelectionChanged: (value) =>
                  queryController.setSort(value.first),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Text(
          query.isDefault
              ? '${ranked.length} models, strongest first'
              : '${ranked.length} of ${board.entries.length} models match · '
                    'numbers keep their overall rank',
          style: TypeTokens.mono.copyWith(color: palette.textMuted),
        ),
        const SizedBox(height: Space.sm),
        if (ranked.isEmpty)
          _EmptyResult(
            openWeightsOnly: query.openWeightsOnly,
            onReset: queryController.reset,
            onShowTrending: () => ref
                .read(modalityViewProvider(task.modality).notifier)
                .setTrending(true),
          )
        else
          for (final item in ranked)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: RankingTile(
                item: item,
                board: board,
                selected: sameTask && selection.contains(item.key),
                canSelect: !sameTask || !selection.isFull,
                onTap: () => showModelDetail(context, item: item, board: board),
                onToggleCompare: () =>
                    ref.read(compareProvider.notifier).toggle(task, item.key),
              ),
            ),
      ],
    );
  }
}

class _SourceLine extends StatelessWidget {
  const _SourceLine({required this.board});

  final Leaderboard board;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Expanded(
          child: Text(
            '${board.source} · ${board.metric.label} · verified '
            '${formatDate(board.verifiedOn)}',
            style: TypeTokens.bodySmall.copyWith(color: palette.textSecondary),
          ),
        ),
        Tooltip(
          message: board.metric.explanation,
          child: Icon(AppIcons.info, size: Sizes.iconSm, color: palette.textMuted),
        ),
        IconButton(
          tooltip: 'Open the source leaderboard',
          onPressed: () => openLink(context, board.sourceUrl),
          icon: const Icon(AppIcons.arrowUpRight, size: Sizes.iconSm),
        ),
      ],
    );
  }
}

class _EmptyResult extends StatelessWidget {
  const _EmptyResult({
    required this.openWeightsOnly,
    required this.onReset,
    required this.onShowTrending,
  });

  final bool openWeightsOnly;
  final VoidCallback onReset;
  final VoidCallback onShowTrending;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xl),
      child: Column(
        children: [
          Text(
            openWeightsOnly
                ? 'No open-weights model is listed on this leaderboard.'
                : 'No model matches these filters.',
            textAlign: TextAlign.center,
            style: TypeTokens.body.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: Space.md),
          Wrap(
            spacing: Space.sm,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton(onPressed: onReset, child: const Text('Clear filters')),
              if (openWeightsOnly)
                FilledButton(
                  onPressed: onShowTrending,
                  child: const Text('See trending open models'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompareBar extends StatelessWidget {
  const _CompareBar({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SafeArea(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surfaceRaised,
          border: Border(top: BorderSide(color: palette.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.lg,
            vertical: Space.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$count of ${CompareSelection.maxModels} picked',
                  style: TypeTokens.label.copyWith(color: palette.textPrimary),
                ),
              ),
              FilledButton.icon(
                onPressed: () => context.push(AppRoutes.compare),
                icon: const Icon(AppIcons.arrowsLeftRight, size: Sizes.iconSm),
                label: const Text('Compare'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:aihubi/app/routes.dart';
import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/domain/ranking.dart';
import 'package:aihubi/core/catalog/presentation/catalog_copy.dart';
import 'package:aihubi/core/catalog/presentation/catalog_state.dart';
import 'package:aihubi/core/catalog/presentation/catalog_widgets.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/aihubi_mark.dart';
import 'package:aihubi/core/widgets/creator_logo.dart';
import 'package:aihubi/core/widgets/section_label.dart';
import 'package:aihubi/core/widgets/status_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Home: one card per modality, each showing who leads right now.
class DeckScreen extends ConsumerWidget {
  const DeckScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final catalog = ref.watch(catalogProvider);

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Sizes.contentMaxWidth),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                Space.xl,
                Space.lg,
                Space.xl,
                Space.xxl,
              ),
              children: [
                const Row(
                  children: [
                    AihubiLockup(),
                    Spacer(),
                    CompareAction(),
                    SourcesAction(),
                  ],
                ),
                const SizedBox(height: Space.xxl),
                Text(
                  'Find the best model\nfor the job.',
                  style: TypeTokens.display.copyWith(color: palette.textPrimary),
                ),
                const SizedBox(height: Space.md),
                Text(
                  'Rankings from public leaderboards, numbered from strongest '
                  'to weakest. Filter by what you need, compare the top '
                  'picks, then build with the model you choose.',
                  style: TypeTokens.bodyLarge.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: Space.xl),
                const FreshnessStrip(),
                const SizedBox(height: Space.xl),
                ...catalog.when<List<Widget>>(
                  loading: () => const [LinearProgressIndicator()],
                  error: (error, _) => [
                    Text(
                      'Rankings could not be loaded: $error',
                      style: TypeTokens.body.copyWith(color: palette.danger),
                    ),
                  ],
                  data: (state) => [
                    _ModalityGrid(catalog: state.catalog),
                    const SizedBox(height: Space.xxl),
                    const SectionLabel('Leaders by task'),
                    _LeadersTable(catalog: state.catalog),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModalityGrid extends StatelessWidget {
  const _ModalityGrid({required this.catalog});

  final Catalog catalog;

  @override
  Widget build(BuildContext context) {
    final cards = [
      for (final (index, modality) in Modality.values.indexed)
        ModalityCard(
          modality: modality,
          index: index + 1,
          catalog: catalog,
          onOpen: () => context.go(AppRoutes.modality(modality)),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= Sizes.wideBreakpoint
            ? 4
            : constraints.maxWidth >= Sizes.mediumBreakpoint
            ? 2
            : 1;
        final width =
            (constraints.maxWidth - Space.lg * (columns - 1)) / columns;
        return Wrap(
          spacing: Space.lg,
          runSpacing: Space.lg,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }
}

/// A modality card on the deck, with the current leader of its first task.
class ModalityCard extends StatelessWidget {
  const ModalityCard({
    super.key,
    required this.modality,
    required this.index,
    required this.catalog,
    required this.onOpen,
  });

  final Modality modality;
  final int index;
  final Catalog catalog;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final tasks = RankingTask.of(modality);
    final board = catalog.forTask(tasks.first);
    final leader = board == null
        ? null
        : rankLeaderboard(board, const RankingQuery()).firstOrNull;
    final models = {
      for (final task in tasks) ...?catalog.forTask(task)?.entries.map(
        (e) => e.key,
      ),
    }.length;

    return Semantics(
      button: true,
      label: '${modality.title}. ${modality.tagline}',
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.lgAll,
          side: BorderSide(color: palette.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(Space.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      index.toString().padLeft(2, '0'),
                      style: TypeTokens.numeral.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                    const Spacer(),
                    StatusChip(label: models == 1 ? '1 model' : '$models models'),
                  ],
                ),
                const SizedBox(height: Space.xl),
                Icon(modality.icon, size: Sizes.logoTileSm, color: palette.brand),
                const SizedBox(height: Space.md),
                Text(
                  modality.title,
                  style: TypeTokens.headline.copyWith(color: palette.textPrimary),
                ),
                const SizedBox(height: Space.xs),
                Text(
                  modality.tagline,
                  style: TypeTokens.body.copyWith(color: palette.textSecondary),
                ),
                const SizedBox(height: Space.lg),
                if (leader != null && board != null)
                  Row(
                    children: [
                      CreatorLogo(
                        creator: leader.entry.creator,
                        size: Sizes.logoTileSm,
                      ),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '#1 ${tasks.first.label.toLowerCase()}',
                              style: TypeTokens.mono.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                            Text(
                              leader.entry.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TypeTokens.label.copyWith(
                                color: palette.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: Space.lg),
                Row(
                  children: [
                    Text(
                      'See rankings',
                      style: TypeTokens.label.copyWith(color: palette.brand),
                    ),
                    const SizedBox(width: Space.xs),
                    Icon(
                      AppIcons.arrowRight,
                      size: Sizes.iconSm,
                      color: palette.brand,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The current #1 for every task, in one scannable list.
class _LeadersTable extends StatelessWidget {
  const _LeadersTable({required this.catalog});

  final Catalog catalog;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final rows = <Widget>[];
    for (final task in RankingTask.values) {
      final board = catalog.forTask(task);
      if (board == null) continue;
      final leader = rankLeaderboard(board, const RankingQuery()).firstOrNull;
      if (leader == null) continue;
      rows.add(
        InkWell(
          onTap: () => context.go(AppRoutes.modality(task.modality)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: Row(
              children: [
                Icon(task.icon, size: Sizes.iconMd, color: palette.textMuted),
                const SizedBox(width: Space.md),
                Expanded(
                  flex: 2,
                  child: Text(
                    task.label,
                    style: TypeTokens.body.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ),
                CreatorLogo(
                  creator: leader.entry.creator,
                  size: Sizes.logoTileSm,
                  interactive: false,
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  flex: 3,
                  child: Text(
                    leader.entry.name,
                    overflow: TextOverflow.ellipsis,
                    style: TypeTokens.label.copyWith(color: palette.textPrimary),
                  ),
                ),
                Text(
                  board.metric.format(leader.entry.score),
                  style: TypeTokens.monoStrong.copyWith(color: palette.brand),
                ),
              ],
            ),
          ),
        ),
      );
      rows.add(const Divider());
    }
    if (rows.isNotEmpty) rows.removeLast();
    return Column(children: rows);
  }
}

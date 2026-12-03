import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/domain/ranking.dart';
import 'package:aihubi/core/catalog/presentation/catalog_copy.dart';
import 'package:aihubi/core/catalog/presentation/catalog_state.dart';
import 'package:aihubi/core/catalog/presentation/catalog_widgets.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/creator_logo.dart';
import 'package:aihubi/core/widgets/link_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showModelDetail(
  BuildContext context, {
  required RankedEntry item,
  required Leaderboard board,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ModelDetailSheet(item: item, board: board),
  );
}

/// Everything known about one model on one leaderboard.
class ModelDetailSheet extends ConsumerWidget {
  const ModelDetailSheet({super.key, required this.item, required this.board});

  final RankedEntry item;
  final Leaderboard board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final entry = item.entry;
    final selection = ref.watch(compareProvider);
    final inCompare =
        selection.task == board.task && selection.contains(item.key);
    final canAdd = inCompare || selection.task != board.task || !selection.isFull;

    final facts = <(String, String)>[
      ('Rank', '#${item.rank} of ${board.entries.length} · ${board.task.label}'),
      (
        board.metric.label,
        '${board.metric.format(entry.score)} '
            '(${board.metric.higherIsBetter ? 'higher' : 'lower'} is better)',
      ),
      ('Released', formatReleased(entry.released)),
      (
        'Price',
        entry.price == null
            ? 'Not published'
            : '${formatPrice(entry.price)} ${board.priceUnit ?? ''}'.trim(),
      ),
      (
        'Open weights',
        switch (entry.openWeights) {
          true => 'Yes',
          false => 'No',
          null => 'Not stated by the source',
        },
      ),
      ('Public API', entry.hasApi ? 'Yes' : (entry.note ?? 'No')),
      if (entry.hasApi && entry.note != null) ('Note', entry.note!),
      ('Source', '${board.source}, verified ${formatDate(board.verifiedOn)}'),
    ];

    final searchUrl = Uri.https('huggingface.co', '/models', {
      'search': entry.name,
    }).toString();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              RankNumeral(rank: item.rank, large: true),
              CreatorLogo(
                creator: entry.creator,
                size: Sizes.logoTileLg,
                highlighted: item.rank <= 3,
              ),
              const SizedBox(width: Space.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      style: TypeTokens.title.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    Text(
                      entry.creator ?? 'Creator not listed',
                      style: TypeTokens.mono.copyWith(color: palette.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.lg),
          ScoreBar(value: item.relativeScore, highlight: item.rank <= 3),
          const SizedBox(height: Space.sm),
          Text(
            board.metric.explanation,
            style: TypeTokens.bodySmall.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: Space.lg),
          for (final (label, value) in facts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: Sizes.compareLabelWidth,
                    child: Text(
                      label,
                      style: TypeTokens.bodySmall.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: SelectableText(
                      value,
                      style: TypeTokens.body.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: Space.xl),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              FilledButton.icon(
                onPressed: () => openLink(context, board.sourceUrl),
                icon: const Icon(AppIcons.arrowUpRight, size: Sizes.iconSm),
                label: const Text('Open leaderboard'),
              ),
              if (entry.openWeights == true)
                OutlinedButton.icon(
                  onPressed: () => openLink(context, searchUrl),
                  icon: const Icon(AppIcons.downloadSimple, size: Sizes.iconSm),
                  label: const Text('Find weights'),
                ),
              OutlinedButton.icon(
                onPressed: canAdd
                    ? () => ref
                          .read(compareProvider.notifier)
                          .toggle(board.task, item.key)
                    : null,
                icon: Icon(
                  inCompare ? AppIcons.check : AppIcons.arrowsLeftRight,
                  size: Sizes.iconSm,
                ),
                label: Text(inCompare ? 'In compare' : 'Compare'),
              ),
              TextButton.icon(
                onPressed: () => copyLink(context, entry.name),
                icon: const Icon(AppIcons.copy, size: Sizes.iconSm),
                label: const Text('Copy name'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

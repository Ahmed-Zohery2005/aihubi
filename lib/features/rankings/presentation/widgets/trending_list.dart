import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/presentation/catalog_copy.dart';
import 'package:aihubi/core/catalog/presentation/catalog_state.dart';
import 'package:aihubi/core/catalog/presentation/catalog_widgets.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/creator_logo.dart';
import 'package:aihubi/core/widgets/link_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Open models trending on Hugging Face for [task], fetched live.
class TrendingList extends ConsumerWidget {
  const TrendingList({super.key, required this.task});

  final RankingTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final trending = ref.watch(trendingProvider(task));

    final header = Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Row(
        children: [
          Icon(AppIcons.trendUp, size: Sizes.iconSm, color: palette.accent),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              'Live from Hugging Face, by trending score. This shows what '
              'developers are adopting now, not measured quality.',
              style: TypeTokens.bodySmall.copyWith(color: palette.textMuted),
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(trendingProvider(task)),
            icon: const Icon(AppIcons.arrowClockwise, size: Sizes.iconSm),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        ...trending.when<List<Widget>>(
          loading: () => const [LinearProgressIndicator()],
          error: (error, _) => [
            Text(
              'Could not load trending models. Check your connection and '
              'refresh.',
              style: TypeTokens.body.copyWith(color: palette.danger),
            ),
          ],
          data: (models) => models.isEmpty
              ? [
                  Text(
                    'Nothing trending for this task right now.',
                    style: TypeTokens.body.copyWith(color: palette.textMuted),
                  ),
                ]
              : [
                  for (final (index, model) in models.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.sm),
                      child: _TrendingTile(position: index + 1, model: model),
                    ),
                ],
        ),
      ],
    );
  }
}

class _TrendingTile extends StatelessWidget {
  const _TrendingTile({required this.position, required this.model});

  final int position;
  final TrendingModel model;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final created = model.createdAt;
    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.mdAll,
        side: BorderSide(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openLink(context, model.url),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.xs,
            Space.md,
            Space.md,
            Space.md,
          ),
          child: Row(
            children: [
              RankNumeral(rank: position),
              CreatorLogo(creator: model.owner, interactive: false),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TypeTokens.subtitle.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    Text(
                      model.owner,
                      style: TypeTokens.mono.copyWith(color: palette.textMuted),
                    ),
                    const SizedBox(height: Space.xs),
                    Wrap(
                      spacing: Space.md,
                      children: [
                        _Stat(
                          icon: AppIcons.heart,
                          text: formatCount(model.likes),
                        ),
                        _Stat(
                          icon: AppIcons.downloadSimple,
                          text: formatCount(model.downloads),
                        ),
                        if (created != null)
                          _Stat(
                            icon: AppIcons.calendarBlank,
                            text: formatDate(created),
                          ),
                        if (model.libraryName case final libraryName?)
                          _Stat(icon: AppIcons.code, text: libraryName),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                AppIcons.arrowUpRight,
                size: Sizes.iconSm,
                color: palette.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: Sizes.iconSm, color: palette.textMuted),
        const SizedBox(width: Space.xxs),
        Text(text, style: TypeTokens.mono.copyWith(color: palette.textSecondary)),
      ],
    );
  }
}

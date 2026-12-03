import 'package:aihubi/core/catalog/data/catalog_sources_impl.dart';
import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/presentation/catalog_copy.dart';
import 'package:aihubi/core/catalog/presentation/catalog_state.dart';
import 'package:aihubi/core/catalog/presentation/catalog_widgets.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/link_actions.dart';
import 'package:aihubi/core/widgets/section_label.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where every number comes from, and how fresh it is.
class SourcesScreen extends ConsumerWidget {
  const SourcesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final state = ref.watch(catalogProvider).value;
    final catalog = state?.catalog;

    return Scaffold(
      appBar: AppBar(title: const Text('Sources and method')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Sizes.contentMaxWidth),
          child: ListView(
            padding: const EdgeInsets.all(Space.lg),
            children: [
              const FreshnessStrip(),
              const SizedBox(height: Space.xl),
              const SectionLabel('How the ranking works'),
              for (final line in const [
                'Each task has one leaderboard from an independent public '
                    'source. Models are numbered from strongest to weakest by '
                    "that source's score; ties share a number.",
                'Filters and sorting never renumber a model: #4 stays #4 even '
                    'when other rows are hidden.',
                '"Trending open models" is a live list from the Hugging Face '
                    'Hub. It reflects adoption, not measured quality.',
                'Aihubi does not run models or call model APIs. Pick a model '
                    "here, then use it through its creator's API or weights.",
              ])
                _Bullet(text: line),
              const SizedBox(height: Space.xl),
              const SectionLabel('Leaderboards'),
              if (catalog == null)
                const LinearProgressIndicator()
              else
                for (final board in catalog.leaderboards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.sm),
                    child: _SourceCard(board: board),
                  ),
              const SizedBox(height: Space.xl),
              const SectionLabel('Updates'),
              Text(
                CatalogConfig.remoteCatalogUrl.isEmpty
                    ? 'This build uses the rankings bundled with the app. '
                          'Publishing a newer catalog file and building with '
                          'AIHUBI_CATALOG_URL lets every install update '
                          'without a new release.'
                    : 'This build checks ${CatalogConfig.remoteCatalogUrl} '
                          'for newer rankings at launch and keeps the last '
                          'good copy for offline use.',
                style: TypeTokens.body.copyWith(color: palette.textSecondary),
              ),
              if (state?.lastChecked case final checked?) ...[
                const SizedBox(height: Space.sm),
                Text(
                  'Last checked ${formatDate(checked)}'
                  '${state?.refreshError == null ? '' : ' · ${state?.refreshError}'}',
                  style: TypeTokens.mono.copyWith(color: palette.textMuted),
                ),
              ],
              if (catalog != null) ...[
                const SizedBox(height: Space.sm),
                Text(
                  'Data schema v${catalog.schemaVersion} · '
                  '${catalog.leaderboards.fold<int>(0, (n, b) => n + b.entries.length)} '
                  'ranked entries',
                  style: TypeTokens.mono.copyWith(color: palette.textMuted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Icon(AppIcons.check, size: Sizes.iconSm, color: palette.accent),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              text,
              style: TypeTokens.body.copyWith(color: palette.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.board});

  final Leaderboard board;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.mdAll,
        side: BorderSide(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openLink(context, board.sourceUrl),
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Row(
            children: [
              Icon(board.task.icon, size: Sizes.iconMd, color: palette.brand),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      board.task.label,
                      style: TypeTokens.label.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    Text(
                      '${board.source} · ${board.entries.length} models · '
                      '${board.metric.label} · verified '
                      '${formatDate(board.verifiedOn)}',
                      style: TypeTokens.bodySmall.copyWith(
                        color: palette.textSecondary,
                      ),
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

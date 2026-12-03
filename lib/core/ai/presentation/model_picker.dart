import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/presentation/catalog_state.dart';
import 'package:aihubi/core/ai/presentation/model_card.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Lists the models for [task], best first, and reports the user's pick.
class ModelPicker extends ConsumerWidget {
  const ModelPicker({
    super.key,
    required this.capability,
    required this.task,
    required this.selectedKey,
    required this.onSelected,
    this.horizontal = false,
  });

  final AiCapability capability;
  final AiTask task;

  /// The resolved selection (see [resolveSelection]).
  final String? selectedKey;
  final ValueChanged<String> onSelected;

  /// A horizontal rail for narrow screens; a vertical list otherwise.
  final bool horizontal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(capabilityCatalogProvider(capability));
    final palette = context.palette;

    return catalog.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(Space.lg),
        child: LinearProgressIndicator(),
      ),
      error: (error, _) => _Notice(
        icon: AppIcons.warningCircle,
        text: 'Models could not be loaded.',
        action: TextButton(
          onPressed: () => ref.invalidate(capabilityCatalogProvider(capability)),
          child: const Text('Retry'),
        ),
      ),
      data: (loaded) {
        final ranked = loaded.rankedFor(task);
        final notices = [
          for (final entry in loaded.unavailable.entries)
            _Notice(
              icon: AppIcons.plug,
              text: '${entry.key}: ${entry.value.message}',
              action: TextButton(
                onPressed: () =>
                    ref.invalidate(capabilityCatalogProvider(capability)),
                child: const Text('Retry'),
              ),
            ),
        ];

        if (ranked.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Notice(
                icon: AppIcons.cube,
                text: 'No model fits this task yet.',
              ),
              ...notices,
            ],
          );
        }

        if (horizontal) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: Sizes.modelRailHeight,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                  itemCount: ranked.length,
                  separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
                  itemBuilder: (context, index) => SizedBox(
                    width: Sizes.modelCardWidth,
                    child: ModelCard(
                      ranked: ranked[index],
                      selected: ranked[index].key == selectedKey,
                      onTap: () => onSelected(ranked[index].key),
                      compact: true,
                    ),
                  ),
                ),
              ),
              for (final notice in notices)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.lg,
                    Space.sm,
                    Space.lg,
                    0,
                  ),
                  child: notice,
                ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in ranked)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: ModelCard(
                  ranked: item,
                  selected: item.key == selectedKey,
                  onTap: () => onSelected(item.key),
                ),
              ),
            for (final notice in notices)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: notice,
              ),
            Text(
              '${ranked.length} of ${loaded.entries.length} models suit this task.',
              style: TypeTokens.bodySmall.copyWith(color: palette.textMuted),
            ),
          ],
        );
      },
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Icon(icon, size: Sizes.iconSm, color: palette.textMuted),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Text(
            text,
            style: TypeTokens.bodySmall.copyWith(color: palette.textSecondary),
          ),
        ),
        ?action,
      ],
    );
  }
}

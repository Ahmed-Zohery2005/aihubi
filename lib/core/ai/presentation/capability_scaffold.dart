import 'package:aihubi/app/routes.dart';
import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/presentation/ai_copy.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/section_label.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Shared layout for the three capability screens.
///
/// Wide screens: tasks and models in a side panel, the workspace on the
/// right. Narrow screens: tasks and a model rail on top, the workspace
/// below.
class CapabilityScaffold extends StatelessWidget {
  const CapabilityScaffold({
    super.key,
    required this.capability,
    required this.taskSelector,
    required this.modelPicker,
    required this.workspace,
  });

  final AiCapability capability;

  /// Builds the task selector; `wide` is true in the two-pane layout.
  final Widget Function(bool wide) taskSelector;

  /// Builds the model list (wide) or rail (narrow).
  final Widget Function(bool wide) modelPicker;

  final Widget workspace;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Icon(capability.icon, size: Sizes.iconLg, color: palette.brand),
            const SizedBox(width: Space.sm),
            Text(capability.title),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Providers and keys',
            onPressed: () => context.push(AppRoutes.providers),
            icon: const Icon(AppIcons.key, size: Sizes.iconMd),
          ),
          const SizedBox(width: Space.sm),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= Sizes.wideBreakpoint;
            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: Sizes.sidePanelWidth,
                    child: ListView(
                      padding: const EdgeInsets.all(Space.lg),
                      children: [
                        const SectionLabel('What do you need?'),
                        taskSelector(true),
                        const SizedBox(height: Space.xl),
                        const SectionLabel('Recommended models'),
                        modelPicker(true),
                      ],
                    ),
                  ),
                  const VerticalDivider(width: Sizes.hairline),
                  Expanded(child: workspace),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.lg,
                    Space.sm,
                    Space.lg,
                    Space.md,
                  ),
                  child: taskSelector(false),
                ),
                modelPicker(false),
                const SizedBox(height: Space.md),
                const Divider(),
                Expanded(child: workspace),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A centered column that keeps workspace content at a readable width.
class WorkspaceFrame extends StatelessWidget {
  const WorkspaceFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Sizes.contentMaxWidth),
        child: child,
      ),
    );
  }
}

/// Muted helper text shown in empty workspaces.
class WorkspaceHint extends StatelessWidget {
  const WorkspaceHint({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: Sizes.logoTileSm, color: palette.textMuted),
            const SizedBox(height: Space.md),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TypeTokens.body.copyWith(color: palette.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

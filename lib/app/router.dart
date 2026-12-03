import 'package:aihubi/app/routes.dart';
import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/features/compare/presentation/compare_screen.dart';
import 'package:aihubi/features/deck/presentation/deck_screen.dart';
import 'package:aihubi/features/rankings/presentation/rankings_screen.dart';
import 'package:aihubi/features/sources/presentation/sources_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

Modality? _modalityFrom(String? name) {
  for (final modality in Modality.values) {
    if (modality.name == name) return modality;
  }
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.deck,
    routes: [
      GoRoute(
        path: AppRoutes.deck,
        builder: (context, state) => const DeckScreen(),
        routes: [
          GoRoute(
            path: AppRoutes.modalityPattern.substring(1),
            redirect: (context, state) =>
                _modalityFrom(state.pathParameters['modality']) == null
                ? AppRoutes.deck
                : null,
            builder: (context, state) => RankingsScreen(
              modality: _modalityFrom(state.pathParameters['modality'])!,
            ),
          ),
          GoRoute(
            path: AppRoutes.compare.substring(1),
            builder: (context, state) => const CompareScreen(),
          ),
          GoRoute(
            path: AppRoutes.sources.substring(1),
            builder: (context, state) => const SourcesScreen(),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

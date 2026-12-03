import 'package:aihubi/app/app.dart';
import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/features/deck/presentation/deck_screen.dart';
import 'package:aihubi/features/rankings/presentation/rankings_screen.dart';
import 'package:aihubi/features/rankings/presentation/widgets/ranking_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void _useDesktopViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _pumpApp(WidgetTester tester, {List<TrendingModel>? trending}) async {
  _useDesktopViewport(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: offlineOverrides(trending: trending),
      child: const AihubiApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('deck shows every modality and the current leaders', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.byType(ModalityCard), findsNWidgets(Modality.values.length));
    for (final title in ['Video', 'Image', 'Text', 'Audio']) {
      expect(find.text(title), findsOneWidget);
    }
    // Leader of text-to-video, on its card and in the leaders table.
    expect(find.text('Clip Pro'), findsNWidgets(2));
    expect(find.textContaining('Rankings verified 27 Nov 2026'), findsOneWidget);
  });

  testWidgets('rankings are numbered and filters keep the numbers', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Video'));
    await tester.pumpAndSettle();
    expect(find.byType(RankingsScreen), findsOneWidget);
    expect(find.byType(RankingTile), findsNWidgets(3));
    expect(find.text('01'), findsOneWidget);
    expect(find.text('03'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Open weights'));
    await tester.pumpAndSettle();
    expect(find.byType(RankingTile), findsOneWidget);
    expect(find.text('Open Reel'), findsOneWidget);
    expect(find.text('02'), findsOneWidget);
  });

  testWidgets('trending view lists live open models', (tester) async {
    await _pumpApp(
      tester,
      trending: const [
        TrendingModel(
          id: 'Org/Fresh-Video',
          likes: 1200,
          downloads: 50000,
          trendingScore: 40,
        ),
      ],
    );

    await tester.tap(find.text('Video'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trending open models'));
    await tester.pumpAndSettle();

    expect(find.text('Fresh-Video'), findsOneWidget);
    expect(find.text('1.2K'), findsOneWidget);
  });

  testWidgets('picked models appear side by side in compare', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Video'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add to compare').first);
    await tester.pump();
    await tester.tap(find.byTooltip('Add to compare').first);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Compare'));
    await tester.pumpAndSettle();

    expect(find.text('Clip Pro'), findsOneWidget);
    expect(find.text('Open Reel'), findsOneWidget);
    expect(find.text('Rank'), findsOneWidget);
  });

  testWidgets('deck is usable on a phone-sized screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(overrides: offlineOverrides(), child: const AihubiApp()),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(DeckScreen), findsOneWidget);
  });
}

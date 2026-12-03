import 'package:aihubi/app/app.dart';
import 'package:aihubi/core/ai/ai_providers.dart';
import 'package:aihubi/core/theme/app_theme.dart';
import 'package:aihubi/features/deck/presentation/deck_screen.dart';
import 'package:aihubi/features/text/presentation/text_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

Widget _scope(Widget child) => ProviderScope(
  overrides: [
    aiRegistryProvider.overrideWithValue(mockRegistry()),
    credentialStoreProvider.overrideWithValue(MemoryCredentialStore()),
  ],
  child: child,
);

void _useDesktopViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('deck shows the three capabilities with model counts', (
    tester,
  ) async {
    _useDesktopViewport(tester);
    await tester.pumpWidget(
      _scope(MaterialApp(theme: AppTheme.dark, home: const DeckScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CapabilityCard), findsNWidgets(3));
    expect(find.text('Text'), findsOneWidget);
    expect(find.text('Video'), findsOneWidget);
    expect(find.text('Classification'), findsOneWidget);
    expect(find.text('1 model'), findsNWidgets(3));
  });

  testWidgets('opening Text and sending a prompt streams a reply', (
    tester,
  ) async {
    _useDesktopViewport(tester);
    await tester.pumpWidget(_scope(const AihubiApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    expect(find.byType(TextScreen), findsOneWidget);
    expect(find.text('Mock Echo'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'ping');
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();

    expect(find.textContaining('You wrote: "ping"'), findsOneWidget);
  });
}

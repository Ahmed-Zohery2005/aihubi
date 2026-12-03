import 'package:aihubi/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    // Failed loads show their error with a manual retry instead of
    // retrying silently in the background.
    ProviderScope(retry: (_, _) => null, child: const AihubiApp()),
  );
}

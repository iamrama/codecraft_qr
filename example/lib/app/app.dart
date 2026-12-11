import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'shell.dart';
import 'theme.dart';
import 'widgets/app_background.dart';

class CodeCraftStudioApp extends StatelessWidget {
  const CodeCraftStudioApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
        state: state,
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) => MaterialApp(
            title: 'CodeCraft QR Studio',
            debugShowCheckedModeBanner: false,
            themeMode: state.themeMode,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            builder: (context, child) => AppBackground(child: child ?? const SizedBox.shrink()),
            home: const HomeShell(),
          ),
        ),
      );
}

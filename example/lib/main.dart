import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = await AppState.load();
  runApp(CodeCraftStudioApp(state: state));
}

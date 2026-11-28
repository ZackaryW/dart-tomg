import 'package:tomgen/tomgen.dart';

/// Prints command help without generating files or launching build_runner.
Future<void> main() async {
  await TomgenApp().run(['help']);
}

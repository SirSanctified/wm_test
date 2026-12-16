import 'package:material_ui/material_ui.dart';

/// Shows [message] in a snack bar, replacing any that's showing, so quick
/// taps never queue a stack of them.
void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

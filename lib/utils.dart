import 'package:material_ui/material_ui.dart';

String themedAsset(BuildContext context, String name) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? 'assets/images/dark_$name' : 'assets/images/$name';
}

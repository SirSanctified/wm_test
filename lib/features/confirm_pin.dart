import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../core/models/security/pin_repository.dart';
import '../../core/validators/pin_rules.dart';

/// Asks for the PIN and only checks it, before something sensitive that
/// isn't a transfer, like adding the card to a phone wallet.
///
/// The sheet is rw_ui's RwPinSheet; this decides how a PIN is checked, so
/// screens never touch PinRepository themselves.
Future<WmPinSheetResult<bool>?> confirmPin(
  BuildContext context, {
  required String title,
  String? message,
}) {
  final pins = context.read<PinRepository>();
  return showWmPinSheet<bool>(
    context,
    title: title,
    message: message,
    pinLength: PinRules.length,
    // true for a right PIN, null for a wrong one: null is the sheet's
    // "try again".
    onSubmit: (pin) async => await pins.checkPin(pin) ? true : null,
  );
}

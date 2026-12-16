import 'package:wm_test/core/models/card/wiremit_card.dart';
import 'package:wm_ui/wm_ui.dart';

import 'bloc/card_state.dart';

/// How the screens name each wallet. Apple's and Google's own words, as
/// their guidelines ask: "Apple Wallet", "Google Wallet".
extension PhoneWalletText on PhoneWallet {
  String get label => switch (this) {
    PhoneWallet.apple => 'Apple Wallet',
    PhoneWallet.google => 'Google Wallet',
  };

  /// "this iPhone", "this phone".
  String get device => switch (this) {
    PhoneWallet.apple => 'this iPhone',
    PhoneWallet.google => 'this phone',
  };

  /// What the wallet's own sheet calls its confirm button.
  String get agreeLabel => switch (this) {
    PhoneWallet.apple => 'Agree',
    PhoneWallet.google => 'Accept & continue',
  };
}

/// The status chip's words and colour, and what screen readers hear.
extension WalletStatusLook on WalletStatus {
  String get label => switch (this) {
    WalletStatus.notAdded => 'Not in wallet',
    WalletStatus.adding => 'Adding…',
    WalletStatus.added => 'In wallet',
    WalletStatus.failed => 'Not added',
    WalletStatus.unavailable => 'No wallet',
  };

  WmTone get tone => switch (this) {
    WalletStatus.notAdded || WalletStatus.unavailable => WmTone.neutral,
    WalletStatus.adding => WmTone.warning,
    WalletStatus.added => WmTone.success,
    WalletStatus.failed => WmTone.error,
  };

  String get spoken => switch (this) {
    WalletStatus.notAdded => 'Not in your phone wallet',
    WalletStatus.adding => 'Being added to your phone wallet',
    WalletStatus.added => 'In your phone wallet',
    WalletStatus.failed => 'Couldn’t be added to your phone wallet',
    WalletStatus.unavailable => 'This phone has no wallet for cards',
  };
}

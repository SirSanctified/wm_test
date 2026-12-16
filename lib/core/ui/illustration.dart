import 'package:material_ui/material_ui.dart';

/// Every illustration this app shows, one value per picture, and no others:
/// add a value here when a screen needs a new one, along with its files.
///
/// Each picture is a pair of files in assets/images/: `name.png` for the
/// light theme and `dark_name.png` for the dark one.
enum Illustration {
  kycIntro('kyc_intro.png'),
  livenessFailed('liveness_failed.png'),
  kycInReview('kyc_in_review.png'),
  transferFailed('transfer_failed.png'),
  cardAdded('card_added.png'),
  cardFailed('card_failed.png');

  const Illustration(this.fileName);

  final String fileName;

  /// The light or dark file, so the tinted circles stay calm on a dark
  /// background.
  String assetFor(Brightness brightness) => brightness == Brightness.dark
      ? 'assets/images/dark_$fileName'
      : 'assets/images/$fileName';
}

/// Draws an [Illustration] for the current theme. Decorative: the words
/// beside it carry the meaning, so screen readers skip it.
class IllustrationImage extends StatelessWidget {
  const IllustrationImage(
    this.illustration, {
    this.height = 150,
    this.brightness,
    super.key,
  });

  final Illustration illustration;
  final double height;

  /// Forces the light or dark file, for a screen that is always dark (such
  /// as the camera screens) whatever the theme.
  final Brightness? brightness;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      illustration.assetFor(brightness ?? Theme.of(context).brightness),
      height: height,
      excludeFromSemantics: true,
      // A missing file leaves a gap instead of a red error box.
      errorBuilder: (_, _, _) => SizedBox(height: height),
    );
  }
}

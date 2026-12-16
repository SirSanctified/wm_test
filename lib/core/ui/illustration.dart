import 'package:material_ui/material_ui.dart';

/// Every illustration in the app, one value per picture.
///
/// The files come from the Assets page of the designs: a light set in
/// assets/illustrations/ and a dark set in assets/illustrations/dark/, with
/// 2.0x and 3.0x folders beside each.
enum Illustration {
  welcome('welcome_river.png'),
  kycIntro('kyc_intro.png'),
  cameraPermission('camera_permission.png'),
  cameraOff('camera_off.png'),
  livenessFailed('liveness_failed.png'),
  kycInReview('kyc_in_review.png'),
  transferSent('transfer_sent.png'),
  transferFailed('transfer_failed.png'),
  cardAdded('card_added.png'),
  cardFailed('card_failed.png'),
  activityEmpty('activity_empty.png');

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

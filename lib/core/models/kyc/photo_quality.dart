import 'dart:math';

/// How bright a photo is overall.
enum PhotoLight { tooDark, good, tooBright }

/// The checks Photo review runs on a document photo: is it big enough to
/// read, and is the light right?
///
/// Pure Dart: the app decodes the photo (Flutter's job) and hands over its
/// size and a small sample of its pixels. These are simple, honest
/// heuristics, not a document scanner: they catch the common bad photo
/// (dark room, glare, taken from too far away) before a real check would.
final class PhotoQuality {
  const PhotoQuality({
    required this.width,
    required this.height,
    required this.light,
  });

  /// From a sample of the photo's pixels in RGBA order, at any size.
  factory PhotoQuality.fromSample({
    required int width,
    required int height,
    required List<int> rgba,
  }) {
    return PhotoQuality(width: width, height: height, light: lightOf(rgba));
  }

  final int width;
  final int height;
  final PhotoLight light;

  /// Text on a card stays readable when the photo's long side has at least
  /// this many pixels.
  static const int minLongSide = 1000;

  /// Average brightness (0 to 255) below this reads as too dark.
  static const double darkBelow = 60;

  /// Average brightness above this reads as washed out by glare.
  static const double brightAbove = 215;

  bool get largeEnough => max(width, height) >= minLongSide;

  bool get passes => largeEnough && light == PhotoLight.good;

  /// The average perceived brightness of RGBA pixels, judged against
  /// [darkBelow] and [brightAbove].
  static PhotoLight lightOf(List<int> rgba) {
    final pixels = rgba.length ~/ 4;
    if (pixels == 0) return PhotoLight.good;
    var total = 0.0;
    for (var i = 0; i < pixels * 4; i += 4) {
      // The usual weights: green looks brightest to the eye, blue darkest.
      total += 0.2126 * rgba[i] + 0.7152 * rgba[i + 1] + 0.0722 * rgba[i + 2];
    }
    final average = total / pixels;
    if (average < darkBelow) return PhotoLight.tooDark;
    if (average > brightAbove) return PhotoLight.tooBright;
    return PhotoLight.good;
  }

  @override
  bool operator ==(Object other) =>
      other is PhotoQuality &&
      other.width == width &&
      other.height == height &&
      other.light == light;

  @override
  int get hashCode => Object.hash(width, height, light);

  @override
  String toString() => 'PhotoQuality(${width}x$height, $light)';
}

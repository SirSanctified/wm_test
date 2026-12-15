/// The types an upload may be, read from the file's first bytes.
enum UploadKind { jpeg, png, pdf }

/// The answer for one upload. The screen switches over it.
sealed class UploadCheck {
  const UploadCheck();
}

final class UploadAccepted extends UploadCheck {
  const UploadAccepted(this.kind);
  final UploadKind kind;
}

final class UploadTooLarge extends UploadCheck {
  const UploadTooLarge(this.sizeInBytes);
  final int sizeInBytes;
}

final class UploadUnsupported extends UploadCheck {
  const UploadUnsupported();
}

/// What makes an upload allowed. Pure Dart: the app reads the file.
abstract final class UploadRules {
  /// 5 MB, counted the way phones show file sizes (1 MB = 1,000,000 bytes).
  static const int maxBytes = 5 * 1000 * 1000;

  /// How many first bytes [kindOf] needs.
  static const int headerLength = 4;

  static UploadCheck check({
    required List<int> header,
    required int sizeInBytes,
  }) {
    final kind = kindOf(header);
    if (kind == null) return const UploadUnsupported();
    if (sizeInBytes > maxBytes) return UploadTooLarge(sizeInBytes);
    return UploadAccepted(kind);
  }

  static UploadKind? kindOf(List<int> header) => switch (header) {
    [0xFF, 0xD8, 0xFF, ...] => UploadKind.jpeg,
    [0x89, 0x50, 0x4E, 0x47, ...] => UploadKind.png,
    [0x25, 0x50, 0x44, 0x46, ...] => UploadKind.pdf, // "%PDF"
    _ => null,
  };
}

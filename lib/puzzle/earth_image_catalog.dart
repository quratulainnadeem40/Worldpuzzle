class EarthPuzzleImageSource {
  final int levelId;
  final String id;
  final String? title;
  final String? assetPath;

  const EarthPuzzleImageSource({
    required this.levelId,
    required this.id,
    this.title,
    required this.assetPath,
  });
}

class EarthImageCatalog {
  /// Each entry binds a stable level ID to a single bundled reference image.
  static const List<EarthPuzzleImageSource> images = [];

  static EarthPuzzleImageSource forLevel(int levelId) {
    for (final image in images) {
      if (image.levelId == levelId) return image;
    }

    return EarthPuzzleImageSource(
      levelId: levelId,
      id: 'earth-fallback-$levelId',
      assetPath: null,
    );
  }
}

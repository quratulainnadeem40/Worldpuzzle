class EarthPuzzleImageSource {
  final int levelId;
  final String id;
  final String title;
  final String artworkId;
  final String? assetPath;

  const EarthPuzzleImageSource({
    required this.levelId,
    required this.id,
    required this.title,
    required this.artworkId,
    this.assetPath,
  });
}

class EarthImageCatalog {
  static const List<EarthPuzzleImageSource> images = [
    EarthPuzzleImageSource(
      levelId: 1,
      id: 'earth-panda',
      title: 'Panda',
      artworkId: 'panda',
    ),
    EarthPuzzleImageSource(
      levelId: 2,
      id: 'earth-rabbit',
      title: 'Rabbit',
      artworkId: 'rabbit',
    ),
    EarthPuzzleImageSource(
      levelId: 3,
      id: 'earth-butterfly',
      title: 'Butterfly',
      artworkId: 'butterfly',
    ),
    EarthPuzzleImageSource(
      levelId: 4,
      id: 'earth-lion',
      title: 'Lion',
      artworkId: 'lion',
    ),
    EarthPuzzleImageSource(
      levelId: 5,
      id: 'earth-elephant',
      title: 'Elephant',
      artworkId: 'elephant',
    ),
    EarthPuzzleImageSource(
      levelId: 6,
      id: 'earth-parrot',
      title: 'Parrot',
      artworkId: 'parrot',
    ),
    EarthPuzzleImageSource(
      levelId: 7,
      id: 'earth-forest-friends',
      title: 'Forest Friends',
      artworkId: 'forest-friends',
    ),
    EarthPuzzleImageSource(
      levelId: 8,
      id: 'earth-nature-adventure',
      title: 'Nature Adventure',
      artworkId: 'nature-adventure',
    ),
    EarthPuzzleImageSource(
      levelId: 9,
      id: 'earth-jungle-deer',
      title: 'Jungle Deer',
      artworkId: 'jungle-deer',
    ),
    EarthPuzzleImageSource(
      levelId: 10,
      id: 'earth-hidden-waterfall',
      title: 'Hidden Waterfall',
      artworkId: 'hidden-waterfall',
    ),
    EarthPuzzleImageSource(
      levelId: 11,
      id: 'earth-apple-orchard',
      title: 'Apple Orchard',
      artworkId: 'apple-orchard',
    ),
    EarthPuzzleImageSource(
      levelId: 12,
      id: 'earth-tiger-glade',
      title: 'Tiger Glade',
      artworkId: 'tiger-glade',
    ),
    EarthPuzzleImageSource(
      levelId: 13,
      id: 'earth-sunflower-field',
      title: 'Sunflower Field',
      artworkId: 'sunflower-field',
    ),
    EarthPuzzleImageSource(
      levelId: 14,
      id: 'earth-strawberry-patch',
      title: 'Strawberry Patch',
      artworkId: 'strawberry-patch',
    ),
    EarthPuzzleImageSource(
      levelId: 15,
      id: 'earth-toucan-canopy',
      title: 'Toucan Canopy',
      artworkId: 'toucan-canopy',
    ),
    EarthPuzzleImageSource(
      levelId: 16,
      id: 'earth-orange-grove',
      title: 'Orange Grove',
      artworkId: 'orange-grove',
    ),
    EarthPuzzleImageSource(
      levelId: 17,
      id: 'earth-owl-pines',
      title: 'Owl in the Pines',
      artworkId: 'owl-pines',
    ),
    EarthPuzzleImageSource(
      levelId: 18,
      id: 'earth-grape-vineyard',
      title: 'Grape Vineyard',
      artworkId: 'grape-vineyard',
    ),
    EarthPuzzleImageSource(
      levelId: 19,
      id: 'earth-giraffe-savanna',
      title: 'Giraffe Savanna',
      artworkId: 'giraffe-savanna',
    ),
    EarthPuzzleImageSource(
      levelId: 20,
      id: 'earth-mushroom-woodland',
      title: 'Mushroom Woodland',
      artworkId: 'mushroom-woodland',
    ),
    EarthPuzzleImageSource(
      levelId: 21,
      id: 'earth-turtle-lagoon',
      title: 'Turtle Lagoon',
      artworkId: 'turtle-lagoon',
    ),
    EarthPuzzleImageSource(
      levelId: 22,
      id: 'earth-rose-garden',
      title: 'Rose Garden',
      artworkId: 'rose-garden',
    ),
    EarthPuzzleImageSource(
      levelId: 23,
      id: 'earth-bluebird-meadow',
      title: 'Bluebird Meadow',
      artworkId: 'bluebird-meadow',
    ),
    EarthPuzzleImageSource(
      levelId: 24,
      id: 'earth-pumpkin-patch',
      title: 'Pumpkin Patch',
      artworkId: 'pumpkin-patch',
    ),
    EarthPuzzleImageSource(
      levelId: 25,
      id: 'earth-alpine-goat',
      title: 'Alpine Goat',
      artworkId: 'alpine-goat',
    ),
  ];

  static final Map<int, EarthPuzzleImageSource> _byLevel = _indexImages();

  static Map<int, EarthPuzzleImageSource> _indexImages() {
    final byLevel = <int, EarthPuzzleImageSource>{};
    final ids = <String>{};
    final artworkIds = <String>{};
    final assetPaths = <String>{};
    for (final image in images) {
      if (image.levelId < 1 ||
          image.id.isEmpty ||
          image.title.isEmpty ||
          image.artworkId.isEmpty ||
          byLevel.containsKey(image.levelId) ||
          !ids.add(image.id) ||
          !artworkIds.add(image.artworkId) ||
          (image.assetPath != null && !assetPaths.add(image.assetPath!))) {
        throw StateError(
          'Earth image catalog entries must have unique level, image, '
          'artwork, and asset assignments.',
        );
      }
      byLevel[image.levelId] = image;
    }
    return Map.unmodifiable(byLevel);
  }

  static EarthPuzzleImageSource forLevel(int levelId) {
    if (levelId < 1) {
      throw ArgumentError.value(
          levelId, 'levelId', 'Must be a positive level.');
    }

    final image = _byLevel[levelId];
    if (image == null) {
      return EarthPuzzleImageSource(
        levelId: levelId,
        id: 'earth-generated-$levelId',
        title: 'Wildlife Wonder $levelId',
        artworkId: 'generated-earth-$levelId',
      );
    }
    return image;
  }
}

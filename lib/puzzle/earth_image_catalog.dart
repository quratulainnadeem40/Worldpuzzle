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
  static const int kBundledPhotographicLevelCount = 200;

  static const List<EarthPuzzleImageSource> images = [
    EarthPuzzleImageSource(
      levelId: 1,
      id: 'earth-panda',
      title: 'Panda',
      artworkId: 'panda',
      assetPath: 'assets/images/planet1/earth_01_panda.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 2,
      id: 'earth-rabbit',
      title: 'Rabbit',
      artworkId: 'rabbit',
      assetPath: 'assets/images/planet1/earth_02_rabbit.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 3,
      id: 'earth-butterfly',
      title: 'Butterfly',
      artworkId: 'butterfly',
      assetPath: 'assets/images/planet1/earth_03_butterfly.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 4,
      id: 'earth-lion',
      title: 'Lion',
      artworkId: 'lion',
      assetPath: 'assets/images/planet1/earth_04_lion.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 5,
      id: 'earth-elephant',
      title: 'Elephant',
      artworkId: 'elephant',
      assetPath: 'assets/images/planet1/earth_05_elephant.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 6,
      id: 'earth-parrot',
      title: 'Parrot',
      artworkId: 'parrot',
      assetPath: 'assets/images/planet1/earth_06_parrot.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 7,
      id: 'earth-forest-friends',
      title: 'Forest Friends',
      artworkId: 'forest-friends',
      assetPath: 'assets/images/planet1/earth_07_forest_friends.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 8,
      id: 'earth-nature-adventure',
      title: 'Nature Adventure',
      artworkId: 'nature-adventure',
      assetPath: 'assets/images/planet1/earth_08_nature_adventure.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 9,
      id: 'earth-jungle-deer',
      title: 'Jungle Deer',
      artworkId: 'jungle-deer',
      assetPath: 'assets/images/planet1/earth_09_jungle_deer.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 10,
      id: 'earth-hidden-waterfall',
      title: 'Hidden Waterfall',
      artworkId: 'hidden-waterfall',
      assetPath: 'assets/images/planet1/earth_10_hidden_waterfall.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 11,
      id: 'earth-apple-orchard',
      title: 'Apple Orchard',
      artworkId: 'apple-orchard',
      assetPath: 'assets/images/planet1/earth_11_apple_orchard.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 12,
      id: 'earth-tiger-glade',
      title: 'Tiger Glade',
      artworkId: 'tiger-glade',
      assetPath: 'assets/images/planet1/earth_12_tiger_glade.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 13,
      id: 'earth-sunflower-field',
      title: 'Sunflower Field',
      artworkId: 'sunflower-field',
      assetPath: 'assets/images/planet1/earth_13_sunflower_field.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 14,
      id: 'earth-strawberry-patch',
      title: 'Strawberry Patch',
      artworkId: 'strawberry-patch',
      assetPath: 'assets/images/planet1/earth_14_strawberry_patch.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 15,
      id: 'earth-toucan-canopy',
      title: 'Toucan Canopy',
      artworkId: 'toucan-canopy',
      assetPath: 'assets/images/planet1/earth_15_toucan_canopy.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 16,
      id: 'earth-orange-grove',
      title: 'Orange Grove',
      artworkId: 'orange-grove',
      assetPath: 'assets/images/planet1/earth_16_orange_grove.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 17,
      id: 'earth-owl-pines',
      title: 'Owl in the Pines',
      artworkId: 'owl-pines',
      assetPath: 'assets/images/planet1/earth_17_owl_pines.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 18,
      id: 'earth-grape-vineyard',
      title: 'Grape Vineyard',
      artworkId: 'grape-vineyard',
      assetPath: 'assets/images/planet1/earth_18_grape_vineyard.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 19,
      id: 'earth-giraffe-savanna',
      title: 'Giraffe Savanna',
      artworkId: 'giraffe-savanna',
      assetPath: 'assets/images/planet1/earth_19_giraffe_savanna.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 20,
      id: 'earth-mushroom-woodland',
      title: 'Mushroom Woodland',
      artworkId: 'mushroom-woodland',
      assetPath: 'assets/images/planet1/earth_20_mushroom_woodland.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 21,
      id: 'earth-turtle-lagoon',
      title: 'Turtle Lagoon',
      artworkId: 'turtle-lagoon',
      assetPath: 'assets/images/planet1/earth_21_turtle_lagoon.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 22,
      id: 'earth-rose-garden',
      title: 'Rose Garden',
      artworkId: 'rose-garden',
      assetPath: 'assets/images/planet1/earth_22_rose_garden.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 23,
      id: 'earth-bluebird-meadow',
      title: 'Bluebird Meadow',
      artworkId: 'bluebird-meadow',
      assetPath: 'assets/images/planet1/earth_23_bluebird_meadow.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 24,
      id: 'earth-pumpkin-patch',
      title: 'Pumpkin Patch',
      artworkId: 'pumpkin-patch',
      assetPath: 'assets/images/planet1/earth_24_pumpkin_patch.jpg',
    ),
    EarthPuzzleImageSource(
      levelId: 25,
      id: 'earth-alpine-goat',
      title: 'Alpine Goat',
      artworkId: 'alpine-goat',
      assetPath: 'assets/images/planet1/earth_25_alpine_goat.jpg',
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
      if (levelId <= 200) {
        final paddedLevel =
            levelId.toString().padLeft(levelId < 100 ? 2 : 3, '0');
        return EarthPuzzleImageSource(
          levelId: levelId,
          id: 'earth-$paddedLevel-unlimited',
          title: 'Earth Photograph $levelId',
          artworkId: 'photograph-$levelId',
          assetPath: 'assets/images/planet1/earth_${paddedLevel}_unlimited.jpg',
        );
      }
      final poolLevel = 26 + ((levelId - 201) % 175);
      final normalizedPoolLevel = poolLevel < 26 ? poolLevel + 175 : poolLevel;
      final paddedPoolLevel = normalizedPoolLevel.toString().padLeft(3, '0');
      return EarthPuzzleImageSource(
        levelId: levelId,
        id: 'earth-generated-$levelId',
        title: 'Wildlife Wonder $levelId',
        artworkId: 'generated-earth-$levelId',
        assetPath:
            'assets/images/planet1/earth_${paddedPoolLevel}_unlimited.jpg',
      );
    }
    return image;
  }
}

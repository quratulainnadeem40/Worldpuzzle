import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../data/bikes.dart';
import '../data/wardrobe.dart';

/// A sprite plus the real-world size its picture covers, so it can be drawn
/// at the right scale on the road.
class SpriteSheet {
  const SpriteSheet(this.image, this.widthM, this.lengthM);
  final ui.Image image;
  final double widthM;
  final double lengthM;
}

/// Every image the game draws, decoded once at start-up and shared by the
/// game and the Flutter screens. Rendered by tool/sprites/make_sprites.py.
abstract final class Sprites {
  static final _images = <String, ui.Image>{};
  static bool ready = false;

  /// Bike and rider layers all share this canvas, in metres.
  static const bikeWidth = 1.4;
  static const bikeLength = 2.4;

  static const _bikeShapes = [
    'commuter', 'scooty', 'cargo', 'standard', 'naked', 'trail', 'cruiser', 'electric', 'sport', 'tourer', //
  ];
  static const _vehicles = {
    'car_blue': (2.3, 4.8, 4.4),
    'car_red': (2.3, 4.8, 4.4),
    'car_white': (2.3, 4.8, 4.4),
    'car_taxi': (2.3, 4.8, 4.4),
    'car_green': (2.3, 4.8, 4.4),
    'bus': (3.0, 11.4, 11.0),
    'truck': (3.0, 9.4, 9.0),
    'rickshaw': (1.8, 3.3, 3.0),
    'qingqi': (1.8, 3.3, 3.0),
    'bicycle': (0.9, 2.0, 1.8),
  };

  static Future<void> load() async {
    if (ready) return;
    final names = [
      for (final s in _bikeShapes) ...['bike_${s}_under', 'bike_${s}_paint', 'bike_${s}_over'],
      'rider_outfit',
      'rider_skin',
      'head_topi',
      'head_cap',
      'head_pagri',
      'head_helmet',
      'head_helmet_visor',
      'head_hair',
      'cup',
      'coin',
      'magnet',
      'bolt',
      ..._vehicles.keys,
    ];
    await Future.wait(names.map((n) async {
      try {
        final data = await rootBundle.load('assets/teatilt/sprites/$n.png');
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        _images[n] = (await codec.getNextFrame()).image;
      } catch (_) {
        // A missing sprite is drawn as nothing rather than crashing the game.
      }
    }));
    ready = true;
  }

  static ui.Image? image(String name) => _images[name];

  static ui.Image? get coin => _images['coin'];
  static ui.Image? get magnet => _images['magnet'];
  static ui.Image? get bolt => _images['bolt'];
  static ui.Image? get cup => _images['cup'];

  /// A vehicle sprite and the length of the vehicle body inside it.
  static (SpriteSheet, double)? vehicle(String name) {
    final img = _images[name];
    final dims = _vehicles[name];
    if (img == null || dims == null) return null;
    return (SpriteSheet(img, dims.$1, dims.$2), dims.$3);
  }

  static final _paint = Paint()..filterQuality = FilterQuality.medium;

  /// Draws [img] filling [dst]. [tint] multiplies the colours, which is how
  /// the neutral grey paint, outfit and headwear layers get their colour.
  static void draw(Canvas canvas, ui.Image? img, Rect dst, {Color? tint, double opacity = 1}) {
    if (img == null) return;
    _paint
      ..colorFilter = tint == null ? null : ColorFilter.mode(tint, BlendMode.modulate)
      ..color = Color.fromRGBO(255, 255, 255, opacity);
    canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst, _paint);
    _paint.colorFilter = null;
  }

  static String _head(Headwear h) => switch (h) {
        Headwear.topi => 'head_topi',
        Headwear.cap => 'head_cap',
        Headwear.pagri => 'head_pagri',
        Headwear.helmet => 'head_helmet',
        Headwear.none => 'head_hair',
      };

  /// Bike, with or without its rider, top-down with the front pointing up.
  /// [dst] is the shared bike canvas ([bikeWidth] × [bikeLength] metres).
  static void drawBike(Canvas canvas, Rect dst, Bike bike, Color paint, {RiderLook? rider}) {
    final shape = bike.shape.name;
    draw(canvas, _images['bike_${shape}_under'], dst);
    draw(canvas, _images['bike_${shape}_paint'], dst, tint: paint);
    draw(canvas, _images['bike_${shape}_over'], dst);
    if (rider == null) return;
    draw(canvas, _images['rider_outfit'], dst, tint: rider.outfitColour);
    draw(canvas, _images['rider_skin'], dst, tint: rider.skinColour);
    final head = rider.headwear;
    draw(canvas, _images[_head(head)], dst, tint: head == Headwear.none ? null : rider.accentColour);
    if (head == Headwear.helmet) draw(canvas, _images['head_helmet_visor'], dst);
  }

  /// The bike canvas rectangle for a bike centred at [centre].
  static Rect bikeRect(Offset centre, double ppm) =>
      Rect.fromCenter(center: centre, width: bikeWidth * ppm, height: bikeLength * ppm);
}

/// Draws a bike (and rider) sprite in a widget, optionally turned sideways
/// so it faces right, the way garages show their machines.
class BikeSpritePainter extends CustomPainter {
  const BikeSpritePainter(this.bike, this.colour, {this.rider, this.sideways = true});

  final Bike bike;
  final Color colour;
  final RiderLook? rider;
  final bool sideways;

  @override
  void paint(Canvas canvas, Size size) {
    final long = sideways ? size.width : size.height;
    final short = sideways ? size.height : size.width;
    final ppm = (long / Sprites.bikeLength).clamp(0, short / Sprites.bikeWidth).toDouble();
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    if (sideways) canvas.rotate(1.5707963);
    Sprites.drawBike(canvas, Sprites.bikeRect(Offset.zero, ppm), bike, colour, rider: rider);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BikeSpritePainter old) =>
      old.bike.id != bike.id || old.colour != colour || old.rider != rider || old.sideways != sideways;
}

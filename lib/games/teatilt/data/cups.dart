/// A cup's behaviour on the tray.
///
/// [damping] is how quickly the liquid settles (matka clay soaks up motion,
/// thin glass doesn't). [lip] is the slosh angle in radians the cup can take
/// before tea goes over the rim when it is full. [sensitivity] scales how
/// hard acceleration pushes the liquid around.
class CupType {
  const CupType({
    required this.id,
    required this.name,
    required this.blurb,
    required this.damping,
    required this.lip,
    required this.sensitivity,
    required this.payMultiplier,
  });

  final String id;
  final String name;
  final String blurb;
  final double damping;
  final double lip;
  final double sensitivity;
  final double payMultiplier;
}

abstract final class Cups {
  static const steel = CupType(
    id: 'steel',
    name: 'Steel Glass',
    blurb: 'Roadside classic. Tall walls, forgiving.',
    damping: 0.34,
    lip: 0.42,
    sensitivity: 0.8,
    payMultiplier: 0.9,
  );

  static const normal = CupType(
    id: 'normal',
    name: 'Chai Cup',
    blurb: 'The everyday cup. Behaves itself if you do.',
    damping: 0.26,
    lip: 0.36,
    sensitivity: 1.0,
    payMultiplier: 1.0,
  );

  static const matka = CupType(
    id: 'matka',
    name: 'Clay Kulhad',
    blurb: 'Heavy clay calms the tea, but the rim is shallow.',
    damping: 0.42,
    lip: 0.30,
    sensitivity: 0.85,
    payMultiplier: 1.15,
  );

  static const glass = CupType(
    id: 'glass',
    name: 'Glass Chai',
    blurb: 'Thin glass, filled to the brim. Every bump shows.',
    damping: 0.16,
    lip: 0.30,
    sensitivity: 1.15,
    payMultiplier: 1.25,
  );

  static const karak = CupType(
    id: 'karak',
    name: 'Karak Cup',
    blurb: 'Small and strong. Sloshes fast, settles fast.',
    damping: 0.30,
    lip: 0.27,
    sensitivity: 1.3,
    payMultiplier: 1.3,
  );

  static const ceramic = CupType(
    id: 'ceramic',
    name: 'Royal Ceramic',
    blurb: 'Fit for royalty. Royal orders only.',
    damping: 0.22,
    lip: 0.26,
    sensitivity: 1.2,
    payMultiplier: 1.6,
  );

  static const all = [steel, normal, matka, glass, karak, ceramic];

  static CupType byId(String id) => all.firstWhere((c) => c.id == id, orElse: () => normal);
}

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/theme/app_text.dart';
import '../../core/theme/palette.dart';
import '../../game/control_layout.dart';
import '../../game/controls.dart';
import '../../game/hud_state.dart';
import '../../game/level_layout.dart';

/// Default pad sizes before the player's scale is applied.
Size padSize(ControlPad pad, double scale) {
  final base = switch (pad) {
    ControlPad.left || ControlPad.right => const Size(80, 80),
    ControlPad.brake => const Size(84, 96),
    ControlPad.race => const Size(88, 132),
    ControlPad.turbo => const Size(66, 66),
  };
  return base * scale;
}

/// How a pad looks, shared by the ride and the layout editor.
class PadFace extends StatelessWidget {
  const PadFace({
    super.key,
    required this.pad,
    required this.size,
    this.pressed = false,
    this.opacity = 0.88,
    this.turboCharge = 1,
    this.turboActive = false,
    this.turboLeft = 0,
    this.highlight = false,
  });

  final ControlPad pad;
  final Size size;
  final bool pressed;
  final double opacity;
  final double turboCharge;
  final bool turboActive;
  final double turboLeft;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    if (pad == ControlPad.turbo) {
      return _TurboFace(
        size: size,
        charge: turboCharge,
        active: turboActive,
        left: turboLeft,
        opacity: opacity,
        highlight: highlight,
      );
    }

    final active = pad == ControlPad.brake ? const Color(0xFFE0675A) : Palette.gold;
    final fg = pressed ? Palette.maroonDeep : Palette.ivory;
    final (icon, label) = switch (pad) {
      ControlPad.left => (Icons.chevron_left_rounded, null),
      ControlPad.right => (Icons.chevron_right_rounded, null),
      ControlPad.brake => (Icons.stop_circle_outlined, 'Brake'),
      ControlPad.race => (Icons.keyboard_double_arrow_up_rounded, 'Race'),
      ControlPad.turbo => (Icons.bolt_rounded, null),
    };

    return AnimatedScale(
      duration: const Duration(milliseconds: 80),
      scale: pressed ? 0.94 : 1,
      child: Container(
        width: size.width,
        height: size.height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pressed ? active : Palette.maroon.withValues(alpha: opacity),
          borderRadius: BorderRadius.circular(size.shortestSide * 0.27),
          border: Border.all(color: highlight ? Palette.ivory : Palette.gold, width: highlight ? 3 : 2),
        ),
        child: FittedBox(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: label == null ? 44 : 28, color: fg),
              if (label != null) Text(label, style: AppText.title(14, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The turbo button. The ring fills as the meter charges; only when it is
/// completely full does the button glow and pulse, ready to tap. While the
/// turbo burns the ring drains back to empty.
class _TurboFace extends StatefulWidget {
  const _TurboFace({
    required this.size,
    required this.charge,
    required this.active,
    required this.left,
    required this.opacity,
    required this.highlight,
  });

  final Size size;
  final double charge;
  final bool active;
  final double left;
  final double opacity;
  final bool highlight;

  @override
  State<_TurboFace> createState() => _TurboFaceState();
}

class _TurboFaceState extends State<_TurboFace> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );

  bool get _ready => widget.charge >= 1 && !widget.active;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _TurboFace old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (_ready && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!_ready && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const flame = Color(0xFFFF8A3D);
    final size = widget.size;
    final ring = widget.active ? widget.left : widget.charge.clamp(0.0, 1.0);

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final glow = _ready ? 0.45 + 0.55 * _pulse.value : 0.0;
        return SizedBox(
          width: size.width,
          height: size.height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_ready)
                Container(
                  width: size.width,
                  height: size.height,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: flame.withValues(alpha: 0.7 * glow),
                          blurRadius: 18 + 14 * glow,
                          spreadRadius: 2 + 4 * glow),
                    ],
                  ),
                ),
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: ring,
                  strokeWidth: 5,
                  color: _ready ? Color.lerp(flame, const Color(0xFFFFE08A), glow) : flame,
                  backgroundColor: Palette.maroonDeep,
                ),
              ),
              Container(
                width: size.width * 0.76,
                height: size.height * 0.76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.active
                      ? flame
                      : _ready
                          ? Color.lerp(Palette.maroonLight, flame, glow)
                          : Palette.maroon.withValues(alpha: widget.opacity * 0.8),
                  border: widget.highlight ? Border.all(color: Palette.ivory, width: 3) : null,
                ),
                child: Icon(
                  Icons.bolt_rounded,
                  size: size.width * 0.42,
                  color: _ready || widget.active ? Palette.ivory : Palette.maroonLine,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Picks the control layout for the player's chosen scheme.
class RideControls extends StatelessWidget {
  const RideControls({
    super.key,
    required this.scheme,
    required this.layout,
    required this.input,
    required this.hud,
    required this.currentLane,
    required this.enabled,
    this.tiltSensitivity = 1,
    this.invertTilt = false,
  });

  final ControlScheme scheme;
  final ControlLayout layout;
  final RideInput input;
  final ValueListenable<HudState> hud;
  final int Function() currentLane;
  final bool enabled;
  final double tiltSensitivity;
  final bool invertTilt;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !enabled,
      child: switch (scheme) {
        ControlScheme.buttons => _PadControls(
            key: const ValueKey('buttons'),
            input: input,
            hud: hud,
            layout: layout,
            steering: true,
          ),
        ControlScheme.tilt => _TiltSteering(
            key: const ValueKey('tilt'),
            input: input,
            sensitivity: tiltSensitivity,
            invert: invertTilt,
            active: enabled,
            child: _PadControls(input: input, hud: hud, layout: layout, steering: false),
          ),
      },
    );
  }
}

// --------------------------------------------------------------- pad scheme

/// Pads placed wherever the player put them in the layout editor.
class _PadControls extends StatefulWidget {
  const _PadControls({
    super.key,
    required this.input,
    required this.hud,
    required this.layout,
    required this.steering,
  });

  final RideInput input;
  final ValueListenable<HudState> hud;
  final ControlLayout layout;
  final bool steering;

  @override
  State<_PadControls> createState() => _PadControlsState();
}

class _PadControlsState extends State<_PadControls> {
  final _held = <ControlPad, Set<int>>{};

  bool _isDown(ControlPad pad) => _held[pad]?.isNotEmpty ?? false;

  void _touch(ControlPad pad, int pointer, bool down) {
    final set = _held.putIfAbsent(pad, () => {});
    final was = set.isNotEmpty;
    down ? set.add(pointer) : set.remove(pointer);
    if (was == set.isNotEmpty) return;

    if (set.isNotEmpty) HapticFeedback.selectionClick();
    final input = widget.input;
    switch (pad) {
      case ControlPad.race:
        input.race = _isDown(pad) ? 1 : 0;
      case ControlPad.brake:
        input.brake = _isDown(pad);
      case ControlPad.left:
      case ControlPad.right:
        input.steer = (_isDown(ControlPad.right) ? 1.0 : 0.0) - (_isDown(ControlPad.left) ? 1.0 : 0.0);
      case ControlPad.turbo:
        if (down) input.requestNitro();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pads = ControlPad.values.where((p) => widget.steering || (p != ControlPad.left && p != ControlPad.right));

    return LayoutBuilder(builder: (context, c) {
      final area = Size(c.maxWidth, c.maxHeight);
      return Stack(
        children: [
          if (!widget.steering)
            Positioned(
              left: 0,
              right: 0,
              bottom: 24 + MediaQuery.paddingOf(context).bottom,
              child: Text('Hold level for the middle lane, tilt to steer',
                  textAlign: TextAlign.center, style: AppText.body(13, color: Palette.ivory, weight: 800)),
            ),
          for (final pad in pads) _place(pad, area),
        ],
      );
    });
  }

  Widget _place(ControlPad pad, Size area) {
    final slot = widget.layout[pad];
    final size = padSize(pad, slot.scale);
    final left = (slot.position.dx * area.width - size.width / 2).clamp(0.0, area.width - size.width);
    final top = (slot.position.dy * area.height - size.height / 2).clamp(0.0, area.height - size.height);

    Widget face(HudState? hud) => PadFace(
          pad: pad,
          size: size,
          pressed: _isDown(pad),
          opacity: widget.layout.opacity,
          turboCharge: hud?.nitro ?? 0,
          turboActive: hud?.nitroActive ?? false,
          turboLeft: hud?.nitroLeft ?? 0,
        );

    return Positioned(
      left: left,
      top: top,
      child: Semantics(
        button: true,
        label: pad.label,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _touch(pad, e.pointer, true),
          onPointerUp: (e) => _touch(pad, e.pointer, false),
          onPointerCancel: (e) => _touch(pad, e.pointer, false),
          child: pad == ControlPad.turbo
              ? ValueListenableBuilder<HudState>(
                  valueListenable: widget.hud,
                  builder: (context, hud, _) => face(hud),
                )
              : face(null),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------- tilt

class _TiltSteering extends StatefulWidget {
  const _TiltSteering({
    super.key,
    required this.input,
    required this.sensitivity,
    required this.invert,
    required this.active,
    required this.child,
  });

  final RideInput input;
  final double sensitivity;
  final bool invert;
  final bool active;
  final Widget child;

  @override
  State<_TiltSteering> createState() => _TiltSteeringState();
}

class _TiltSteeringState extends State<_TiltSteering> {
  StreamSubscription<AccelerometerEvent>? _sub;
  double? _centre;
  double _roll = 0;
  bool _unavailable = false;

  /// Tilting this far (in degrees, at normal sensitivity) reaches the
  /// outer lane. Phone level = middle lane, like holding a steering wheel.
  static const _fullTilt = 20.0;

  @override
  void initState() {
    super.initState();
    _sub = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen(
      _onTilt,
      onError: (_) {
        if (mounted) setState(() => _unavailable = true);
      },
      cancelOnError: true,
    );
  }

  /// Side-to-side roll in degrees, independent of how far the phone is
  /// tipped towards the player.
  static double _rollOf(AccelerometerEvent e) {
    final rest = sqrt(e.y * e.y + e.z * e.z);
    return atan2(e.x, rest) * 180 / pi;
  }

  void _onTilt(AccelerometerEvent e) {
    final roll = _rollOf(e);
    // Gentle smoothing removes hand jitter without adding noticeable lag.
    _roll += (roll - _roll) * 0.25;

    // During the countdown and while paused, however the player is holding
    // the phone becomes "level". So it recentres every time a ride starts
    // or resumes.
    if (!widget.active || _centre == null) {
      _centre = _roll;
      widget.input.targetLateral = null;
      return;
    }

    var tilt = _centre! - _roll;
    if (tilt.abs() < 1.5) tilt = 0;
    var share = (tilt / (_fullTilt / widget.sensitivity)).clamp(-1.0, 1.0);
    if (widget.invert) share = -share;
    widget.input.targetLateral = share * Road.laneWidth * 1.1;
  }

  @override
  void dispose() {
    _sub?.cancel();
    widget.input.targetLateral = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: widget.child),
        if (_unavailable)
          Positioned(
            left: 16,
            right: 16,
            top: 0,
            child: Text(
              'This phone has no tilt sensor. Choose Buttons in Controls.',
              textAlign: TextAlign.center,
              style: AppText.strong(13, color: Palette.danger),
            ),
          ),
      ],
    );
  }
}

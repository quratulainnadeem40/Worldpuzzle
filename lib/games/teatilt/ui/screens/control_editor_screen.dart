import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_text.dart';
import '../../core/theme/palette.dart';
import '../../game/control_layout.dart';
import '../../game/controls.dart';
import '../../state/profile.dart';
import 'ride_controls.dart';

/// Drag the pads where your thumbs want them, pinch or use − / + to resize,
/// then save. The settings panel and the pad area never overlap, so every
/// button stays tappable on small phones.
class ControlEditorScreen extends StatefulWidget {
  const ControlEditorScreen({super.key});

  @override
  State<ControlEditorScreen> createState() => _ControlEditorScreenState();
}

class _ControlEditorScreenState extends State<ControlEditorScreen> {
  late ControlLayout _layout = context.read<Profile>().layout;
  late final ControlLayout _original = _layout;
  ControlPad _selected = ControlPad.race;
  double _pinchStart = 1;

  /// Same share of the screen the controls get during a ride, so what you
  /// arrange here is exactly what you get on the road.
  static const _areaShare = 0.45;
  static const _minScale = 0.7;
  static const _maxScale = 1.5;

  bool get _dirty => _layout != _original;

  bool get _steering => context.read<Profile>().controls != ControlScheme.tilt;

  Iterable<ControlPad> get _pads =>
      ControlPad.values.where((p) => _steering || (p != ControlPad.left && p != ControlPad.right));

  void _move(ControlPad pad, Offset delta, Size area) {
    final slot = _layout[pad];
    final p = slot.position + Offset(delta.dx / area.width, delta.dy / area.height);
    setState(() {
      _layout = _layout.withSlot(pad, slot.copyWith(position: Offset(p.dx.clamp(0.0, 1.0), p.dy.clamp(0.0, 1.0))));
    });
  }

  void _resize(ControlPad pad, double scale) {
    final slot = _layout[pad];
    setState(() => _layout = _layout.withSlot(pad, slot.copyWith(scale: scale.clamp(_minScale, _maxScale))));
  }

  Future<void> _save() async {
    await context.read<Profile>().saveLayout(_layout);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Controls saved')));
    Navigator.of(context).pop();
  }

  Future<void> _leave() async {
    if (!_dirty) {
      Navigator.of(context).pop();
      return;
    }
    final choice = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.maroon,
        title: Text('Save your layout?', style: AppText.title(20)),
        content: Text('You moved or resized some buttons.', style: AppText.body(15)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Discard')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    if (choice) {
      await _save();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final areaHeight = screen.height * _areaShare;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: Palette.maroon,
        body: Column(
          children: [
            Expanded(child: SafeArea(bottom: false, child: _panel())),
            SizedBox(
              height: areaHeight,
              width: screen.width,
              child: LayoutBuilder(
                builder: (context, c) {
                  final area = Size(c.maxWidth, c.maxHeight);
                  return Stack(
                    children: [
                      const Positioned.fill(child: CustomPaint(painter: _RoadPreview())),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(top: BorderSide(color: Palette.gold.withValues(alpha: 0.6), width: 2)),
                            ),
                          ),
                        ),
                      ),
                      for (final pad in _pads) _pad(pad, area),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pad(ControlPad pad, Size area) {
    final slot = _layout[pad];
    final size = padSize(pad, slot.scale);
    final left = (slot.position.dx * area.width - size.width / 2).clamp(0.0, area.width - size.width);
    final top = (slot.position.dy * area.height - size.height / 2).clamp(0.0, area.height - size.height);

    return Positioned(
      left: left,
      top: top,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selected = pad),
        // One finger drags, two fingers pinch to resize.
        onScaleStart: (_) => setState(() {
          _selected = pad;
          _pinchStart = _layout[pad].scale;
        }),
        onScaleUpdate: (d) {
          if (d.pointerCount > 1) {
            _resize(pad, _pinchStart * d.scale);
          } else {
            _move(pad, d.focalPointDelta, area);
          }
        },
        child: PadFace(pad: pad, size: size, opacity: _layout.opacity, highlight: pad == _selected),
      ),
    );
  }

  Widget _panel() {
    final slot = _layout[_selected];
    final percent = (slot.scale * 100).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Back',
              onPressed: _leave,
              icon: const Icon(Icons.arrow_back_rounded, color: Palette.ivory),
            ),
            Expanded(child: Text('Customise controls', style: AppText.title(19))),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Palette.gold,
                foregroundColor: Palette.maroonDeep,
                minimumSize: const Size(88, 44),
              ),
              onPressed: _save,
              child: Text('Save', style: AppText.strong(15, color: Palette.maroonDeep)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Tap a button to select it, drag it to move. Pinch with two fingers or use − / + to resize.',
          style: AppText.body(13, color: Palette.ivoryDim),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Palette.maroonLine),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final pad in _pads)
                    ChoiceChip(
                      label: Text(
                        pad.label,
                        style:
                            AppText.body(13, color: pad == _selected ? Palette.maroonDeep : Palette.ivory, weight: 800),
                      ),
                      selected: pad == _selected,
                      selectedColor: Palette.gold,
                      backgroundColor: Palette.maroon,
                      side: const BorderSide(color: Palette.gold),
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _selected = pad),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('Size', style: AppText.strong(15)),
                  const Spacer(),
                  _StepButton(
                    icon: Icons.remove_rounded,
                    onTap: slot.scale > _minScale ? () => _resize(_selected, slot.scale - 0.1) : null,
                  ),
                  SizedBox(
                    width: 64,
                    child: Text('$percent%', textAlign: TextAlign.center, style: AppText.title(18)),
                  ),
                  _StepButton(
                    icon: Icons.add_rounded,
                    onTap: slot.scale < _maxScale ? () => _resize(_selected, slot.scale + 0.1) : null,
                  ),
                ],
              ),
              Slider(
                value: slot.scale.clamp(_minScale, _maxScale),
                min: _minScale,
                max: _maxScale,
                divisions: 8,
                activeColor: Palette.gold,
                label: '$percent%',
                onChanged: (v) => _resize(_selected, v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Text('See-through', style: AppText.strong(15)),
            Expanded(
              child: Slider(
                value: _layout.opacity,
                min: 0.3,
                max: 1,
                activeColor: Palette.gold,
                onChanged: (v) => setState(() => _layout = _layout.withOpacity(v)),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Palette.goldSoft,
                  side: const BorderSide(color: Palette.gold),
                  minimumSize: const Size.fromHeight(46),
                ),
                onPressed: () => setState(() => _layout = _layout.mirrored()),
                icon: const Icon(Icons.swap_horiz_rounded),
                label: const Text('Left-handed'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Palette.goldSoft,
                  side: const BorderSide(color: Palette.gold),
                  minimumSize: const Size.fromHeight(46),
                ),
                onPressed: () => setState(() => _layout = ControlLayout.standard),
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Reset'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: onTap == null ? Palette.maroon : Palette.maroonLight,
      shape: const CircleBorder(side: BorderSide(color: Palette.gold)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: onTap == null ? Palette.maroonLine : Palette.ivory),
        ),
      ),
    );
  }
}

class _RoadPreview extends CustomPainter {
  const _RoadPreview();

  @override
  void paint(Canvas canvas, Size size) {
    final road = Rect.fromLTWH(size.width * 0.12, 0, size.width * 0.76, size.height);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFB9A58C));
    canvas.drawRect(road, Paint()..color = const Color(0xFF4A4550));
    final line = Paint()..color = const Color(0xCCF2E9D8);
    final lane = road.width / 3;
    for (var y = 0.0; y < size.height; y += 60) {
      canvas.drawRect(Rect.fromLTWH(road.left + lane - 2, y, 4, 30), line);
    }
    final yellow = Paint()..color = const Color(0xFFE9C23B);
    canvas.drawRect(Rect.fromLTWH(road.left + lane * 2 - 6, 0, 3, size.height), yellow);
    canvas.drawRect(Rect.fromLTWH(road.left + lane * 2 + 3, 0, 3, size.height), yellow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

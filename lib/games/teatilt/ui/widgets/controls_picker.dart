import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_text.dart';
import '../../core/theme/palette.dart';
import '../../game/controls.dart';
import '../../state/profile.dart';
import '../screens/control_editor_screen.dart';

/// Choose Buttons or Tilt, tune tilt and open the layout editor.
/// Used in Settings, the pause menu and the order sheet.
class ControlsPicker extends StatelessWidget {
  const ControlsPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();
    final scheme = profile.controls;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in ControlScheme.values)
          _SchemeTile(
            scheme: s,
            selected: scheme == s,
            onTap: () => profile.updateSettings(controls: s),
          ),
        if (scheme == ControlScheme.tilt) ...[
          const SizedBox(height: 4),
          Text('Tilt sensitivity', style: AppText.strong(15)),
          Slider(
            value: profile.tiltSensitivity,
            min: 0.5,
            max: 2,
            divisions: 6,
            label: '${profile.tiltSensitivity.toStringAsFixed(2)}×',
            activeColor: Palette.gold,
            onChanged: (v) => profile.updateSettings(tiltSensitivity: v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Invert tilt', style: AppText.strong(15)),
            subtitle:
                Text('Turn on if the bike steers the wrong way', style: AppText.body(13, color: Palette.ivoryDim)),
            value: profile.invertTilt,
            onChanged: (v) => profile.updateSettings(invertTilt: v),
          ),
        ],
        ...[
          const SizedBox(height: 4),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Palette.goldSoft,
              side: const BorderSide(color: Palette.gold),
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ControlEditorScreen()),
            ),
            icon: const Icon(Icons.open_with_rounded),
            label: Text('Customise button layout', style: AppText.strong(15, color: Palette.goldSoft)),
          ),
        ],
      ],
    );
  }
}

Future<void> showControlsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Palette.maroon,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Controls', style: AppText.display(26)),
            const SizedBox(height: 4),
            Text('Pick how you ride. You can change it any time.', style: AppText.body(14, color: Palette.ivoryDim)),
            const SizedBox(height: 16),
            const ControlsPicker(),
          ],
        ),
      ),
    ),
  );
}

class _SchemeTile extends StatelessWidget {
  const _SchemeTile({required this.scheme, required this.selected, required this.onTap});

  final ControlScheme scheme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (scheme) {
      ControlScheme.buttons => Icons.gamepad_outlined,
      ControlScheme.tilt => Icons.screen_rotation_alt_outlined,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? Palette.surfaceHigh : Palette.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: selected ? Palette.gold : Palette.maroonLine, width: selected ? 2 : 1),
            ),
            child: Row(
              children: [
                Icon(icon, color: Palette.goldSoft, size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(scheme.label, style: AppText.strong(16)),
                      Text(scheme.description, style: AppText.body(13, color: Palette.ivoryDim)),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  color: selected ? Palette.gold : Palette.maroonLine,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

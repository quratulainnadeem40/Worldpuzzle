import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/app_text.dart';
import '../../data/cities.dart';
import '../../state/profile.dart';
import 'ride_screen.dart';
import '../widgets/controls_picker.dart';
import '../widgets/ornaments.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<Profile>();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.maroonDeep,
        foregroundColor: Palette.ivory,
        title: Text('Settings', style: AppText.title(20)),
      ),
      body: JaaliBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            _Section(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Rider name', style: AppText.strong(16)),
                  subtitle: Text(profile.playerName, style: AppText.body(14, color: Palette.goldSoft)),
                  trailing: const Icon(Icons.edit_outlined, color: Palette.goldSoft),
                  onTap: () => _rename(context, profile),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const OrnamentTitle('Controls'),
            const SizedBox(height: 12),
            const ControlsPicker(),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Palette.goldSoft,
                side: const BorderSide(color: Palette.gold),
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RideScreen(level: Cities.tutorial)),
              ),
              icon: const Icon(Icons.school_outlined),
              label: Text('Riding School', style: AppText.strong(15, color: Palette.goldSoft)),
            ),
            const SizedBox(height: 16),
            _Section(
              children: [
                _Toggle(
                  title: 'Vibration',
                  subtitle: 'Feel bumps, crashes and fines',
                  value: profile.haptics,
                  onChanged: (v) => profile.updateSettings(haptics: v),
                ),
                _Toggle(
                  title: 'Sound',
                  subtitle: 'Engine, horns and street noise',
                  value: profile.sound,
                  onChanged: (v) => profile.updateSettings(sound: v),
                ),
                _Toggle(
                  title: 'Riding tips',
                  subtitle: 'Hints on the balance bar during a ride',
                  value: profile.tips,
                  onChanged: (v) => profile.updateSettings(tips: v),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const OrnamentTitle('How to ride'),
            const SizedBox(height: 12),
            ..._howTo.map((line) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Icon(Icons.circle, size: 6, color: Palette.gold),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(line, style: AppText.body(15))),
                    ],
                  ),
                )),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Palette.goldSoft,
                side: const BorderSide(color: Palette.gold),
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
              ),
              onPressed: () async {
                await profile.resetHints();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('The coach will explain everything again')),
                  );
                }
              },
              icon: const Icon(Icons.record_voice_over_outlined),
              label: Text("Show the coach's tips again", style: AppText.strong(15, color: Palette.goldSoft)),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Palette.danger,
                side: const BorderSide(color: Palette.danger),
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
              ),
              onPressed: () => _confirmReset(context, profile),
              child: Text('Reset all progress', style: AppText.strong(15, color: Palette.danger)),
            ),
            const SizedBox(height: 20),
            Center(child: Text('TeaTilt 1.0.0', style: AppText.body(13, color: Palette.ivoryDim))),
          ],
        ),
      ),
    );
  }

  static const _howTo = [
    'Race to speed up, Brake to slow down. Let go of both and the bike coasts.',
    'Change lanes to overtake. Stay off the walls on both sides.',
    'Throttle, brakes and steering all slosh the tea. Smooth inputs keep it in.',
    'Watch the tea level. If the dot reaches the rim, chai goes over the side.',
    'The turbo button fills up as you ride. When it glows, tap it for a burst of speed.',
    'Pass close to a vehicle for a near miss: bonus coins and a quicker turbo.',
    'Cross speed breakers and potholes slowly. Speed turns a bump into a splash.',
    'Stop for red signals. Every fine costs ₨30.',
    'The ride ends only if every cup spills. More chai, more stars: ★★★ at 85% (95% on Royal orders).',
  ];

  Future<void> _rename(BuildContext context, Profile profile) async {
    final controller = TextEditingController(text: profile.playerName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.maroon,
        title: Text('Rider name', style: AppText.title(20)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 16,
          style: AppText.body(16),
          decoration: const InputDecoration(labelText: 'Name'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (name != null) await profile.rename(name);
  }

  Future<void> _confirmReset(BuildContext context, Profile profile) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.maroon,
        title: Text('Reset progress?', style: AppText.title(20)),
        content: Text('Coins, bikes, stars and achievements will be deleted. This cannot be undone.',
            style: AppText.body(15)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep progress')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset', style: TextStyle(color: Palette.danger)),
          ),
        ],
      ),
    );
    if (sure == true) await profile.resetProgress();
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.maroonLine),
      ),
      child: Column(children: children),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.title, required this.subtitle, required this.value, required this.onChanged});

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: AppText.strong(16)),
      subtitle: Text(subtitle, style: AppText.body(13, color: Palette.ivoryDim)),
      value: value,
      onChanged: onChanged,
    );
  }
}

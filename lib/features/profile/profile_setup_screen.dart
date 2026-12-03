import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:world_puzzle/features/profile/profile_controller.dart';
import '../../app/router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final TextEditingController _nameController =
      TextEditingController(text: 'CrystalSeeker');
  String _selectedAvatar = 'avatar_crystal_01';
  bool _reduceMotion = false;
  bool _saving = false;
  String? _errorText;

  static const List<String> _avatars = [
    'avatar_crystal_01',
    'avatar_sky_02',
    'avatar_frost_03',
    'avatar_forest_04',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    setState(() {
      _saving = true;
      _errorText = null;
    });

    final error = await ref.read(playerProfileProvider.notifier).saveGuestProfile(
          nickname: _nameController.text,
          avatarId: _selectedAvatar,
          reduceMotion: _reduceMotion,
        );

    if (!mounted) return;
    setState(() {
      _saving = false;
      _errorText = error;
    });

    if (error == null) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: () => context.go(AppRoutes.welcome),
        ),
        title: const Text('Create Local Profile'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Choose Avatar',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: _avatars.map((avatar) {
                  final selected = avatar == _selectedAvatar;
                  return ChoiceChip(
                    label: Text(avatar.replaceAll('_', ' ')),
                    selected: selected,
                    selectedColor: AppColors.mysticPurple,
                    backgroundColor: AppColors.deepSlate,
                    onSelected: (_) => setState(() => _selectedAvatar = avatar),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _nameController,
                maxLength: 18,
                decoration: InputDecoration(
                  labelText: 'Explorer Nickname',
                  errorText: _errorText,
                  filled: true,
                  fillColor: AppColors.deepSlate,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile(
                value: _reduceMotion,
                onChanged: (value) => setState(() => _reduceMotion = value),
                title: const Text('Reduce Motion'),
                subtitle: const Text(
                  'Minimize camera & transition movement',
                  style: TextStyle(color: AppColors.mutedBlue),
                ),
                activeThumbColor: AppColors.crystalCyan,
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: _saving ? null : _onSave,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Start Exploring'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
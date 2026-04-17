import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../data/legal_content.dart';
import '../models/legal_section.dart';
import 'package:image_picker/image_picker.dart';
import '../models/nutrition_plan.dart';
import '../theme/app_theme.dart';
import '../widgets/mono_card.dart';
import '../widgets/page_fade.dart';
import 'account_screen.dart';
import 'goal_settings_screen.dart';
import 'legal_detail_screen.dart';
import 'profile_details_screen.dart';

class ProfileScreen extends StatefulWidget {
  final NutritionPlan plan;
  final double currentWeight;
  final Uint8List? profileImageBytes;
  final ValueChanged<NutritionPlan> onUpdatePlan;
  final ValueChanged<Uint8List> onUpdateProfileImage;

  const ProfileScreen({
    super.key,
    required this.plan,
    required this.currentWeight,
    required this.profileImageBytes,
    required this.onUpdatePlan,
    required this.onUpdateProfileImage,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _picker = ImagePicker();

  void _openDetails() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileDetailsScreen(
          plan: widget.plan,
          onSave: widget.onUpdatePlan,
        ),
      ),
    );
  }

  void _openGoalSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GoalSettingsScreen(
          plan: widget.plan,
          onSave: widget.onUpdatePlan,
        ),
      ),
    );
  }

  void _openAccount() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AccountScreen()),
    );
  }

  Future<void> _pickProfileImage() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 720,
      imageQuality: 85,
    );
    if (image == null) {
      return;
    }
    final bytes = await image.readAsBytes();
    widget.onUpdateProfileImage(bytes);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile photo updated.')),
    );
  }

  void _openLegalDetails(String title, List<LegalSection> sections) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LegalDetailScreen(
          title: title,
          sections: sections,
        ),
      ),
    );
  }

  void _openSupport() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SupportEmailScreen(),
      ),
    );
  }

  void _openDeleteAccount() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const DeleteAccountScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goalLabel = _goalLabel(widget.plan.goal);

    return SafeArea(
      child: PageFade(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Profile',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_rounded),
                    color: AppColors.primary,
                    onPressed: _openAccount,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              MonoCard(
                child: Row(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            gradient: widget.profileImageBytes == null
                                ? const LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.secondary,
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: widget.profileImageBytes == null
                              ? const Icon(Icons.person_rounded,
                                  color: Colors.white, size: 34)
                              : ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Image.memory(
                                    widget.profileImageBytes!,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                        ),
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: _pickProfileImage,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.divider),
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                size: 14,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.plan.displayName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Goal: $goalLabel',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _Tag(label: _sexLabel(widget.plan.sex)),
                              const SizedBox(width: 6),
                              _Tag(label: '${widget.plan.age} years'),
                            ],
                          )
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Personal details',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _InfoTile(
                      label: 'Height',
                      value: '${widget.plan.heightCm} cm',
                      color: AppColors.accentLavender,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InfoTile(
                      label: 'Weight',
                      value: '${widget.currentWeight.toStringAsFixed(1)} kg',
                      color: AppColors.accentMint,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _InfoTile(
                      label: 'Target',
                      value: '${widget.plan.targetWeightKg} kg',
                      color: AppColors.accentRose,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InfoTile(
                      label: 'Activity',
                      value: '${widget.plan.activityLevel.toStringAsFixed(2)}x',
                      color: AppColors.accentAmber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Profile settings',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              MonoCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    _SettingsRow(
                      icon: Icons.person_outline,
                      title: 'Edit personal details',
                      subtitle: 'Name, sex, age, height',
                      color: AppColors.accentBlue,
                      onTap: _openDetails,
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    _SettingsRow(
                      icon: Icons.flag_outlined,
                      title: 'Change goal',
                      subtitle: 'Target and pace',
                      color: AppColors.accentRose,
                      onTap: _openGoalSettings,
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    _SettingsRow(
                      icon: Icons.account_circle_outlined,
                      title: 'Account & security',
                      subtitle: 'Plan, log out, password',
                      color: AppColors.accentLavender,
                      onTap: _openAccount,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Legal',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              MonoCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    _LegalRow(
                      title: 'Terms and Conditions',
                      icon: Icons.gavel_rounded,
                      onTap: () => _openLegalDetails(
                        'Terms and Conditions',
                        termsSections,
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    _LegalRow(
                      title: 'Privacy Policy',
                      icon: Icons.privacy_tip_rounded,
                      onTap: () => _openLegalDetails(
                        'Privacy Policy',
                        privacySections,
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    _LegalRow(
                      title: 'Support Email',
                      icon: Icons.mail_outline_rounded,
                      onTap: _openSupport,
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    _LegalRow(
                      title: 'Delete Account',
                      icon: Icons.delete_outline_rounded,
                      onTap: _openDeleteAccount,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _goalLabel(String goal) {
    switch (goal) {
      case 'lose':
        return 'Weight loss';
      case 'gain':
        return 'Muscle gain';
      default:
        return 'Maintain';
    }
  }

  String _sexLabel(String sex) {
    switch (sex) {
      case 'male':
        return 'Male';
      case 'female':
        return 'Female';
      default:
        return 'Other';
    }
  }
}

class _Tag extends StatelessWidget {
  final String label;

  const _Tag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.divider.withOpacity(0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _InfoTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return MonoCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: color.withOpacity(0.3),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;

  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: AppColors.muted),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
      onTap: onTap,
    );
  }
}

class _LegalRow extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _LegalRow({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surfaceSecondary,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: AppColors.secondary, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
      onTap: onTap,
    );
  }
}


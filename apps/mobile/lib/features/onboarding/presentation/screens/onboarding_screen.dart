import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/features/story_guide/raju_lakshmi_widgets.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/providers/onboarding_provider.dart';
import 'package:villagenova/widgets/depth_3d_widgets.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/stitch_card.dart';
import 'package:villagenova/widgets/stitch_chip.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final VoidCallback onOnboardingComplete;

  const OnboardingScreen({
    super.key,
    required this.onOnboardingComplete,
  });

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int currentStep = 1;

  // Step 1: Resident Info, Location & Language
  final TextEditingController nameController =
      TextEditingController(text: 'Ravi Kumar');
  String selectedVillage = 'Ananthagiri (Vikarabad)';
  String selectedLanguage = 'te';

  // Step 2: Roles (Multi-select)
  final Set<String> selectedRoles = {'farmer'};

  // Step 3: Farmer Profile (if farmer selected)
  final TextEditingController landController =
      TextEditingController(text: '2.5');
  String selectedSoil = 'black';
  String selectedWater = 'borewell';
  String selectedCrop = 'Soybean';

  @override
  void dispose() {
    nameController.dispose();
    landController.dispose();
    super.dispose();
  }

  final List<Map<String, String>> availableRoles = const [
    {'id': 'farmer', 'label': 'Farmer', 'emoji': '🌾'},
    {'id': 'cattle_owner', 'label': 'Cattle Owner', 'emoji': '🐄'},
    {'id': 'student', 'label': 'Student', 'emoji': '🎓'},
    {'id': 'job_seeker', 'label': 'Job Seeker', 'emoji': '💼'},
    {'id': 'business_owner', 'label': 'Small Business', 'emoji': '🏪'},
    {'id': 'shg_livelihood', 'label': 'SHG / Livelihood', 'emoji': '👩'},
    {'id': 'resident_family', 'label': 'Resident', 'emoji': '👨‍👩‍👧'},
  ];

  final List<Map<String, String>> soilTypes = const [
    {'id': 'black', 'label': 'Black Soil'},
    {'id': 'red', 'label': 'Red Soil'},
    {'id': 'loamy', 'label': 'Loamy Soil'},
    {'id': 'clay', 'label': 'Clay Soil'},
    {'id': 'sandy', 'label': 'Sandy Soil'},
    {'id': 'unknown', 'label': "I don't know"},
  ];

  final List<String> waterSources = const [
    'Borewell',
    'Canal',
    'Rainfed',
    'Tank',
    'Other',
  ];
  final List<String> commonCrops = const [
    'Soybean',
    'Cotton',
    'Paddy / Rice',
    'Wheat',
    'Maize',
    'Chili',
    'Gram',
  ];

  void nextStep() async {
    if (currentStep == 1) {
      if (nameController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter your full name')),
        );
        return;
      }
      setState(() => currentStep = 2);
    } else if (currentStep == 2) {
      if (selectedRoles.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select at least one role that describes you'),
          ),
        );
        return;
      }
      if (selectedRoles.contains('farmer')) {
        setState(() => currentStep = 3);
      } else {
        await _submit();
      }
    } else if (currentStep == 3) {
      await _submit();
    }
  }

  Future<void> _submit() async {
    final success =
        await ref.read(onboardingProvider.notifier).submitOnboarding(
              fullName: nameController.text.trim(),
              villageName: selectedVillage,
              preferredLanguage: selectedLanguage,
              roles: selectedRoles.toList(),
              farmLandAcres: double.tryParse(landController.text) ?? 2.5,
              soilType: selectedSoil,
              waterSource: selectedWater,
              mainCrop: selectedCrop,
            );
    if (success && mounted) {
      widget.onOnboardingComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final onboardingState = ref.watch(onboardingProvider);
    final totalSteps = selectedRoles.contains('farmer') ? 3 : 2;
    final progress = (currentStep / totalSteps).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Setup • Step $currentStep of $totalSteps',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        leading: currentStep > 1
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => setState(() => currentStep--),
              )
            : null,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: StoryGuideAppBarButton(
                screenId: StoryGuideScreenId.onboarding,
                lang: selectedLanguage,
              ),
            ),
          ),
        ],
      ),
      body: SunlitPaperBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 3D Sculpted Harvest Progress Rail
                Container(
                  height: 10,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.warmBorder),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.transparent,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primaryGreen,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Contextual Animated Raju & Lakshmi Step Companion!
                        StoryCompanionBanner(
                          screenId: StoryGuideScreenId.onboarding,
                          initialLang: selectedLanguage,
                          initialStepIndex: currentStep - 1,
                        ),
                        const SizedBox(height: 16),
                        _buildCurrentStepView(onboardingState),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),
                StitchButton(
                  text: currentStep == 3 ||
                          (!selectedRoles.contains('farmer') &&
                              currentStep == 2)
                      ? 'Complete & Open VillageNova →'
                      : 'Next Step →',
                  icon: currentStep == 3
                      ? Icons.check_circle_rounded
                      : Icons.arrow_forward_rounded,
                  isLoading: onboardingState.isSubmitting,
                  onPressed: onboardingState.isSubmitting ? null : nextStep,
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStepView(OnboardingState onboardingState) {
    if (currentStep == 1) {
      final villageOptions =
          onboardingState.availableVillages.contains(selectedVillage)
              ? onboardingState.availableVillages
              : [selectedVillage, ...onboardingState.availableVillages];

      return Depth3DCard(
        padding: const EdgeInsets.all(18),
        borderRadius: 22,
        lipDepth: 4.5,
        enableHoverTilt: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Where do you live?',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'We personalize weather, mandi rates & panchayat updates for your village.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Your Full Name'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: selectedVillage,
              decoration: const InputDecoration(labelText: 'Select Village'),
              items: villageOptions
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => selectedVillage = val);
              },
            ),
            const SizedBox(height: 18),
            const Text(
              'Preferred Language',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildLanguageOption('te', 'తెలుగు (Telugu)'),
                _buildLanguageOption('hi', 'हिन्दी (Hindi)'),
                _buildLanguageOption('en', 'English'),
              ],
            ),
          ],
        ),
      );
    } else if (currentStep == 2) {
      return Depth3DCard(
        padding: const EdgeInsets.all(18),
        borderRadius: 22,
        lipDepth: 4.5,
        enableHoverTilt: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'What describes you?',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Select all that apply. Your dashboard adapts around your family\'s needs.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: availableRoles.map((role) {
                final isSelected = selectedRoles.contains(role['id']);
                return StitchSelectableChip(
                  label: role['label']!,
                  emoji: role['emoji'],
                  isSelected: isSelected,
                  onSelected: () {
                    setState(() {
                      if (isSelected) {
                        selectedRoles.remove(role['id']);
                      } else {
                        selectedRoles.add(role['id']!);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      );
    } else {
      return Depth3DCard(
        padding: const EdgeInsets.all(18),
        borderRadius: 22,
        lipDepth: 4.5,
        enableHoverTilt: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tell us about your farm',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Raju uses this to tailor crop stages, irrigation & fertilizer advice.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: landController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Total Farm Land (Acres)',
                suffixText: 'Acres',
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'What soil do you have?',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: soilTypes.map((soil) {
                final isSelected = selectedSoil == soil['id'];
                return StitchSelectableChip(
                  label: soil['label']!,
                  isSelected: isSelected,
                  onSelected: () => setState(() => selectedSoil = soil['id']!),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedWater,
              decoration:
                  const InputDecoration(labelText: 'Primary Water Source'),
              items: waterSources
                  .map(
                    (w) => DropdownMenuItem(
                      value: w.toLowerCase(),
                      child: Text(w),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => selectedWater = val);
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: selectedCrop,
              decoration: const InputDecoration(labelText: 'Current Main Crop'),
              items: commonCrops
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => selectedCrop = val);
              },
            ),
            const SizedBox(height: 16),
            StitchCard(
              variant: StitchCardVariant.green,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Tactile3DIconTile(
                    icon: Icons.eco_rounded,
                    size: 36,
                    iconSize: 19,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Ready! Sowing schedule will start for the active $selectedCrop season.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryGreenDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildLanguageOption(String code, String label) {
    final isSelected = selectedLanguage == code;
    return StitchSelectableChip(
      label: label,
      isSelected: isSelected,
      onSelected: () => setState(() => selectedLanguage = code),
    );
  }
}

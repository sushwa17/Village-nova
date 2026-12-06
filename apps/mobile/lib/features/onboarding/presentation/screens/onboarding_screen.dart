import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/providers/auth_provider.dart';
import 'package:villagenova/providers/farm_provider.dart';
import 'package:villagenova/providers/home_provider.dart';
import 'package:villagenova/providers/village_provider.dart';
import 'package:villagenova/providers/voice_provider.dart';
import 'package:villagenova/widgets/ap_village_picker_sheet.dart';
import 'package:villagenova/widgets/stitch_button.dart';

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
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _landController = TextEditingController(text: '2.5');

  String _district = 'Guntur';
  String _villageName = 'Guntur';
  String? _mandal;
  double? _lat = 16.3067;
  double? _lon = 80.4365;
  String _selectedLanguage = 'en';
  final Set<String> _selectedRoles = {'farmer'};
  String _selectedCrop = 'Paddy';
  String _selectedWater = 'borewell';
  bool _isSaving = false;

  static const List<String> _apCrops = [
    'Paddy',
    'Chilli',
    'Cotton',
    'Groundnut',
    'Tomato',
    'Banana',
    'Mango',
    'Maize',
    'Sugarcane',
    'Black Gram',
    'Red Gram',
    'Turmeric',
    'Coconut',
    'Soybean',
    'Aquaculture',
  ];

  static const List<Map<String, String>> _roles = [
    {'id': 'farmer', 'label': 'Farmer'},
    {'id': 'cattle_owner', 'label': 'Dairy / Livestock'},
    {'id': 'student', 'label': 'Student'},
    {'id': 'shg_livelihood', 'label': 'SHG / Livelihood'},
    {'id': 'resident_family', 'label': 'Village Resident'},
  ];

  @override
  void initState() {
    super.initState();
    final resident = ref.read(authProvider).resident;
    if (resident != null) {
      if (!resident.fullName.startsWith('Member ')) {
        _nameController.text = resident.fullName;
      }
      _district = resident.district ?? 'Guntur';
      _villageName = resident.villageName ?? 'Guntur';
      _selectedLanguage = resident.preferredLanguage;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _landController.dispose();
    super.dispose();
  }

  Future<void> _pickVillage() async {
    final chosen = await showApVillagePicker(context, initialDistrict: _district);
    if (chosen != null && mounted) {
      setState(() {
        _district = chosen.district;
        _villageName = chosen.name;
        _mandal = chosen.mandal;
        _lat = chosen.latitude;
        _lon = chosen.longitude;
        if (chosen.majorCrops.isNotEmpty && _apCrops.contains(chosen.majorCrops.first)) {
          _selectedCrop = chosen.majorCrops.first;
        }
      });
    }
  }

  Future<void> _completeSetup() async {
    if (_nameController.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your full name.')),
      );
      return;
    }
    setState(() => _isSaving = true);
    await ref.read(authProvider.notifier).updatePersonalInfo(
          fullName: _nameController.text.trim(),
          district: _district,
          villageName: _villageName,
          mandal: _mandal,
          latitude: _lat,
          longitude: _lon,
          preferredLanguage: _selectedLanguage,
          roles: _selectedRoles.isEmpty ? ['farmer'] : _selectedRoles.toList(),
          primaryCrop: _selectedCrop,
          landAcres: double.tryParse(_landController.text.trim()) ?? 2.5,
          waterSource: _selectedWater,
        );
    ref.read(voiceProvider.notifier).setLanguage(_selectedLanguage);
    await Future.wait([
      ref.read(homeProvider.notifier).fetchHomeDashboard(),
      ref.read(farmProvider.notifier).fetchMyFarm(),
      ref.read(villageProvider.notifier).fetchVillageFeed(),
    ]);
    if (!mounted) return;
    setState(() => _isSaving = false);
    widget.onOnboardingComplete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'Personalize Your Profile',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0.5,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Set Your Andhra Pradesh Village & Farm',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'This ensures accurate live weather, local AP schemes, and crop advice.',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Your Full Name *',
                        hintText: 'Enter your name',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: _pickVillage,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F8F5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.primaryGreen.withOpacity(0.4)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on_rounded, color: AppColors.primaryGreen),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Andhra Pradesh Village (26 Districts)',
                                    style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                  ),
                                  Text(
                                    '$_villageName, $_district',
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                            const Text('Change', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryGreen)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Preferred Language', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('English (Default)'),
                          selected: _selectedLanguage == 'en',
                          selectedColor: const Color(0xFFE9F6EE),
                          onSelected: (_) => setState(() => _selectedLanguage = 'en'),
                        ),
                        ChoiceChip(
                          label: const Text('Telugu (తెలుగు)'),
                          selected: _selectedLanguage == 'te',
                          selectedColor: const Color(0xFFE9F6EE),
                          onSelected: (_) => setState(() => _selectedLanguage = 'te'),
                        ),
                        ChoiceChip(
                          label: const Text('Hindi (हिन्दी)'),
                          selected: _selectedLanguage == 'hi',
                          selectedColor: const Color(0xFFE9F6EE),
                          onSelected: (_) => setState(() => _selectedLanguage = 'hi'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('Your Roles', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _roles.map((r) {
                        final active = _selectedRoles.contains(r['id']);
                        return FilterChip(
                          label: Text(r['label']!),
                          selected: active,
                          selectedColor: const Color(0xFFE9F6EE),
                          onSelected: (v) {
                            setState(() {
                              if (v) {
                                _selectedRoles.add(r['id']!);
                              } else {
                                _selectedRoles.remove(r['id']!);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedCrop,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Primary Crop',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            items: _apCrops.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _selectedCrop = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _landController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Acres',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _selectedWater,
                      decoration: InputDecoration(
                        labelText: 'Water Source',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: const ['borewell', 'canal', 'drip', 'rainfed', 'tank']
                          .map((w) => DropdownMenuItem(
                                value: w,
                                child: Text('${w[0].toUpperCase()}${w.substring(1)}'),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedWater = v);
                      },
                    ),
                    const SizedBox(height: 20),
                    StitchButton(
                      text: 'Save & Open Dashboard',
                      icon: Icons.check_circle_outline_rounded,
                      isLoading: _isSaving,
                      onPressed: _isSaving ? null : _completeSetup,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

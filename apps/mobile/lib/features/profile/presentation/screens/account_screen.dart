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

class AccountScreen extends ConsumerStatefulWidget {
  final VoidCallback onSignedOut;

  const AccountScreen({
    super.key,
    required this.onSignedOut,
  });

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _acresController;

  late String _district;
  late String _villageName;
  String? _mandal;
  double? _lat;
  double? _lon;
  late String _primaryCrop;
  late String _soilType;
  late String _waterSource;
  late String _language;
  bool _isSaving = false;

  static const List<String> _crops = [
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

  static const List<Map<String, String>> _languages = [
    {'code': 'en', 'label': 'English (Primary)'},
    {'code': 'te', 'label': 'Telugu (తెలుగు)'},
    {'code': 'hi', 'label': 'Hindi (हिन्दी)'},
    {'code': 'ta', 'label': 'Tamil (தமிழ்)'},
    {'code': 'kn', 'label': 'Kannada (ಕನ್ನಡ)'},
    {'code': 'mr', 'label': 'Marathi (मराठी)'},
  ];

  static const List<String> _waterSources = [
    'borewell',
    'canal',
    'rainfed',
    'drip',
    'tank',
  ];

  @override
  void initState() {
    super.initState();
    final resident = ref.read(authProvider).resident;
    _nameController = TextEditingController(text: resident?.fullName ?? '');
    _phoneController = TextEditingController(text: resident?.phoneNumber ?? '');
    _emailController = TextEditingController(text: resident?.email ?? '');
    _acresController = TextEditingController(
      text: (resident?.landAcres ?? 2.5).toStringAsFixed(1),
    );
    _district = resident?.district ?? 'Guntur';
    _villageName = resident?.villageName ?? 'Guntur';
    _mandal = resident?.mandal;
    _lat = resident?.latitude;
    _lon = resident?.longitude;
    _primaryCrop = _crops.contains(resident?.primaryCrop) ? resident!.primaryCrop : 'Paddy';
    _soilType = resident?.soilType ?? 'Black Cotton';
    _waterSource = _waterSources.contains(resident?.waterSource.toLowerCase())
        ? resident!.waterSource.toLowerCase()
        : 'borewell';
    _language = resident?.preferredLanguage ?? 'en';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _acresController.dispose();
    super.dispose();
  }

  Future<void> _pickApVillage() async {
    final chosen = await showApVillagePicker(context, initialDistrict: _district);
    if (chosen != null && mounted) {
      setState(() {
        _district = chosen.district;
        _villageName = chosen.name;
        _mandal = chosen.mandal;
        _lat = chosen.latitude;
        _lon = chosen.longitude;
        if (chosen.soilType != null && chosen.soilType!.isNotEmpty) {
          _soilType = chosen.soilType!;
        }
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your full name (at least 2 characters).')),
      );
      return;
    }
    setState(() => _isSaving = true);
    final ok = await ref.read(authProvider.notifier).updatePersonalInfo(
          fullName: _nameController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          district: _district,
          villageName: _villageName,
          mandal: _mandal,
          latitude: _lat,
          longitude: _lon,
          preferredLanguage: _language,
          primaryCrop: _primaryCrop,
          landAcres: double.tryParse(_acresController.text.trim()) ?? 2.5,
          soilType: _soilType,
          waterSource: _waterSource,
        );
    if (ok) {
      ref.read(voiceProvider.notifier).setLanguage(_language);
      await Future.wait([
        ref.read(homeProvider.notifier).fetchHomeDashboard(),
        ref.read(farmProvider.notifier).fetchMyFarm(),
        ref.read(villageProvider.notifier).fetchVillageFeed(),
      ]);
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Personal information saved! Weather & dashboard updated for $_villageName, $_district.'
              : 'Could not save changes. Please check your connection.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final resident = authState.resident;
    final initials = resident?.initials ?? 'VN';
    final shortId = resident != null && resident.id.length > 8
        ? resident.id.substring(0, 8).toUpperCase()
        : (resident?.id ?? 'MEMBER');

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'Account & Personal Info',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0.5,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Member Header Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.primaryGreen,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          resident?.fullName ?? 'VillageNova Member',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$_villageName, $_district (Andhra Pradesh)',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryGreenDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Member ID: VN-$shortId',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Personal Details Form Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Personal Information',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Mobile Number',
                      prefixIcon: const Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email Address (Optional)',
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // AP District & Village Selector Tile
                  InkWell(
                    onTap: _pickApVillage,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
                                  'Andhra Pradesh Village & District',
                                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$_villageName, $_district',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Text(
                            'Change',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _primaryCrop,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Primary Crop',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          items: _crops
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _primaryCrop = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _acresController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Land (Acres)',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _waterSource,
                    decoration: InputDecoration(
                      labelText: 'Water Source',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: _waterSources
                        .map((w) => DropdownMenuItem(
                              value: w,
                              child: Text('${w[0].toUpperCase()}${w.substring(1)}'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _waterSource = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _language,
                    decoration: InputDecoration(
                      labelText: 'Preferred Language (English First)',
                      prefixIcon: const Icon(Icons.translate_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: _languages
                        .map((l) => DropdownMenuItem(
                              value: l['code'],
                              child: Text(l['label']!),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _language = v);
                    },
                  ),
                  const SizedBox(height: 18),
                  StitchButton(
                    text: _isSaving ? 'Saving...' : 'Save Personal Information',
                    icon: Icons.check_circle_outline_rounded,
                    isLoading: _isSaving,
                    onPressed: _isSaving ? null : _saveProfile,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Sign Out / Switch Account
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB91C1C),
                side: const BorderSide(color: Color(0xFFFCA5A5)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text(
                'Sign Out / Switch Account',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: () async {
                final navigator = Navigator.of(context);
                await ref.read(authProvider.notifier).signOut();
                if (mounted) {
                  navigator.pop();
                  widget.onSignedOut();
                }
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

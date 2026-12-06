import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/providers/auth_provider.dart';
import 'package:villagenova/providers/voice_provider.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/villagenova_logo.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  final VoidCallback onGetStarted;

  const WelcomeScreen({
    super.key,
    required this.onGetStarted,
  });

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  // English prioritized first as default
  String selectedLanguage = 'en';

  static const List<Map<String, String>> languages = [
    {'code': 'en', 'label': 'English', 'sub': 'Primary'},
    {'code': 'te', 'label': 'Telugu', 'sub': 'తెలుగు'},
    {'code': 'hi', 'label': 'Hindi', 'sub': 'हिन्दी'},
    {'code': 'ta', 'label': 'Tamil', 'sub': 'தமிழ்'},
    {'code': 'kn', 'label': 'Kannada', 'sub': 'ಕನ್ನಡ'},
    {'code': 'mr', 'label': 'Marathi', 'sub': 'मराठी'},
  ];

  void _selectLang(String code) {
    setState(() => selectedLanguage = code);
    ref.read(authProvider.notifier).setPreferredLanguage(code);
    ref.read(voiceProvider.notifier).setLanguage(code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: VillageNovaBrandLockup(
                      compact: false,
                      showTeluguSubtitle: false,
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Clean Hero Card
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE9F6EE),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Andhra Pradesh • All 26 Districts',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryGreenDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Smart Digital Companion for Every Andhra Pradesh Village',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Get live village weather, AI crop & leaf photo diagnosis, voice assistance, local mandi prices, and Andhra Pradesh government scheme eligibility in one clean app.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 18),
                        const _FeatureRow(
                          icon: Icons.wb_sunny_outlined,
                          text: 'Live Open-Meteo weather across all 26 AP districts & villages',
                        ),
                        const SizedBox(height: 10),
                        const _FeatureRow(
                          icon: Icons.biotech_outlined,
                          text: 'Leaf Doctor photo scan for Paddy, Chilli, Cotton, Groundnut & more',
                        ),
                        const SizedBox(height: 10),
                        const _FeatureRow(
                          icon: Icons.mic_none_rounded,
                          text: 'Live Voice AI & personal accounts tailored to your farm & family',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Clean Language Card (English First!)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Preferred Language',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'English is set as default. Switch to regional languages anytime.',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: languages.map((lang) {
                            final isSelected = selectedLanguage == lang['code'];
                            return ChoiceChip(
                              label: Text(
                                lang['code'] == 'en'
                                    ? 'English (Default)'
                                    : '${lang['label']} • ${lang['sub']}',
                              ),
                              selected: isSelected,
                              selectedColor: const Color(0xFFE9F6EE),
                              onSelected: (_) => _selectLang(lang['code']!),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  StitchButton(
                    text: 'Continue to Sign In / Create Account',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: widget.onGetStarted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _FeatureRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xFFE9F6EE),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: AppColors.primaryGreen),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

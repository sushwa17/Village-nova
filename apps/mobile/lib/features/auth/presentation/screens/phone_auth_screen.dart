import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/features/story_guide/raju_lakshmi_widgets.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/providers/auth_provider.dart';
import 'package:villagenova/widgets/depth_3d_widgets.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/villagenova_logo.dart';

class PhoneAuthScreen extends ConsumerStatefulWidget {
  final VoidCallback onAuthSuccess;

  const PhoneAuthScreen({
    super.key,
    required this.onAuthSuccess,
  });

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController otpController = TextEditingController();

  bool isOtpSent = false;

  @override
  void dispose() {
    phoneController.dispose();
    otpController.dispose();
    super.dispose();
  }

  void handleSendOtp() async {
    if (phoneController.text.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid 10-digit mobile number'),
        ),
      );
      return;
    }

    await ref.read(authProvider.notifier).sendOtp(phoneController.text);
    if (!mounted) return;
    setState(() {
      isOtpSent = true;
    });
  }

  void handleVerifyOtp() async {
    if (otpController.text.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the 6-digit OTP received via SMS'),
        ),
      );
      return;
    }

    await ref.read(authProvider.notifier).verifyOtp(otpController.text);
    if (!mounted) return;
    widget.onAuthSuccess();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.status == AuthStatus.loading;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const VillageNovaBrandLockup(
          compact: true,
          showTeluguSubtitle: false,
        ),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(
              child: StoryGuideAppBarButton(
                screenId: StoryGuideScreenId.auth,
              ),
            ),
          ),
        ],
      ),
      body: SunlitPaperBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Animated Lakshmi (Phone) -> Raju (OTP) Live Storytelling Guide!
                StoryCompanionBanner(
                  screenId: StoryGuideScreenId.auth,
                  initialStepIndex: isOtpSent ? 1 : 0,
                ),
                const SizedBox(height: 18),

                // 3D Tactile Authentication Card
                Depth3DCard(
                  padding: const EdgeInsets.all(20),
                  borderRadius: 24,
                  lipDepth: 5,
                  enableHoverTilt: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Tactile3DIconTile(
                            icon: isOtpSent
                                ? Icons.verified_user_rounded
                                : Icons.phone_android_rounded,
                            gradientColors: isOtpSent
                                ? const [Color(0xFF2D8A56), Color(0xFF195834)]
                                : const [Color(0xFFE06E3F), Color(0xFFB5441E)],
                            lipColor: isOtpSent
                                ? const Color(0xFF103A22)
                                : const Color(0xFF7D290D),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isOtpSent
                                      ? 'Enter OTP Code'
                                      : 'Resident Sign In',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isOtpSent
                                      ? 'Verification code sent to +91 ${phoneController.text}'
                                      : 'Quick one-time code — no password needed',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      if (!isOtpSent) ...[
                        TextField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          decoration: const InputDecoration(
                            prefixText: '+91  ',
                            prefixStyle: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryGreenDark,
                            ),
                            hintText: '9876543210',
                            counterText: '',
                            labelText: '10-Digit Mobile Number',
                          ),
                        ),
                        const SizedBox(height: 20),
                        StitchButton(
                          text: 'Send OTP SMS',
                          icon: Icons.sms_rounded,
                          isLoading: isLoading,
                          onPressed: handleSendOtp,
                        ),
                      ] else ...[
                        TextField(
                          controller: otpController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 8,
                            color: AppColors.primaryGreenDark,
                          ),
                          decoration: const InputDecoration(
                            hintText: '••••••',
                            counterText: '',
                            labelText: '6-digit OTP',
                          ),
                        ),
                        const SizedBox(height: 20),
                        StitchButton(
                          text: 'Verify & Continue',
                          icon: Icons.check_circle_rounded,
                          isLoading: isLoading,
                          onPressed: handleVerifyOtp,
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: TextButton.icon(
                            onPressed: () {
                              setState(() {
                                isOtpSent = false;
                                otpController.clear();
                              });
                            },
                            icon: const Icon(Icons.edit_rounded, size: 16),
                            label: const Text(
                              'Change Mobile Number',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

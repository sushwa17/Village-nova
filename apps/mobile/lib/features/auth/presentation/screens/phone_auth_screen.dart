import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/providers/auth_provider.dart';
import 'package:villagenova/providers/farm_provider.dart';
import 'package:villagenova/providers/home_provider.dart';
import 'package:villagenova/providers/village_provider.dart';
import 'package:villagenova/widgets/ap_village_picker_sheet.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/villagenova_logo.dart';

class PhoneAuthScreen extends ConsumerStatefulWidget {
  final VoidCallback onAuthSuccess;
  final VoidCallback? onDirectHome;

  const PhoneAuthScreen({
    super.key,
    required this.onAuthSuccess,
    this.onDirectHome,
  });

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  bool _isCreateAccountMode = true;
  bool _useOtpSignIn = false;
  bool _isOtpSent = false;

  // Create Account controllers
  final _fullNameController = TextEditingController();
  final _regPhoneController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();
  String _selectedDistrict = 'Guntur';
  String _selectedVillage = 'Guntur';
  String? _selectedMandal;
  double? _selectedLat = 16.3067;
  double? _selectedLon = 80.4365;
  String _selectedCrop = 'Paddy';

  // Sign In controllers
  final _loginIdentController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  final _otpPhoneController = TextEditingController();
  final _otpCodeController = TextEditingController();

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
    'Turmeric',
    'Coconut',
    'Soybean',
    'Aquaculture',
  ];

  @override
  void dispose() {
    _fullNameController.dispose();
    _regPhoneController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    _loginIdentController.dispose();
    _loginPasswordController.dispose();
    _otpPhoneController.dispose();
    _otpCodeController.dispose();
    super.dispose();
  }

  Future<void> _pickApVillage() async {
    final chosen = await showApVillagePicker(context, initialDistrict: _selectedDistrict);
    if (chosen != null && mounted) {
      setState(() {
        _selectedDistrict = chosen.district;
        _selectedVillage = chosen.name;
        _selectedMandal = chosen.mandal;
        _selectedLat = chosen.latitude;
        _selectedLon = chosen.longitude;
        if (chosen.majorCrops.isNotEmpty && _apCrops.contains(chosen.majorCrops.first)) {
          _selectedCrop = chosen.majorCrops.first;
        }
      });
    }
  }

  Future<void> _refreshAllData() async {
    await Future.wait([
      ref.read(homeProvider.notifier).fetchHomeDashboard(),
      ref.read(farmProvider.notifier).fetchMyFarm(),
      ref.read(villageProvider.notifier).fetchVillageFeed(),
    ]);
  }

  Future<void> _handleRegister() async {
    final name = _fullNameController.text.trim();
    final phone = _regPhoneController.text.trim();
    final password = _regPasswordController.text;
    if (name.length < 2) {
      _showMsg('Please enter your full name.');
      return;
    }
    if (phone.replaceAll(RegExp(r'\D'), '').length < 10) {
      _showMsg('Please enter a valid 10-digit mobile number.');
      return;
    }
    if (password.length < 4) {
      _showMsg('Please set a password of at least 4 characters.');
      return;
    }

    final prefLang = ref.read(authProvider).preferredLanguage;
    final ok = await ref.read(authProvider.notifier).registerAccount(
          fullName: name,
          phoneNumber: phone,
          email: _regEmailController.text.trim(),
          password: password,
          district: _selectedDistrict,
          villageName: _selectedVillage,
          mandal: _selectedMandal,
          latitude: _selectedLat,
          longitude: _selectedLon,
          preferredLanguage: prefLang,
          primaryCrop: _selectedCrop,
        );
    if (!mounted) return;
    if (ok) {
      await _refreshAllData();
      if (!mounted) return;
      (widget.onDirectHome ?? widget.onAuthSuccess)();
    } else {
      final err = ref.read(authProvider).errorMessage;
      _showMsg(err ?? 'Could not create account.');
    }
  }

  Future<void> _handlePasswordLogin() async {
    final ident = _loginIdentController.text.trim();
    final pw = _loginPasswordController.text;
    if (ident.isEmpty) {
      _showMsg('Please enter your registered mobile number or email.');
      return;
    }
    final ok = await ref.read(authProvider.notifier).loginWithPassword(
          identifier: ident,
          password: pw,
        );
    if (!mounted) return;
    if (ok) {
      await _refreshAllData();
      if (!mounted) return;
      (widget.onDirectHome ?? widget.onAuthSuccess)();
    } else {
      final err = ref.read(authProvider).errorMessage;
      _showMsg(err ?? 'Sign in failed.');
    }
  }

  Future<void> _handleSendOtp() async {
    if (_otpPhoneController.text.replaceAll(RegExp(r'\D'), '').length < 10) {
      _showMsg('Please enter a valid 10-digit mobile number.');
      return;
    }
    await ref.read(authProvider.notifier).sendOtp(_otpPhoneController.text.trim());
    if (!mounted) return;
    setState(() => _isOtpSent = true);
    _showMsg('Demo OTP sent — enter any 4 to 6 digit code (e.g. 123456) to verify.');
  }

  Future<void> _handleVerifyOtp() async {
    if (_otpCodeController.text.trim().length < 4) {
      _showMsg('Please enter the verification code (4–6 digits).');
      return;
    }
    final ok = await ref.read(authProvider.notifier).verifyOtp(_otpCodeController.text.trim());
    if (!mounted) return;
    if (ok) {
      final isNew = ref.read(authProvider).isNewAccount;
      if (isNew) {
        widget.onAuthSuccess(); // Go to AP Village & Profile onboarding
      } else {
        await _refreshAllData();
        if (!mounted) return;
        (widget.onDirectHome ?? widget.onAuthSuccess)();
      }
    } else {
      _showMsg(ref.read(authProvider).errorMessage ?? 'OTP verification failed.');
    }
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.status == AuthStatus.loading;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const VillageNovaBrandLockup(compact: true, showTeluguSubtitle: false),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Clean Mode Switcher: Create Account | Sign In
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ModeTab(
                            label: 'Create Account',
                            active: _isCreateAccountMode,
                            onTap: () => setState(() => _isCreateAccountMode = true),
                          ),
                        ),
                        Expanded(
                          child: _ModeTab(
                            label: 'Sign In',
                            active: !_isCreateAccountMode,
                            onTap: () => setState(() => _isCreateAccountMode = false),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Form Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: _isCreateAccountMode
                        ? _buildCreateAccountForm(isLoading)
                        : _buildSignInForm(isLoading),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCreateAccountForm(bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Create Member Account',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 4),
        const Text(
          'Personalize live weather, AP village bulletins, Leaf Doctor & schemes to your own account.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _fullNameController,
          decoration: InputDecoration(
            labelText: 'Full Name *',
            hintText: 'e.g. Srinivas Rao',
            prefixIcon: const Icon(Icons.person_outline_rounded),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regPhoneController,
          keyboardType: TextInputType.phone,
          maxLength: 10,
          decoration: InputDecoration(
            labelText: '10-Digit Mobile Number *',
            prefixText: '+91 ',
            counterText: '',
            prefixIcon: const Icon(Icons.phone_outlined),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regEmailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: 'Email Address (Optional)',
            prefixIcon: const Icon(Icons.email_outlined),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regPasswordController,
          obscureText: true,
          decoration: InputDecoration(
            labelText: 'Create Password *',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 14),
        InkWell(
          onTap: _pickApVillage,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F8F5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryGreen.withOpacity(0.45)),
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
                        'Your Andhra Pradesh Village (All 26 Districts)',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$_selectedVillage, $_selectedDistrict',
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
                  'Select',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryGreen),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _selectedCrop,
          decoration: InputDecoration(
            labelText: 'Primary Crop',
            prefixIcon: const Icon(Icons.grass_rounded),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          items: _apCrops.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) {
            if (v != null) setState(() => _selectedCrop = v);
          },
        ),
        const SizedBox(height: 18),
        StitchButton(
          text: 'Create Account & Open Dashboard',
          icon: Icons.person_add_alt_1_rounded,
          isLoading: isLoading,
          onPressed: isLoading ? null : _handleRegister,
        ),
      ],
    );
  }

  Widget _buildSignInForm(bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Member Sign In',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 4),
        const Text(
          'Access your personalized Andhra Pradesh village dashboard & account.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),

        if (!_useOtpSignIn) ...[
          TextField(
            controller: _loginIdentController,
            decoration: InputDecoration(
              labelText: 'Mobile Number or Email',
              prefixIcon: const Icon(Icons.person_outline_rounded),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _loginPasswordController,
            obscureText: true,
            onSubmitted: (_) => _handlePasswordLogin(),
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 18),
          StitchButton(
            text: 'Sign In',
            icon: Icons.login_rounded,
            isLoading: isLoading,
            onPressed: isLoading ? null : _handlePasswordLogin,
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: () => setState(() => _useOtpSignIn = true),
              child: const Text('Or Sign In Quickly with Mobile OTP'),
            ),
          ),
        ] else ...[
          if (!_isOtpSent) ...[
            TextField(
              controller: _otpPhoneController,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: InputDecoration(
                labelText: '10-Digit Mobile Number',
                prefixText: '+91 ',
                counterText: '',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            StitchButton(
              text: 'Send OTP Code',
              icon: Icons.sms_outlined,
              isLoading: isLoading,
              onPressed: isLoading ? null : _handleSendOtp,
            ),
          ] else ...[
            TextField(
              controller: _otpCodeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                labelText: 'Enter 6-Digit OTP',
                hintText: '123456',
                counterText: '',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            StitchButton(
              text: 'Verify & Sign In',
              icon: Icons.verified_user_outlined,
              isLoading: isLoading,
              onPressed: isLoading ? null : _handleVerifyOtp,
            ),
          ],
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: () => setState(() {
                _useOtpSignIn = false;
                _isOtpSent = false;
              }),
              child: const Text('Back to Password Sign In'),
            ),
          ),
        ],
      ],
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ModeTab({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.primaryGreenDark : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

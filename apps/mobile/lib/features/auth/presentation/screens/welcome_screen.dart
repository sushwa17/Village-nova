import 'package:flutter/material.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/features/story_guide/raju_lakshmi_widgets.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/widgets/depth_3d_widgets.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/stitch_chip.dart';
import 'package:villagenova/widgets/villagenova_logo.dart';

class WelcomeScreen extends StatefulWidget {
  final VoidCallback onGetStarted;

  const WelcomeScreen({
    super.key,
    required this.onGetStarted,
  });

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  String selectedLanguage = 'te';
  StorySpeaker _activeSpeaker = StorySpeaker.both;

  final List<Map<String, String>> languages = const [
    {'code': 'en', 'label': 'English', 'native': 'English'},
    {'code': 'hi', 'label': 'Hindi', 'native': 'हिन्दी'},
    {'code': 'te', 'label': 'Telugu', 'native': 'తెలుగు'},
    {'code': 'kn', 'label': 'Kannada', 'native': 'ಕನ್ನಡ'},
    {'code': 'mr', 'label': 'Marathi', 'native': 'मराठी'},
    {'code': 'ta', 'label': 'Tamil', 'native': 'தமிழ்'},
  ];

  String get _storyLang => StoryGuideCatalog.normalizeLang(selectedLanguage);

  String _greetingLine() {
    if (_activeSpeaker == StorySpeaker.raju) {
      if (_storyLang == 'te') {
        return 'నమస్కారం! నేను రాజు — మీ పొలం, పంటలు, వాతావరణం మరియు పాడి పశువులకు ప్రతిరోజూ తోడుగా ఉంటాను!';
      }
      if (_storyLang == 'hi') {
        return 'नमस्कार! मैं राजू हूँ — खेती, मौसम, पत्ती जाँच और डेयरी के हर काम में आपके साथ रहूँगा!';
      }
      return 'Namaskaram! I\'m Raju — tap me anytime for crop care, weather alerts, Leaf Doctor, and dairy tracking!';
    }
    if (_activeSpeaker == StorySpeaker.lakshmi) {
      if (_storyLang == 'te') {
        return 'నమస్కారం! నేను లక్ష్మి — గ్రామ పంచాయతీ వార్తలు, మార్కెట్ ధరలు, 25 ప్రభుత్వ పథకాలలో సహాయం చేస్తాను!';
      }
      if (_storyLang == 'hi') {
        return 'नमस्कार! मैं लक्ष्मी हूँ — गाँव की सूचनाएँ, मंडी भाव और 25 सरकारी योजनाओं में आपकी मदद करूँगी!';
      }
      return 'Namaskaram! I\'m Lakshmi — I guide you through village notices, mandi rates, and 25 government schemes!';
    }
    if (_storyLang == 'te') {
      return 'గ్రామ నోవాకు స్వాగతం! రాజు & లక్ష్మి మీతో కలిసి ప్రతి ఫీచర్‌ను కథలాగా సులభంగా చూపిస్తారు. మమ్మల్ని నొక్కి పలకరించండి!';
    }
    if (_storyLang == 'hi') {
      return 'विलेज नोवा में स्वागत है! राजू और लक्ष्मी कहानी के ज़रिए ऐप का हर हिस्सा आसान बनाएँगे। हम पर टैप करके मिलें!';
    }
    return 'Welcome! Meet Raju & Lakshmi — your animated village guides who walk you through crops, dairy, notices & schemes. Tap either of us!';
  }

  @override
  Widget build(BuildContext context) {
    final ctaText = _storyLang == 'te'
        ? 'మీ గ్రామంలోకి అడుగుపెట్టండి →'
        : _storyLang == 'hi'
            ? 'अपने गाँव में प्रवेश करें →'
            : 'Step Into Your Village →';

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SunlitPaperBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Heritage Brand Lockup (Custom Sculpted Crest — zero generic AI icons)
                const Center(
                  child: VillageNovaBrandLockup(
                    compact: false,
                    showTeluguSubtitle: true,
                  ),
                ),
                const SizedBox(height: 16),

                // 3D Interactive Storybook Diorama featuring Animated Raju & Lakshmi!
                Depth3DCard(
                  padding: EdgeInsets.zero,
                  borderRadius: 24,
                  borderColor: const Color(0xFFDAB067),
                  lipColor: const Color(0xFFC09349),
                  lipDepth: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Sunlit Village Courtyard Stage
                      SizedBox(
                        height: 214,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/images/village_story_scene.png',
                              fit: BoxFit.cover,
                              alignment: Alignment.center,
                            ),
                            Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x20FFF6DA),
                                    Color(0x18FAF0D7),
                                    Color(0x98F6E8CB),
                                  ],
                                ),
                              ),
                            ),
                            // Floating Interactive Badge cleanly above heads
                            Positioned(
                              top: 10,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xE0241B14),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0x88F4B63F),
                                    ),
                                  ),
                                  child: Text(
                                    _storyLang == 'te'
                                        ? 'రాజు & లక్ష్మిని నొక్కండి'
                                        : _storyLang == 'hi'
                                            ? 'राजू या लक्ष्मी पर टैप करें'
                                            : 'Tap Raju or Lakshmi!',
                                    style: const TextStyle(
                                      color: Color(0xFFFFF4D1),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Animated Raju & Lakshmi standing on the 3D courtyard
                            Positioned(
                              left: 12,
                              right: 12,
                              bottom: 8,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  AnimatedCharacterAvatar(
                                    character: StorySpeaker.raju,
                                    height: 126,
                                    isSpeaking:
                                        _activeSpeaker != StorySpeaker.lakshmi,
                                    showNameTag: true,
                                    lang: _storyLang,
                                    onTap: () => setState(
                                      () => _activeSpeaker = StorySpeaker.raju,
                                    ),
                                  ),
                                  AnimatedCharacterAvatar(
                                    character: StorySpeaker.lakshmi,
                                    height: 126,
                                    isSpeaking:
                                        _activeSpeaker != StorySpeaker.raju,
                                    showNameTag: true,
                                    lang: _storyLang,
                                    onTap: () => setState(
                                      () =>
                                          _activeSpeaker = StorySpeaker.lakshmi,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Warm Storybook Speech Box
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                        decoration: const BoxDecoration(
                          color: AppColors.cardSurface,
                          border: Border(
                            top: BorderSide(
                              color: Color(0xFFE7D3AE),
                              width: 1.2,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _activeSpeaker ==
                                            StorySpeaker.lakshmi
                                        ? AppColors.terracotta
                                        : AppColors.primaryGreen,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    StoryGuideCatalog.speakerName(
                                      _activeSpeaker,
                                      _storyLang,
                                    ),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                GestureDetector(
                                  onTap: () => showRajuLakshmiStorySheet(
                                    context,
                                    screenId: StoryGuideScreenId.welcome,
                                    initialLang: _storyLang,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.auto_stories_rounded,
                                        size: 14,
                                        color: AppColors.terracotta,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _storyLang == 'te'
                                            ? 'మా కథ'
                                            : _storyLang == 'hi'
                                                ? 'कहानी सुनें'
                                                : 'Our Story',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.terracotta,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: Text(
                                _greetingLine(),
                                key: ValueKey('${_activeSpeaker}_$_storyLang'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.44,
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Tactile 3D Language Selection Card
                Depth3DCard(
                  padding: const EdgeInsets.all(14),
                  borderRadius: 20,
                  lipDepth: 3.5,
                  enableHoverTilt: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Tactile3DIconTile(
                            icon: Icons.translate_rounded,
                            size: 32,
                            iconSize: 17,
                            gradientColors: [
                              Color(0xFFE06E3F),
                              Color(0xFFB5441E),
                            ],
                            lipColor: Color(0xFF7D290D),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Select Language / భాషను ఎంచుకోండి',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: languages.map((lang) {
                          final isSelected = selectedLanguage == lang['code'];
                          return StitchSelectableChip(
                            label: '${lang['native']} (${lang['label']})',
                            isSelected: isSelected,
                            onSelected: () {
                              setState(() {
                                selectedLanguage = lang['code']!;
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Tactile 3D Primary Action Button
                StitchButton(
                  text: ctaText,
                  icon: Icons.home_work_rounded,
                  onPressed: widget.onGetStarted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

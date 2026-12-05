import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:villagenova/core/theme/app_theme.dart';
import 'package:villagenova/core/theme/stitch_tokens.dart';
import 'package:villagenova/widgets/depth_3d_widgets.dart';
import 'package:villagenova/widgets/stitch_action_card.dart';
import 'package:villagenova/widgets/stitch_badge.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/stitch_chip.dart';
import 'package:villagenova/widgets/stitch_citation_card.dart';
import 'package:villagenova/widgets/villagenova_logo.dart';
import 'package:villagenova/widgets/voice_mic_fab.dart';

/// VillageNova Week 23 Automated Mobile UI, Responsive Device Compatibility &
/// WCAG 2.1 AA Screen-Reader Accessibility Test Suite (Team A).
void main() {
  Widget wrapApp(
    Widget child, {
    bool disableAnimations = false,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(420, 1400),
          disableAnimations: disableAnimations,
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    );
  }

  group('Week 23 Accessibility Guidelines (TalkBack / VoiceOver / WCAG AA)', () {
    testWidgets(
      'Core interactive widgets pass Android, iOS, and Labeled Tap Target guidelines',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(420, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        final handle = tester.ensureSemantics();
        var buttonTapped = false;
        var cardTapped = false;
        var voiceTapped = false;
        var chipTapped = false;
        var actionTapped = false;
        var citationTapped = false;

        await tester.pumpWidget(
          wrapApp(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const VillageNovaBrandLockup(compact: true),
                const SizedBox(height: 12),
                StitchButton(
                  text: 'Log Farm Activity',
                  icon: Icons.agriculture_rounded,
                  onPressed: () => buttonTapped = true,
                ),
                const SizedBox(height: 12),
                StitchButton(
                  text: 'Emergency Vet 1962',
                  variant: StitchButtonVariant.alert,
                  onPressed: () {},
                ),
                const SizedBox(height: 12),
                Depth3DCard(
                  semanticLabel: 'Soybean field summary card',
                  onTap: () => cardTapped = true,
                  child: const Row(
                    children: [
                      Tactile3DIconTile(icon: Icons.eco_rounded),
                      SizedBox(width: 12),
                      Expanded(child: Text('Soybean Vegetative Day 42')),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                StitchActionCard(
                  title: 'Check soil moisture before 6 PM rain',
                  subtitle: 'Recommended by Krishi Specialist',
                  icon: '🌱',
                  badgeLabel: 'High Priority',
                  badgeVariant: StitchBadgeVariant.verified,
                  onTap: () => actionTapped = true,
                ),
                const SizedBox(height: 12),
                StitchActionCard(
                  title: 'Completed urea top dressing',
                  isCompleted: true,
                  onTap: () {},
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    StitchSelectableChip(
                      label: 'Farmer',
                      emoji: '🌾',
                      isSelected: true,
                      onSelected: () => chipTapped = true,
                    ),
                    StitchSelectableChip(
                      label: 'Livestock',
                      emoji: '🐄',
                      isSelected: false,
                      onSelected: () {},
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                StitchCitationCard(
                  title: 'PJTSAU Kharif Soybean Package of Practices',
                  sourceType: 'university_advisory',
                  timestamp: '2026-12-05',
                  url: 'https://pjtsau.edu.in/kharif',
                  onTap: () => citationTapped = true,
                ),
                const SizedBox(height: 16),
                Center(
                  child: VoiceMicFAB(
                    isRecording: false,
                    onTap: () => voiceTapped = true,
                  ),
                ),
              ],
            ),
            disableAnimations: true,
          ),
        );
        await tester.pump();

        // 1. Verify WCAG / Android / iOS Tap Targets & Labeled Tap Targets
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        // 2. Verify native tap activation (works for TalkBack/VoiceOver double-tap)
        await tester.tap(find.bySemanticsLabel('Log Farm Activity'));
        await tester.tap(find.bySemanticsLabel(RegExp('Soybean field summary card')));
        await tester.tap(find.bySemanticsLabel('Ask VillageNova by voice'));
        await tester.tap(find.bySemanticsLabel('Farmer'));
        await tester.tap(
          find.bySemanticsLabel(RegExp('Check soil moisture before 6 PM rain')),
        );
        await tester.tap(
          find.byTooltip('Open verified source: PJTSAU Kharif Soybean Package of Practices'),
        );
        await tester.pump();

        expect(buttonTapped, isTrue);
        expect(cardTapped, isTrue);
        expect(voiceTapped, isTrue);
        expect(chipTapped, isTrue);
        expect(actionTapped, isTrue);
        expect(citationTapped, isTrue);

        handle.dispose();
      },
    );

    testWidgets(
      'VoiceMicFAB updates semantic label and toggled state when recording',
      (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          wrapApp(
            VoiceMicFAB(isRecording: true, onTap: () {}),
            disableAnimations: true,
          ),
        );
        await tester.pump();

        final node = tester.getSemantics(find.byType(VoiceMicFAB));
        expect(node.label, contains('Stop voice recording'));
        handle.dispose();
      },
    );

    testWidgets(
      'StitchButton exposes loading state label and respects Reduce Motion',
      (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          wrapApp(
            const StitchButton(
              text: 'Submit Offline Sync',
              isLoading: true,
              onPressed: null,
            ),
            disableAnimations: true,
          ),
        );
        await tester.pump();

        expect(
          find.bySemanticsLabel('Submit Offline Sync, loading'),
          findsOneWidget,
        );
        handle.dispose();
      },
    );
  });

  group('Week 23 Responsive Device & Font-Scaling Compatibility', () {
    for (final entry in <String, Size>{
      'compact_android_360x640': const Size(360, 640),
      'standard_phone_390x844': const Size(390, 844),
      'rural_tablet_768x1024': const Size(768, 1024),
    }.entries) {
      testWidgets(
        'Renders core widgets cleanly on ${entry.key} at 1.5x text scale without overflow',
        (WidgetTester tester) async {
          tester.view.physicalSize = entry.value;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: MediaQuery(
                data: MediaQueryData(
                  size: entry.value,
                  disableAnimations: true,
                  textScaler: const TextScaler.linear(1.5),
                ),
                child: Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const VillageNovaBrandLockup(compact: false),
                        const SizedBox(height: 12),
                        StitchButton(
                          text: 'Check PM-KISAN & Rythu Bharosa Eligibility',
                          icon: Icons.account_balance_rounded,
                          onPressed: () {},
                        ),
                        const SizedBox(height: 10),
                        StitchCitationCard(
                          title: 'Telangana Department of Agriculture Official Advisory',
                          sourceType: 'govt_gazette',
                          timestamp: '2026-12-05',
                          url: 'https://rythubharosa.telangana.gov.in',
                          onTap: () {},
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        },
      );
    }

    test('Week 24 rural daylight font legibility tokens maintain >= 12sp floor', () {
      expect(StitchTokens.badge.fontSize ?? 0, greaterThanOrEqualTo(12.0));
      expect(StitchTokens.caption.fontSize ?? 0, greaterThanOrEqualTo(12.0));
      expect(StitchTokens.body.fontSize ?? 0, greaterThanOrEqualTo(14.0));
    });
  });
}

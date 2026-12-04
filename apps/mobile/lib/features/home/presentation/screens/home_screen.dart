import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/features/story_guide/raju_lakshmi_widgets.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/features/voice/presentation/widgets/voice_recorder_sheet.dart';
import 'package:villagenova/features/sync/presentation/widgets/offline_sync_sheet.dart';
import 'package:villagenova/models/resident_model.dart';
import 'package:villagenova/providers/home_provider.dart';
import 'package:villagenova/providers/offline_sync_provider.dart';
import 'package:villagenova/widgets/depth_3d_widgets.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/stitch_card.dart';
import 'package:villagenova/widgets/villagenova_logo.dart';
import 'package:villagenova/widgets/voice_mic_fab.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final Future<void> Function() onOpenAskAI;
  final Future<void> Function() onOpenMySpace;
  final Future<void> Function()? onOpenLivestock;
  final Future<void> Function()? onOpenEducation;
  final Future<void> Function() onOpenVillage;
  final Future<void> Function() onOpenSchemes;
  final Future<void> Function() onOpenNotifications;

  const HomeScreen({
    super.key,
    required this.onOpenAskAI,
    required this.onOpenMySpace,
    this.onOpenLivestock,
    this.onOpenEducation,
    required this.onOpenVillage,
    required this.onOpenSchemes,
    required this.onOpenNotifications,
  });

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _navIndex = 0;
  StorySpeaker _heroSpeaker = StorySpeaker.both;
  String _storyLang = 'en';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(homeProvider.notifier).fetchHomeDashboard();
    });
  }

  Map<String, VoidCallback> _buildStoryActionHandlers() {
    return {
      'myFarm': () {
        widget.onOpenMySpace();
      },
      'myLivestock': () {
        final fn = widget.onOpenLivestock ?? widget.onOpenMySpace;
        fn();
      },
      'myEducation': () {
        final fn = widget.onOpenEducation ?? widget.onOpenMySpace;
        fn();
      },
      'myVillage': () {
        widget.onOpenVillage();
      },
      'schemes': () {
        widget.onOpenSchemes();
      },
      'ask': () {
        widget.onOpenAskAI();
      },
    };
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeProvider);
    final dashboard = homeState.dashboard;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SunlitPaperBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Handcrafted Heritage Top Bar (Custom Logo + 3D Bell + Raju & Lakshmi Pill)
                _buildTopBrandBar(dashboard),
                const SizedBox(height: 14),

                // 2. Resident Greeting & Village Location Strip
                _buildGreetingStrip(dashboard),
                const SizedBox(height: 16),

                // 3. Interactive 3D Storytelling Hero Stage with Animated Raju & Lakshmi!
                _buildRajuLakshmiHeroStage(dashboard),
                const SizedBox(height: 16),

                // 4. 3D Weather Advisory Card
                _buildWeatherCard(dashboard),
                const SizedBox(height: 16),

                // 5. Today's Actions Card (Central Action Hub)
                _buildTodayActionsCard(dashboard),
                const SizedBox(height: 16),

                // 6. Harvest Weekly Progress Card (Warm Terracotta & Marigold 3D)
                _buildProgressCard(dashboard),
                const SizedBox(height: 16),

                // 7. 3D Tactile Quick Activity Buttons
                _buildQuickActionButtons(),
                const SizedBox(height: 16),

                // 8. My Livestock & Dairy Summary Card
                _buildLivestockSummaryCard(dashboard),
                const SizedBox(height: 16),

                // 8b. Week 19: Education, Scholarships & Rural Youth Careers Card
                _buildEducationSummaryCard(dashboard),
                const SizedBox(height: 16),

                // 9. Community & Schemes Duo 3D Cards
                _buildCommunityAndSchemeCards(),
                const SizedBox(height: 86),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: VoiceMicFAB(
        onTap: () => showRajuLakshmiVoiceStudio(
          context,
          onOpenFullChat: widget.onOpenAskAI,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (index) async {
          setState(() => _navIndex = index);
          if (index == 1) {
            await widget.onOpenMySpace();
            if (mounted) setState(() => _navIndex = 0);
          } else if (index == 2) {
            await widget.onOpenVillage();
            if (mounted) setState(() => _navIndex = 0);
          } else if (index == 3) {
            await widget.onOpenSchemes();
            if (mounted) setState(() => _navIndex = 0);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: AppColors.primaryGreen),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.agriculture_outlined),
            selectedIcon:
                Icon(Icons.agriculture_rounded, color: AppColors.primaryGreen),
            label: 'My Space',
          ),
          NavigationDestination(
            icon: Icon(Icons.holiday_village_outlined),
            selectedIcon: Icon(
              Icons.holiday_village_rounded,
              color: AppColors.primaryGreen,
            ),
            label: 'Village',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_outlined),
            selectedIcon: Icon(
              Icons.account_balance_rounded,
              color: AppColors.primaryGreen,
            ),
            label: 'Schemes',
          ),
        ],
      ),
    );
  }

  Widget _buildTopBrandBar(HomeDashboardModel? dashboard) {
    final unreadCount = dashboard?.unreadNotificationsCount ?? 0;

    return Row(
      children: [
        const Expanded(
          child: VillageNovaBrandLockup(
            compact: true,
            showTeluguSubtitle: true,
          ),
        ),
        // Sculpted 3D Notification Bell
        GestureDetector(
          onTap: () async {
            await widget.onOpenNotifications();
            if (mounted) {
              ref.read(homeProvider.notifier).fetchHomeDashboard();
            }
          },
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(8.5),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.warmBorder, width: 1.3),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.warmLip,
                        offset: Offset(0, 2.5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.notifications_active_outlined,
                    size: 19,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emergencyAlert,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                      child: Text(
                        unreadCount > 9 ? '9+' : '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Animated Dual-Portrait Raju & Lakshmi Story Guide Launcher
        StoryGuideAppBarButton(
          screenId: StoryGuideScreenId.home,
          lang: _storyLang,
          actionHandlers: _buildStoryActionHandlers(),
        ),
      ],
    );
  }

  Widget _buildGreetingStrip(HomeDashboardModel? dashboard) {
    final syncState = ref.watch(offlineSyncProvider);
    final isOffline = syncState.isOfflineMode;
    final pending = syncState.pendingCount;

    final syncLabel = isOffline
        ? (pending > 0 ? 'Offline • $pending' : 'Offline')
        : (pending > 0 ? 'Sync ($pending)' : 'Synced');
    final syncBg = isOffline
        ? const Color(0xFFFDF0E9)
        : (pending > 0 ? const Color(0xFFFFFBEB) : const Color(0xFFE9F6EE));
    final syncBorder = isOffline
        ? const Color(0xFFE7B69B)
        : (pending > 0 ? const Color(0xFFE9CA79) : const Color(0xFFA8DBB9));
    final syncColor = isOffline
        ? AppColors.terracottaDark
        : (pending > 0 ? const Color(0xFF92400E) : AppColors.primaryGreenDark);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          dashboard?.greeting ?? 'Good morning, Ravi',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF4EAD8),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.warmBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 14,
                    color: AppColors.terracotta,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    dashboard?.locationLabel ?? 'Ananthagiri • Vikarabad',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            // Week 21 Offline-First Outbox & Batch Sync Launcher Pill
            GestureDetector(
              onTap: () => showOfflineSyncStudio(context),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: syncBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: syncBorder, width: 1.2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isOffline
                            ? Icons.cloud_off_rounded
                            : (pending > 0
                                ? Icons.sync_rounded
                                : Icons.cloud_done_rounded),
                        size: 14,
                        color: syncColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        syncLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: syncColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _heroDialogue(HomeDashboardModel? dashboard) {
    final crop = dashboard?.activeCrop ?? 'Soybean';
    if (_heroSpeaker == StorySpeaker.raju) {
      if (_storyLang == 'te') {
        return 'మీ $crop పంట మరియు పాడి పశువుల రోజువారీ పనులకు నేనున్నానని మరచిపోకండి — "నా స్థలం" చూద్దామా?';
      }
      if (_storyLang == 'hi') {
        return 'आपकी $crop फसल और डेयरी पशुओं के हर काम के लिए मैं तैयार हूँ — आइए "मेरा स्थान" देखें!';
      }
      return 'I\'m tracking your $crop stage & dairy milk register! Tap "1-Min Guided Tour" or open My Space.';
    }
    if (_heroSpeaker == StorySpeaker.lakshmi) {
      if (_storyLang == 'te') {
        return 'ఈరోజు గ్రామ నోటీసులు, మార్కెట్ ధరలు, 25 ప్రభుత్వ పథకాల చెక్‌లిస్ట్ సిద్ధంగా ఉన్నాయి — కలిసి చూద్దాం!';
      }
      if (_storyLang == 'hi') {
        return 'आज के मंडी भाव, पंचायत सूचनाएँ और 25 सरकारी योजनाओं की सूची तैयार है — आइए साथ देखें!';
      }
      return 'Village notices, fresh mandi rates, and 25 schemes with document checklists are ready for you!';
    }
    if (_storyLang == 'te') {
      return 'నమస్కారం! రాజు & లక్ష్మి మీతో ఉన్నారు. యాప్‌లో ప్రతి ఫీచర్ ఎలా వాడాలో 1 నిమిషంలో కథలాగా చూపిస్తాం!';
    }
    if (_storyLang == 'hi') {
      return 'नमस्कार! राजू और लक्ष्मी आपके साथ हैं। 1 मिनट के इंटरैक्टिव गाइड में जानें पूरा ऐप कैसे इस्तेमाल करें!';
    }
    return 'Namaskaram! Tap Raju or Lakshmi anytime, or launch our 1-minute interactive story tour of every VillageNova feature.';
  }

  Widget _buildRajuLakshmiHeroStage(HomeDashboardModel? dashboard) {
    return Depth3DCard(
      padding: EdgeInsets.zero,
      borderRadius: 24,
      borderColor: const Color(0xFFDAB067),
      lipColor: const Color(0xFFC09349),
      lipDepth: 5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 3D Sunlit Village Courtyard Stage with Animated Raju & Lakshmi
          SizedBox(
            height: 190,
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
                        Color(0x20FFF8E5),
                        Color(0x18FBF1DA),
                        Color(0x98F6E8CB),
                      ],
                    ),
                  ),
                ),
                // Top Header Strip (Village Story Guides + EN/తె/हि) cleanly above heads
                Positioned(
                  top: 9,
                  left: 10,
                  right: 10,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xDC241B14),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Text(
                          'Village Story Guides',
                          style: TextStyle(
                            color: Color(0xFFFFF4D1),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          color: const Color(0xEBFFFBF2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFDAB067)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _stageLangChip('en', 'EN'),
                            _stageLangChip('te', 'తె'),
                            _stageLangChip('hi', 'हि'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 8,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AnimatedCharacterAvatar(
                        character: StorySpeaker.raju,
                        height: 110,
                        isSpeaking: _heroSpeaker != StorySpeaker.lakshmi,
                        showNameTag: true,
                        lang: _storyLang,
                        onTap: () =>
                            setState(() => _heroSpeaker = StorySpeaker.raju),
                      ),
                      AnimatedCharacterAvatar(
                        character: StorySpeaker.lakshmi,
                        height: 110,
                        isSpeaking: _heroSpeaker != StorySpeaker.raju,
                        showNameTag: true,
                        lang: _storyLang,
                        onTap: () =>
                            setState(() => _heroSpeaker = StorySpeaker.lakshmi),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Dialogue + Interactive Tour & Ask Controls
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            color: AppColors.cardSurface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    _heroDialogue(dashboard),
                    key: ValueKey('${_heroSpeaker}_$_storyLang'),
                    style: const TextStyle(
                      fontSize: 12.8,
                      height: 1.42,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StitchButton(
                        text: _storyLang == 'te'
                            ? 'కథా టూర్'
                            : _storyLang == 'hi'
                                ? 'कहानी टूर'
                                : 'Story Tour',
                        icon: Icons.auto_stories_rounded,
                        height: 44,
                        onPressed: () => showRajuLakshmiStorySheet(
                          context,
                          screenId: StoryGuideScreenId.home,
                          initialLang: _storyLang,
                          actionHandlers: _buildStoryActionHandlers(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StitchButton(
                        text: _storyLang == 'te'
                            ? 'మమ్మల్ని అడగండి'
                            : _storyLang == 'hi'
                                ? 'हमसे पूछें'
                                : 'Ask Us',
                        icon: Icons.record_voice_over_rounded,
                        variant: StitchButtonVariant.gold,
                        height: 44,
                        onPressed: widget.onOpenAskAI,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stageLangChip(String code, String label) {
    final active = _storyLang == code;
    return GestureDetector(
      onTap: () => setState(() => _storyLang = code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: active ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherCard(HomeDashboardModel? dashboard) {
    return Depth3DCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFEEF7FE), Color(0xFFDCEEFB)],
      ),
      borderColor: const Color(0xFF9ACCF0),
      lipColor: const Color(0xFF71B1DF),
      lipDepth: 4,
      child: Row(
        children: [
          const Tactile3DIconTile(
            icon: Icons.water_drop_rounded,
            size: 48,
            iconSize: 25,
            gradientColors: [Color(0xFF288AD2), Color(0xFF155E94)],
            lipColor: Color(0xFF0D4068),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dashboard?.weatherHeadline ??
                      'Rain Expected Today (6:00 PM)',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0C4A6E),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  dashboard?.weatherAdvisory ??
                      '14 mm forecast • Avoid irrigation this evening',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF155E75),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _activityTypeForAction(String actionType) {
    switch (actionType) {
      case 'check_soil':
      case 'irrigation':
        return 'irrigation';
      case 'spray':
        return 'spray';
      case 'fertilizer':
        return 'fertilizer';
      case 'weeding':
        return 'weeding';
      default:
        return 'scouting';
    }
  }

  void _showLogFromActionSheet(TodayActionModel action) {
    String activityType = _activityTypeForAction(action.actionType);
    final descController = TextEditingController(text: action.title);
    final costController = TextEditingController(text: '0');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Complete & Log Farm Activity',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Logs this task in My Farm timeline & updates your weekly progress.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  'irrigation',
                  'scouting',
                  'fertilizer',
                  'spray',
                  'weeding',
                ].map((t) {
                  final selected = activityType == t;
                  return ChoiceChip(
                    label: Text('${t[0].toUpperCase()}${t.substring(1)}'),
                    selected: selected,
                    selectedColor: const Color(0xFFDCFCE7),
                    onSelected: (val) {
                      if (val) setModalState(() => activityType = t);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(
                  labelText: 'Activity Description',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: costController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Cost Incurred (₹)',
                ),
              ),
              const SizedBox(height: 16),
              StitchButton(
                text: 'Save & Complete Task',
                icon: Icons.check_circle_rounded,
                onPressed: () async {
                  final nav = Navigator.of(ctx);
                  final messenger = ScaffoldMessenger.of(context);
                  final cost = double.tryParse(costController.text) ?? 0.0;
                  final desc = descController.text.trim().isEmpty
                      ? action.title
                      : descController.text.trim();
                  final isOffline =
                      ref.read(offlineSyncProvider).isOfflineMode;
                  if (isOffline) {
                    await ref.read(offlineSyncProvider.notifier).enqueueMutation(
                          mutationType: 'farm_activity',
                          displayTitle: '$desc (₹${cost.toStringAsFixed(0)})',
                          payload: {
                            'task_id': action.id,
                            'activity_type': activityType,
                            'description': desc,
                            'cost_incurred': cost,
                          },
                        );
                  } else {
                    await ref.read(homeProvider.notifier).logActionAsActivity(
                          taskId: action.id,
                          activityType: activityType,
                          description: desc,
                          cost: cost,
                        );
                  }
                  if (ctx.mounted) nav.pop();
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          isOffline
                              ? 'Saved offline to Outbox! Tap Sync when back in signal.'
                              : 'Logged to My Farm & updated weekly progress!',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTodayActionsCard(HomeDashboardModel? dashboard) {
    final actions = dashboard?.todayActions ?? [];
    final cropLabel = dashboard?.activeCrop ?? 'Soybean';

    return StitchCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "TODAY'S ACTIONS",
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textMuted,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F6EE),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFB3DFC2)),
                ),
                child: Text(
                  'For $cropLabel',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.primaryGreenDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...actions.map((action) {
            final isDone = action.completed;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: isDone
                    ? const Color(0xFFF6F2E9)
                    : const Color(0xFFFFFEFA),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDone
                      ? const Color(0xFFE5DAC8)
                      : AppColors.warmBorder,
                ),
              ),
              child: ListTile(
                dense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                leading: Checkbox(
                  value: isDone,
                  activeColor: AppColors.primaryGreen,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                  onChanged: (_) =>
                      ref.read(homeProvider.notifier).toggleAction(action.id),
                ),
                title: Text(
                  action.title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                    color:
                        isDone ? AppColors.textMuted : AppColors.textPrimary,
                  ),
                ),
                trailing: isDone
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Done ✓',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryGreenDark,
                          ),
                        ),
                      )
                    : TextButton.icon(
                        onPressed: () => _showLogFromActionSheet(action),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFECF8F0),
                          foregroundColor: AppColors.primaryGreenDark,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(color: Color(0xFFA8DBB9)),
                          ),
                        ),
                        icon: const Icon(Icons.add_task_rounded, size: 14),
                        label: const Text(
                          'Log',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildProgressCard(HomeDashboardModel? dashboard) {
    final completedCount = dashboard?.completedTasks ?? 1;
    final totalCount = dashboard?.totalTasks ?? 3;
    final percentage = dashboard?.progressPercentage ?? 33;
    final progressVal =
        totalCount > 0 ? (completedCount / totalCount).clamp(0.0, 1.0) : 0.0;

    return Depth3DCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFF5EC), Color(0xFFFBE6D6)],
      ),
      borderColor: const Color(0xFFE7B69B),
      lipColor: const Color(0xFFC98A68),
      lipDepth: 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.wb_sunny_rounded,
                    size: 16,
                    color: AppColors.terracotta,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'THIS WEEK HARVEST PROGRESS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: AppColors.terracottaDark,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.terracotta,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$percentage%',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 12,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: const Color(0xFFF3D5C1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progressVal,
                backgroundColor: Colors.transparent,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.terracotta,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$completedCount of $totalCount planned activities logged this week',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.terracottaDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButtons() {
    return Row(
      children: [
        Expanded(
          child: _buildQuickActionButton(
            icon: Icons.edit_calendar_rounded,
            label: 'Log Activity',
            gradientColors: const [Color(0xFF2D8A56), Color(0xFF195834)],
            lipColor: const Color(0xFF103A22),
            onTap: widget.onOpenMySpace,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildQuickActionButton(
            icon: Icons.camera_alt_rounded,
            label: 'Leaf Photo',
            gradientColors: const [Color(0xFFE06E3F), Color(0xFFB5441E)],
            lipColor: const Color(0xFF7D290D),
            onTap: widget.onOpenMySpace,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildQuickActionButton(
            icon: Icons.currency_rupee_rounded,
            label: 'Add Expense',
            gradientColors: const [Color(0xFFF3B43A), Color(0xFFC97B12)],
            lipColor: const Color(0xFF8C5108),
            onTap: widget.onOpenMySpace,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required List<Color> gradientColors,
    required Color lipColor,
    required VoidCallback onTap,
  }) {
    return Depth3DCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      borderRadius: 18,
      lipDepth: 3.5,
      child: Column(
        children: [
          Tactile3DIconTile(
            icon: icon,
            size: 38,
            iconSize: 20,
            gradientColors: gradientColors,
            lipColor: lipColor,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLivestockSummaryCard(HomeDashboardModel? dashboard) {
    final herdCount = dashboard?.livestockCount ?? 2;
    final todayMilk = dashboard?.todayMilkLiters ?? 8.6;
    final dueVaccines = dashboard?.dueVaccinationsCount ?? 2;

    return Depth3DCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFBEA), Color(0xFFFAECC4)],
      ),
      borderColor: const Color(0xFFE9CA79),
      lipColor: const Color(0xFFCDA749),
      lipDepth: 4.5,
      padding: const EdgeInsets.all(14),
      onTap: () async {
        final openFn = widget.onOpenLivestock ?? widget.onOpenMySpace;
        await openFn();
        if (mounted) {
          ref.read(homeProvider.notifier).fetchHomeDashboard();
        }
      },
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF6C65B), Color(0xFFD68D1C)],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF9E610C),
                  offset: Offset(0, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: const Center(
              child: Text('🐃', style: TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Livestock & Dairy',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF6B350A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$herdCount animals • ${todayMilk.toStringAsFixed(1)} L milk today',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF8F4E12),
                  ),
                ),
              ],
            ),
          ),
          if (dueVaccines > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Text(
                '$dueVaccines due',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFB91C1C),
                ),
              ),
            ),
          ],
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            color: Color(0xFF8F4E12),
            size: 22,
          ),
        ],
      ),
    );
  }

  Widget _buildEducationSummaryCard(HomeDashboardModel? dashboard) {
    final schCount = dashboard?.scholarshipMatchesCount ?? 6;
    final streak = dashboard?.studyStreakDays ?? 3;
    final doneMs = dashboard?.completedStudyMilestones ?? 1;
    final totalMs = dashboard?.totalStudyMilestones ?? 4;

    return Depth3DCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFEEF7F2), Color(0xFFDCEEE4)],
      ),
      borderColor: const Color(0xFFA2D2B6),
      lipColor: const Color(0xFF79B492),
      lipDepth: 4.5,
      padding: const EdgeInsets.all(14),
      onTap: () async {
        final openFn = widget.onOpenEducation ?? widget.onOpenMySpace;
        await openFn();
        if (mounted) {
          ref.read(homeProvider.notifier).fetchHomeDashboard();
        }
      },
      child: Row(
        children: [
          const Tactile3DIconTile(
            icon: Icons.school_rounded,
            size: 48,
            iconSize: 25,
            gradientColors: [Color(0xFF288250), Color(0xFF155331)],
            lipColor: Color(0xFF0D3820),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Education & Scholarships',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryGreenDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$schCount matched • $doneMs/$totalMs milestones • Daily Quiz',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4E5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE7B69B)),
            ),
            child: Text(
              '🔥 ${streak}d',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.terracottaDark,
              ),
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.primaryGreenDark,
            size: 22,
          ),
        ],
      ),
    );
  }

  Widget _buildCommunityAndSchemeCards() {
    final dashboard = ref.read(homeProvider).dashboard;
    final updatesCnt = dashboard?.villageUpdatesCount ?? 4;
    final schemesCnt = dashboard?.schemeMatchesCount ?? 9;
    final trackedCnt = dashboard?.trackedSchemesCount ?? 1;

    return Row(
      children: [
        Expanded(
          child: Depth3DCard(
            onTap: widget.onOpenVillage,
            padding: const EdgeInsets.all(14),
            lipDepth: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Tactile3DIconTile(
                  icon: Icons.campaign_rounded,
                  size: 40,
                  iconSize: 21,
                  gradientColors: [Color(0xFFE06E3F), Color(0xFFB5441E)],
                  lipColor: Color(0xFF7D290D),
                ),
                const SizedBox(height: 10),
                const Text(
                  'My Village',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$updatesCnt verified updates',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Depth3DCard(
            onTap: () async {
              await widget.onOpenSchemes();
              if (mounted) {
                ref.read(homeProvider.notifier).fetchHomeDashboard();
              }
            },
            padding: const EdgeInsets.all(14),
            lipDepth: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Tactile3DIconTile(
                  icon: Icons.account_balance_rounded,
                  size: 40,
                  iconSize: 21,
                  gradientColors: [Color(0xFF2D8A56), Color(0xFF195834)],
                  lipColor: Color(0xFF103A22),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Schemes',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$schemesCnt matched • $trackedCnt tracked',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

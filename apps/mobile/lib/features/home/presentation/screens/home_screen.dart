import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/features/sync/presentation/widgets/offline_sync_sheet.dart';
import 'package:villagenova/features/voice/presentation/widgets/voice_recorder_sheet.dart';
import 'package:villagenova/models/resident_model.dart';
import 'package:villagenova/providers/auth_provider.dart';
import 'package:villagenova/providers/farm_provider.dart';
import 'package:villagenova/providers/home_provider.dart';
import 'package:villagenova/providers/offline_sync_provider.dart';
import 'package:villagenova/providers/village_provider.dart';
import 'package:villagenova/widgets/ap_village_picker_sheet.dart';
import 'package:villagenova/widgets/villagenova_logo.dart';
import 'package:villagenova/widgets/voice_mic_fab.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final Future<void> Function() onOpenAskAI;
  final Future<void> Function() onOpenLeafDoctor;
  final Future<void> Function() onOpenMySpace;
  final Future<void> Function()? onOpenLivestock;
  final Future<void> Function()? onOpenEducation;
  final Future<void> Function() onOpenVillage;
  final Future<void> Function() onOpenSchemes;
  final Future<void> Function() onOpenNotifications;
  final Future<void> Function() onOpenAccount;

  const HomeScreen({
    super.key,
    required this.onOpenAskAI,
    required this.onOpenLeafDoctor,
    required this.onOpenMySpace,
    this.onOpenLivestock,
    this.onOpenEducation,
    required this.onOpenVillage,
    required this.onOpenSchemes,
    required this.onOpenNotifications,
    required this.onOpenAccount,
  });

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(homeProvider.notifier).fetchHomeDashboard();
    });
  }

  Future<void> _switchApVillage() async {
    final resident = ref.read(authProvider).resident;
    final chosen = await showApVillagePicker(
      context,
      initialDistrict: resident?.district,
    );
    if (chosen == null || !mounted) return;

    await ref.read(authProvider.notifier).updatePersonalInfo(
          district: chosen.district,
          villageName: chosen.name,
          mandal: chosen.mandal,
          latitude: chosen.latitude,
          longitude: chosen.longitude,
          soilType: chosen.soilType,
        );
    await Future.wait([
      ref.read(homeProvider.notifier).fetchHomeDashboard(),
      ref.read(farmProvider.notifier).fetchMyFarm(),
      ref.read(villageProvider.notifier).fetchVillageFeed(
            villageId: chosen.id,
            villageName: chosen.name,
            district: chosen.district,
            lat: chosen.latitude,
            lon: chosen.longitude,
          ),
    ]);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Updated live weather & dashboard to ${chosen.name}, ${chosen.district} (AP).'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeProvider);
    final authState = ref.watch(authProvider);
    final dashboard = homeState.dashboard;
    final resident = authState.resident;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryGreen,
          onRefresh: () => ref.read(homeProvider.notifier).fetchHomeDashboard(),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 92),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Clean Top Header Bar (Brand on left, Notification + Top-Rightmost Account Symbol on right)
                    _buildCleanTopBar(dashboard, resident),
                    const SizedBox(height: 18),

                    // 2. Personalized Greeting & Tappable Andhra Pradesh Village Switcher
                    _buildGreetingAndLocation(dashboard, resident),
                    const SizedBox(height: 16),

                    // 3. Real Live Weather & Spray Safety Card
                    _buildLiveWeatherCard(dashboard),
                    const SizedBox(height: 20),

                    // 4. Clean 2x3 Core Services Grid (Ask AI, Leaf Doctor, Voice, My Farm, Village & Mandi, Schemes)
                    const Text(
                      'Quick Services',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildServicesGrid(dashboard),
                    const SizedBox(height: 20),

                    // 5. Today's Tasks & Weekly Progress Card
                    _buildTodayActionsCard(dashboard),
                    const SizedBox(height: 16),

                    // 6. Compact Livestock & Learning Summary Row
                    _buildCompactSummaryRow(dashboard),
                  ],
                ),
              ),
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
        backgroundColor: Colors.white,
        elevation: 2,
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
            selectedIcon: Icon(Icons.agriculture_rounded, color: AppColors.primaryGreen),
            label: 'My Space',
          ),
          NavigationDestination(
            icon: Icon(Icons.holiday_village_outlined),
            selectedIcon: Icon(Icons.holiday_village_rounded, color: AppColors.primaryGreen),
            label: 'Village',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_outlined),
            selectedIcon: Icon(Icons.account_balance_rounded, color: AppColors.primaryGreen),
            label: 'Schemes',
          ),
        ],
      ),
    );
  }

  /// Clean Top Bar with Notification Bell + Top-Rightmost Account Symbol right beside it.
  Widget _buildCleanTopBar(HomeDashboardModel? dashboard, ResidentProfileModel? resident) {
    final unreadCount = dashboard?.unreadNotificationsCount ?? 0;
    final initials = resident?.initials ??
        ((dashboard?.residentName.isNotEmpty ?? false)
            ? dashboard!.residentName[0].toUpperCase()
            : 'VN');

    return Row(
      children: [
        const Expanded(
          child: VillageNovaBrandLockup(
            compact: true,
            showTeluguSubtitle: false,
          ),
        ),

        // Notification Symbol
        Tooltip(
          message: 'Notifications & Reminders',
          child: InkWell(
            onTap: () async {
              await widget.onOpenNotifications();
              if (mounted) {
                ref.read(homeProvider.notifier).fetchHomeDashboard();
              }
            },
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    size: 22,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        unreadCount > 9 ? '9+' : '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 10),

        // Top-Rightmost Account Symbol & Personal Information Button (right beside Notification!)
        Tooltip(
          message: 'Account & Personal Information',
          child: Semantics(
            label: 'Account and Personal Information',
            button: true,
            child: InkWell(
              onTap: () async {
                await widget.onOpenAccount();
                if (mounted) {
                  ref.read(homeProvider.notifier).fetchHomeDashboard();
                }
              },
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFA8DBB9), width: 2),
                    ),
                    child: Center(
                      child: resident != null
                          ? Text(
                              initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : const Icon(
                              Icons.person_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGreetingAndLocation(HomeDashboardModel? dashboard, ResidentProfileModel? resident) {
    final syncState = ref.watch(offlineSyncProvider);
    final isOffline = syncState.isOfflineMode;
    final pending = syncState.pendingCount;
    final displayVillage = dashboard != null
        ? '${dashboard.villageName}, ${dashboard.district} (AP)'
        : (resident?.displayLocation ?? 'Guntur, Andhra Pradesh');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          dashboard?.greeting ?? 'Welcome, ${resident?.fullName ?? 'Member'}',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // Interactive Andhra Pradesh Village Switcher Pill
            InkWell(
              onTap: _switchApVillage,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFD1D5DB)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on_rounded, size: 15, color: AppColors.primaryGreen),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        displayVillage,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),

            // Compact Crop Tag
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE9F6EE),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                dashboard?.activeCrop ?? resident?.primaryCrop ?? 'Paddy',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryGreenDark,
                ),
              ),
            ),

            // Sync Status Pill
            InkWell(
              onTap: () => showOfflineSyncStudio(context),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isOffline ? const Color(0xFFFEF2F2) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isOffline ? const Color(0xFFFCA5A5) : const Color(0xFFE5E7EB),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isOffline ? Icons.cloud_off_rounded : Icons.cloud_done_outlined,
                      size: 14,
                      color: isOffline ? const Color(0xFFB91C1C) : AppColors.primaryGreen,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isOffline ? 'Offline ($pending)' : 'Synced',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isOffline ? const Color(0xFFB91C1C) : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  IconData _weatherIcon(String condition) {
    final c = condition.toLowerCase();
    if (c.contains('thunder') || c.contains('storm')) return Icons.thunderstorm_rounded;
    if (c.contains('rain') || c.contains('shower')) return Icons.water_drop_rounded;
    if (c.contains('clear') || c.contains('sun')) return Icons.wb_sunny_rounded;
    return Icons.cloud_outlined;
  }

  Widget _buildLiveWeatherCard(HomeDashboardModel? dashboard) {
    final tempText = dashboard != null ? '${dashboard.temperatureC.toStringAsFixed(1)}°C' : '--°C';
    final condText = dashboard?.weatherCondition ?? 'Loading live weather...';
    final humText = dashboard != null ? '${dashboard.humidityPct}%' : '--';
    final windText = dashboard != null ? '${dashboard.windSpeedKmh.toStringAsFixed(1)} km/h' : '--';
    final rainText = dashboard != null ? '${dashboard.rainProbPct}% (${dashboard.rainfallMm.toStringAsFixed(1)} mm)' : '--';
    final spraySafe = (dashboard?.sprayAction ?? 'SPRAY_ALLOWED') == 'SPRAY_ALLOWED';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF155E3A), Color(0xFF1F7A4D)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_weatherIcon(condText), color: const Color(0xFFFDE68A), size: 36),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          tempText,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            (dashboard?.isLiveWeather ?? true) ? 'LIVE • Open-Meteo' : 'CACHED',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$condText • ${dashboard?.villageName ?? "Guntur"}',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withOpacity(0.92),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _WeatherMetric(label: 'Humidity', value: humText),
              const SizedBox(width: 12),
              _WeatherMetric(label: 'Wind', value: windText),
              const SizedBox(width: 12),
              _WeatherMetric(label: 'Rain', value: rainText),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  spraySafe ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
                  size: 16,
                  color: spraySafe ? const Color(0xFFBBF7D0) : const Color(0xFFFDE68A),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    dashboard?.weatherAdvisory ?? 'Fetching live village spray window...',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                      height: 1.35,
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

  Widget _buildServicesGrid(HomeDashboardModel? dashboard) {
    final tiles = [
      _ServiceItem(
        title: 'Ask AI',
        subtitle: 'Trained AP Advisor',
        icon: Icons.auto_awesome_rounded,
        iconBg: const Color(0xFFE9F6EE),
        iconColor: AppColors.primaryGreen,
        onTap: widget.onOpenAskAI,
      ),
      _ServiceItem(
        title: 'Leaf Doctor',
        subtitle: 'Scan Leaf Photo',
        icon: Icons.biotech_rounded,
        iconBg: const Color(0xFFEFF6FF),
        iconColor: const Color(0xFF1D4ED8),
        onTap: widget.onOpenLeafDoctor,
      ),
      _ServiceItem(
        title: 'Voice AI',
        subtitle: 'Speak Live (EN/TE)',
        icon: Icons.mic_rounded,
        iconBg: const Color(0xFFFFF7ED),
        iconColor: const Color(0xFFC2410C),
        onTap: () => showRajuLakshmiVoiceStudio(
          context,
          onOpenFullChat: widget.onOpenAskAI,
        ),
      ),
      _ServiceItem(
        title: 'My Farm',
        subtitle: dashboard?.activeCrop ?? 'Crop & Logs',
        icon: Icons.agriculture_rounded,
        iconBg: const Color(0xFFF0FDF4),
        iconColor: const Color(0xFF15803D),
        onTap: widget.onOpenMySpace,
      ),
      _ServiceItem(
        title: 'AP Village',
        subtitle: 'Mandi & Alerts',
        icon: Icons.holiday_village_rounded,
        iconBg: const Color(0xFFFEF3C7),
        iconColor: const Color(0xFFB45309),
        onTap: widget.onOpenVillage,
      ),
      _ServiceItem(
        title: 'Govt Schemes',
        subtitle: '${dashboard?.schemeMatchesCount ?? 9} Matched',
        icon: Icons.account_balance_rounded,
        iconBg: const Color(0xFFF3E8FF),
        iconColor: const Color(0xFF6B21A8),
        onTap: widget.onOpenSchemes,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tiles.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.96,
      ),
      itemBuilder: (context, idx) {
        final item = tiles[idx];
        return InkWell(
          onTap: item.onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: item.iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item.icon, color: item.iconColor, size: 22),
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTodayActionsCard(HomeDashboardModel? dashboard) {
    final actions = dashboard?.todayActions ?? [];
    final completed = dashboard?.completedTasks ?? 0;
    final total = dashboard?.totalTasks ?? actions.length;
    final pct = dashboard?.progressPercentage ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Today's Farm Tasks",
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '$completed/$total ($pct%)',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (pct / 100.0).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: const Color(0xFFE5E7EB),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
            ),
          ),
          const SizedBox(height: 12),
          if (actions.isEmpty)
            const Text(
              'All caught up for today.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            )
          else
            ...actions.map((act) {
              return InkWell(
                onTap: () => ref.read(homeProvider.notifier).toggleAction(act.id),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        act.completed
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: act.completed
                            ? AppColors.primaryGreen
                            : const Color(0xFF9CA3AF),
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          act.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: act.completed
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                            decoration: act.completed
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildCompactSummaryRow(HomeDashboardModel? dashboard) {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => (widget.onOpenLivestock ?? widget.onOpenMySpace)(),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.pets_outlined, size: 18, color: AppColors.terracotta),
                      SizedBox(width: 6),
                      Text(
                        'Livestock',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${dashboard?.livestockCount ?? 2} Animals • ${(dashboard?.todayMilkLiters ?? 8.5).toStringAsFixed(1)} L milk',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: () => (widget.onOpenEducation ?? widget.onOpenMySpace)(),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.school_outlined, size: 18, color: Color(0xFF1D4ED8)),
                      SizedBox(width: 6),
                      Text(
                        'Education',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${dashboard?.scholarshipMatchesCount ?? 6} Scholarships matched',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WeatherMetric extends StatelessWidget {
  final String label;
  final String value;

  const _WeatherMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.white.withOpacity(0.75),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;

  const _ServiceItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });
}

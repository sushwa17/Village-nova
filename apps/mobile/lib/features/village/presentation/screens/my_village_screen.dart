import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/widgets/stitch_card.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/providers/auth_provider.dart';
import 'package:villagenova/providers/farm_provider.dart';
import 'package:villagenova/providers/home_provider.dart';
import 'package:villagenova/providers/village_provider.dart';
import 'package:villagenova/models/village_feed_model.dart';
import 'package:villagenova/widgets/ap_village_picker_sheet.dart';
import 'package:villagenova/features/story_guide/raju_lakshmi_widgets.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/widgets/depth_3d_widgets.dart';

class MyVillageScreen extends ConsumerStatefulWidget {
  const MyVillageScreen({super.key});

  @override
  ConsumerState<MyVillageScreen> createState() => _MyVillageScreenState();
}

class _MyVillageScreenState extends ConsumerState<MyVillageScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(villageProvider.notifier).fetchVillageFeed();
    });
  }

  Future<void> _switchVillage() async {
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
      ref.read(villageProvider.notifier).fetchVillageFeed(
            villageId: chosen.id,
            villageName: chosen.name,
            district: chosen.district,
            lat: chosen.latitude,
            lon: chosen.longitude,
          ),
      ref.read(homeProvider.notifier).fetchHomeDashboard(),
      ref.read(farmProvider.notifier).fetchMyFarm(),
    ]);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Switched live weather & mandi to ${chosen.name}, ${chosen.district} (Andhra Pradesh).',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final villageState = ref.watch(villageProvider);
    final feed = villageState.feed;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'My Village & AP Mandi',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17.5),
        ),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: _switchVillage,
            icon: const Icon(Icons.location_on_outlined, size: 16),
            label: const Text('Change Village', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            style: TextButton.styleFrom(foregroundColor: AppColors.primaryGreenDark),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Sync Village Feed',
            onPressed: () => ref.read(villageProvider.notifier).fetchVillageFeed(),
          ),
        ],
      ),
      body: SunlitPaperBackdrop(
        child: villageState.status == VillageStatus.loading && feed == null
            ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
            : RefreshIndicator(
                color: AppColors.primaryGreen,
                onRefresh: () => ref.read(villageProvider.notifier).fetchVillageFeed(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Animated Lakshmi Village Notices & Mandi Guide
                      const StoryCompanionBanner(
                        screenId: StoryGuideScreenId.myVillage,
                      ),
                      const SizedBox(height: 14),
                      if (feed != null) ...[
                      // 1. Village Header
                      _buildVillageHeader(feed),
                      const SizedBox(height: 14),

                      // 2. Urgent Emergency Banner (if any)
                      if (feed.activeAlertsCount > 0) ...[
                        _buildUrgentAlertBanner(feed),
                        const SizedBox(height: 14),
                      ],

                      // 3. Hyperlocal Weather & Dynamic Spray Trigger Card
                      _buildWeatherCard(feed.weather, villageState.selectedScenario),
                      const SizedBox(height: 16),

                      // 4. APMC Mandi Market Prices Ticker
                      _buildMandiPricesSection(feed.mandiPrices),
                      const SizedBox(height: 16),

                      // 5. Category Filter Bar
                      _buildCategoryFilters(villageState.selectedCategory),
                      const SizedBox(height: 14),

                      // 6. Community Bulletin Board Feed
                      _buildBulletinsList(villageState.filteredBulletins),
                      const SizedBox(height: 32),
                    ] else ...[
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32.0),
                          child: Text(
                            'Unable to load village feed. Pull down to refresh.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ),
                    ],
                    ],
                  ),
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.campaign_outlined),
        label: const Text('Post Notice', style: TextStyle(fontWeight: FontWeight.w700)),
        onPressed: () => _showPostNoticeModal(context),
      ),
    );
  }

  Widget _buildVillageHeader(VillageFeedModel feed) {
    return GestureDetector(
      onTap: _switchVillage,
      child: StitchCard(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.holiday_village, color: AppColors.primaryGreen, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          feed.villageName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${feed.mandal} • ${feed.district}, Andhra Pradesh',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.verified, size: 14, color: AppColors.primaryGreen),
                      const SizedBox(width: 4),
                      Text(
                        '${feed.bulletins.length} Notices',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sensors, size: 12, color: AppColors.success),
                    SizedBox(width: 3),
                    Text(
                      'LIVE OPEN-METEO',
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.success),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUrgentAlertBanner(VillageFeedModel feed) {
    final emergency = feed.bulletins.firstWhere(
      (b) => b.isEmergency,
      orElse: () => feed.bulletins.first,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🚨', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'URGENT PANCHAYAT BROADCAST',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF991B1B),
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  emergency.title,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF7F1D1D)),
                ),
                const SizedBox(height: 2),
                Text(
                  emergency.content,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B), height: 1.3),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () => _showAISummarySheet(context, emergency),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.menu_book_rounded, size: 13, color: Color(0xFF991B1B)),
                          SizedBox(width: 4),
                          Text(
                            "Lakshmi's Summary (EN / తెలుగు)",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF991B1B),
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final receipt = await ref
                            .read(villageProvider.notifier)
                            .dispatchEmergencyPush(emergency.id);
                        final reached = receipt?['estimated_residents_reached'] ?? 420;
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                '🚨 Emergency push broadcast sent to $reached residents via Supabase Realtime!',
                              ),
                            ),
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.podcasts, size: 12, color: Color(0xFF991B1B)),
                            SizedBox(width: 4),
                            Text(
                              'Send Push Alert',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF991B1B),
                              ),
                            ),
                          ],
                        ),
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

  Widget _buildWeatherCard(VillageWeatherModel weather, String selectedScenario) {
    const scenarios = [
      {'key': 'default', 'label': '6 PM Storm'},
      {'key': 'clear_morning', 'label': 'Clear Morning'},
      {'key': 'high_wind', 'label': 'High Wind'},
      {'key': 'dry_spell', 'label': 'Dry Spell'},
    ];
    final isSafe = weather.sprayAction == 'SPRAY_ALLOWED';
    final isHold = weather.sprayAction == 'HOLD_SPRAY';
    final sprayColor = isSafe
        ? const Color(0xFF15803D)
        : (isHold ? const Color(0xFFB91C1C) : const Color(0xFFB45309));
    final sprayBg = isSafe
        ? const Color(0xFFDCFCE7)
        : (isHold ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7));

    return StitchCard(
      backgroundColor: const Color(0xFFF0F9FF),
      borderColor: const Color(0xFFBAE6FD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.cloudy_snowing, color: Color(0xFF0284C7), size: 28),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${weather.tempC}°C • ${weather.windSpeedKmh} km/h',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0369A1),
                        ),
                      ),
                      Text(
                        weather.condition,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0284C7)),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: sprayBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      weather.sprayAction.replaceAll('_', ' '),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: sprayColor),
                    ),
                    Text(
                      '${weather.rainProbPct}% • ${weather.rainfallMm} mm',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: sprayColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Dynamic Spray Window Banner (Week 13)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE0F2FE)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Best Spray Window: ${weather.bestSprayWindow}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: sprayColor),
                ),
                const SizedBox(height: 4),
                Text(
                  weather.advisory,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF075985), fontWeight: FontWeight.w500, height: 1.3),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Scenario Switcher Chips
          Wrap(
            spacing: 6,
            children: scenarios.map((s) {
              final active = selectedScenario == s['key'];
              return ChoiceChip(
                label: Text(
                  s['label']!,
                  style: TextStyle(fontSize: 10, fontWeight: active ? FontWeight.w800 : FontWeight.w600),
                ),
                selected: active,
                selectedColor: const Color(0xFFBAE6FD),
                onSelected: (_) => ref.read(villageProvider.notifier).simulateWeatherScenario(s['key']!),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          // Hourly Forecast Chips
          SizedBox(
            height: 74,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: weather.hourly.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final h = weather.hourly[idx];
                return Container(
                  width: 74,
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: h.spraySafe ? const Color(0xFF86EFAC) : const Color(0xFFFCA5A5),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(h.time, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                      const SizedBox(height: 2),
                      Text('${h.tempC.toInt()}°', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                      Text(
                        h.spraySafe ? 'Safe' : '${h.rainProb}% Rain',
                        style: TextStyle(
                          fontSize: 9,
                          color: h.spraySafe ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showMandiDetailsSheet(BuildContext context, MandiPriceModel p) {
    final isFast = p.weighbridgeStatus == 'FAST_TRACK';
    final statusColor = isFast ? AppColors.success : AppColors.warning;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    p.commodity,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${p.weighbridgeQueueMins}m Weighbridge',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${p.market} • ${p.distanceKm.toInt()} km away • Updated ${p.reportedDate}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Modal Rate', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        Text(
                          '₹${p.modalPrice.toInt()} / ${p.unit}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primaryGreenDark),
                        ),
                        Text(
                          'Min ₹${p.minPrice.toInt()} • Max ₹${p.maxPrice.toInt()}',
                          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Live Arrivals', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        Text(
                          '${p.arrivalsQuintals} Quintals',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                        ),
                        Text(
                          p.mspPrice != null
                              ? 'MSP: ₹${p.mspPrice!.toInt()} • FAQ <=${p.moistureFaqPct.toInt()}%'
                              : 'Active lots: ${p.activeLotsCount}',
                          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (p.bestSellNote.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                p.bestSellNote,
                style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.35),
              ),
            ],
            const SizedBox(height: 16),
            StitchButton(
              text: 'Close Mandi Summary',
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMandiPricesSection(List<MandiPriceModel> prices) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'APMC MANDI RATES (ANDHRA PRADESH)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted,
                letterSpacing: 0.7,
              ),
            ),
            Text(
              'Live Agmarknet',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primaryGreen),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: prices.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, idx) {
              final p = prices[idx];
              final isUp = p.trend == 'up';
              final isDown = p.trend == 'down';

              return GestureDetector(
                onTap: () => _showMandiDetailsSheet(context, p),
                child: Container(
                  width: 185,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    boxShadow: const [
                      BoxShadow(color: Color(0x06000000), blurRadius: 4, offset: Offset(0, 1)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              p.commodity,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Icon(
                            isUp ? Icons.trending_up : (isDown ? Icons.trending_down : Icons.trending_flat),
                            size: 16,
                            color: isUp ? AppColors.success : (isDown ? AppColors.error : AppColors.textMuted),
                          ),
                        ],
                      ),
                      Text(
                        '${p.market} • ${p.distanceKm.toInt()} km',
                        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '₹${p.modalPrice.toInt()} / ${p.unit}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                          ),
                          if (p.priceChange != 0)
                            Text(
                              '${isUp ? '+' : ''}₹${p.priceChange.toInt()}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isUp ? AppColors.success : AppColors.error,
                              ),
                            ),
                        ],
                      ),
                      Text(
                        '${p.arrivalsQuintals > 0 ? '${p.arrivalsQuintals} qtl • ' : ''}${p.weighbridgeQueueMins}m wait',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.primaryGreenDark),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryFilters(String selected) {
    const categories = [
      {'key': 'all', 'label': 'All Notices'},
      {'key': 'panchayat', 'label': '🏛️ Panchayat'},
      {'key': 'agriculture', 'label': '🌾 Agriculture'},
      {'key': 'education', 'label': '🎓 Education'},
      {'key': 'health', 'label': '🏥 Health'},
      {'key': 'emergency', 'label': '🚨 Emergency'},
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: categories.map((cat) {
        final isSelected = selected == cat['key'];

        return ChoiceChip(
          label: Text(
            cat['label']!,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected ? AppColors.primaryGreenDark : AppColors.textSecondary,
            ),
          ),
          selected: isSelected,
          selectedColor: const Color(0xFFDCFCE7),
          backgroundColor: Colors.white,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          side: BorderSide(
            color: isSelected ? AppColors.primaryGreenLight : const Color(0xFFE5E7EB),
          ),
          onSelected: (_) => ref.read(villageProvider.notifier).setCategory(cat['key']!),
        );
      }).toList(),
    );
  }

  Widget _buildBulletinsList(List<VillageUpdateModel> bulletins) {
    if (bulletins.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24.0),
        child: Center(
          child: Text(
            'No notices in this category.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
      );
    }

    return Column(
      children: bulletins.map((b) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: StitchCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _getCategoryColor(b.category).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            b.category.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: _getCategoryColor(b.category),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        if (b.isEmergency) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'URGENT ALERT',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF991B1B),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Row(
                      children: [
                        if (b.deadlineLabel != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '⏰ ${b.deadlineLabel!}',
                              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        const Icon(Icons.verified, size: 14, color: AppColors.primaryGreen),
                        const SizedBox(width: 4),
                        const Text(
                          'Verified',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primaryGreen),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  b.title,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  b.content,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.35),
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: Color(0xFFF3F4F6)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.authorName,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                          ),
                          Text(
                            b.authorRole,
                            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _showAISummarySheet(context, b),
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFF0FDF4),
                        foregroundColor: AppColors.primaryGreenDark,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: Color(0xFFBBF7D0)),
                        ),
                      ),
                      icon: const Icon(Icons.menu_book_rounded, size: 13),
                      label: const Text("Lakshmi's Digest", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Color _getCategoryColor(String cat) {
    switch (cat.toLowerCase()) {
      case 'panchayat':
        return const Color(0xFF1E40AF);
      case 'agriculture':
        return AppColors.primaryGreen;
      case 'education':
        return const Color(0xFF7C3AED);
      case 'health':
        return const Color(0xFF059669);
      case 'emergency':
        return AppColors.emergencyAlert;
      default:
        return AppColors.textSecondary;
    }
  }

  void _showAISummarySheet(BuildContext context, VillageUpdateModel b) {
    String selectedLang = 'te';
    Map<String, dynamic>? loadedSummary;
    bool isLoading = true;
    bool initialized = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          Future<void> fetchLang(String lang) async {
            setModalState(() {
              selectedLang = lang;
              isLoading = true;
            });
            final result = await ref.read(villageProvider.notifier).summarizeBulletin(b, language: lang);
            if (modalCtx.mounted) {
              setModalState(() {
                loadedSummary = result;
                isLoading = false;
              });
            }
          }

          if (!initialized) {
            initialized = true;
            WidgetsBinding.instance.addPostFrameCallback((_) => fetchLang(selectedLang));
          }

          final bullets = (loadedSummary?['key_action_bullets'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              b.actionBullets;
          final docs = (loadedSummary?['required_documents'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const <String>[];

          return Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 13,
                      backgroundImage: AssetImage('assets/images/lakshmi_portrait.png'),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        "Lakshmi's Panchayat Digest",
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                      ),
                    ),
                    if (b.isEmergency)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'REALTIME PUSH ACTIVE',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFF991B1B)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  b.title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: const [
                    {'key': 'te', 'label': 'తెలుగు (Telugu)'},
                    {'key': 'hi', 'label': 'हिन्दी (Hindi)'},
                    {'key': 'en', 'label': 'English'},
                  ].map((item) {
                    final active = selectedLang == item['key'];
                    return ChoiceChip(
                      label: Text(item['label']!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      selected: active,
                      selectedColor: const Color(0xFFDCFCE7),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => fetchLang(item['key']!),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: isLoading
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(10.0),
                            child: CircularProgressIndicator(color: AppColors.primaryGreen, strokeWidth: 2),
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loadedSummary?['localized_summary']?.toString() ?? b.content,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryGreenDark,
                                height: 1.4,
                              ),
                            ),
                            if (bullets.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              const Text(
                                'KEY ACTION STEPS:',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                              ),
                              const SizedBox(height: 4),
                              ...bullets.map(
                                (step) => Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Text('• $step', style: const TextStyle(fontSize: 12, color: AppColors.textPrimary)),
                                ),
                              ),
                            ],
                            if (docs.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: docs
                                    .map(
                                      (d) => Chip(
                                        label: Text('📄 $d', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                                        backgroundColor: Colors.white,
                                        visualDensity: VisualDensity.compact,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: 16),
                StitchButton(
                  text: 'Done Reading Digest',
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showPostNoticeModal(BuildContext context) {
    final titleController = TextEditingController();
    final contentController = TextEditingController();
    String category = 'community';
    bool isEmergency = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Padding(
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
                    'Post Village Notice / Announcement',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),
                  const Text('Category', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: ['panchayat', 'agriculture', 'education', 'health', 'community'].map((c) {
                      final selected = category == c;
                      return ChoiceChip(
                        label: Text('${c[0].toUpperCase()}${c.substring(1)}'),
                        selected: selected,
                        selectedColor: const Color(0xFFDCFCE7),
                        onSelected: (val) {
                          if (val) setModalState(() => category = c);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Notice Title',
                      hintText: 'e.g. Free Cattle Vaccination Camp',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: contentController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Announcement Details',
                      hintText: 'Date, timing, location, and requirements...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mark as Urgent Broadcast', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    value: isEmergency,
                    activeColor: AppColors.emergencyAlert,
                    onChanged: (val) => setModalState(() => isEmergency = val ?? false),
                  ),
                  const SizedBox(height: 14),
                  StitchButton(
                    text: 'Publish Notice to Village',
                    onPressed: () async {
                      final navigator = Navigator.of(ctx);
                      final messenger = ScaffoldMessenger.of(context);
                      if (titleController.text.isEmpty || contentController.text.isEmpty) {
                        messenger.showSnackBar(
                          const SnackBar(content: Text('Please enter both title and details')),
                        );
                        return;
                      }

                      await ref.read(villageProvider.notifier).postBulletin(
                            title: titleController.text,
                            content: contentController.text,
                            category: category,
                            isEmergency: isEmergency,
                          );

                      if (ctx.mounted) {
                        navigator.pop();
                      }
                      if (mounted) {
                        messenger.showSnackBar(
                          const SnackBar(content: Text('Village notice published successfully!')),
                        );
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

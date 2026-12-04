import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/features/story_guide/raju_lakshmi_widgets.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/providers/education_provider.dart';
import 'package:villagenova/providers/farm_provider.dart';
import 'package:villagenova/providers/home_provider.dart';
import 'package:villagenova/providers/livestock_provider.dart';
import 'package:villagenova/providers/offline_sync_provider.dart';
import 'package:villagenova/widgets/depth_3d_widgets.dart';
import 'package:villagenova/widgets/stitch_button.dart';

/// Launches the Week 21 Tactile 3D Offline-First Outbox & Batch Sync Studio.
/// Allows rural residents to log farm activities, dairy milk yields, or study milestones
/// with zero internet signal and flush them idempotently via POST /v1/sync/batch.
Future<void> showOfflineSyncStudio(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _OfflineSyncStudioSheet(),
  );
}

class _OfflineSyncStudioSheet extends ConsumerWidget {
  const _OfflineSyncStudioSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(offlineSyncProvider);
    final notifier = ref.read(offlineSyncProvider.notifier);
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: AppColors.secondaryGold, width: 2.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x452A180C),
            blurRadius: 28,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle + Title
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 12, 8),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: AppColors.warmLip,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Tactile3DIconTile(
                      icon: syncState.isOfflineMode
                          ? Icons.cloud_off_rounded
                          : Icons.cloud_done_rounded,
                      size: 36,
                      iconSize: 19,
                      gradientColors: syncState.isOfflineMode
                          ? const [Color(0xFFE06E3F), Color(0xFFB5441E)]
                          : const [Color(0xFF288250), Color(0xFF144B2D)],
                      lipColor: syncState.isOfflineMode
                          ? const Color(0xFF7D290D)
                          : const Color(0xFF0B301B),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Offline-First Sync Outbox',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Work in zero-signal fields • Sync safely with zero duplicates',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 22),
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ],
            ),
          ),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Raju Offline Companion Note + Field Mode Switch
                  Depth3DCard(
                    padding: const EdgeInsets.all(14),
                    gradient: syncState.isOfflineMode
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFFF5EC), Color(0xFFFBE6D6)],
                          )
                        : const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFEEF7F2), Color(0xFFDCEEE4)],
                          ),
                    borderColor: syncState.isOfflineMode
                        ? const Color(0xFFE7B69B)
                        : const Color(0xFFA2D2B6),
                    lipColor: syncState.isOfflineMode
                        ? const Color(0xFFC98A68)
                        : const Color(0xFF79B492),
                    lipDepth: 4,
                    enableHoverTilt: false,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const AnimatedCharacterAvatar(
                              character: StorySpeaker.raju,
                              height: 76,
                              isSpeaking: true,
                              lang: 'en',
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    syncState.isOfflineMode
                                        ? 'Offline Field Mode ON'
                                        : 'Online • Connected to VillageNova',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: syncState.isOfflineMode
                                          ? AppColors.terracottaDark
                                          : AppColors.primaryGreenDark,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    syncState.isOfflineMode
                                        ? 'Log farm tasks, milk & study milestones safely on device — zero signal needed!'
                                        : 'All queued field records sync cleanly in one batch with idempotency protection.',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.warmBorder),
                          ),
                          child: SwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            activeColor: AppColors.terracotta,
                            title: const Text(
                              'Simulate Offline Field Mode',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            subtitle: const Text(
                              'Queue entries locally before batch upload',
                              style: TextStyle(fontSize: 11),
                            ),
                            value: syncState.isOfflineMode,
                            onChanged: (val) => notifier.setOfflineMode(val),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 2. Quick Offline Field Actions (Queue straight into persistent outbox)
                  const Text(
                    'QUICK FIELD QUEUE (SAVES LOCALLY):',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textMuted,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _quickQueueTile(
                          icon: Icons.agriculture_rounded,
                          label: '+ Farm Log',
                          grad: const [Color(0xFF288250), Color(0xFF155331)],
                          lip: const Color(0xFF0D3820),
                          onTap: () => notifier.enqueueMutation(
                            mutationType: 'farm_activity',
                            displayTitle: 'Soil Moisture Field Check (₹0)',
                            payload: {
                              'activity_type': 'irrigation',
                              'description': 'Offline field moisture check',
                              'cost_incurred': 0.0,
                              'crop_name': 'Soybean',
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _quickQueueTile(
                          icon: Icons.local_drink_rounded,
                          label: '+ 4.5L Milk',
                          grad: const [Color(0xFFF3B43A), Color(0xFFC97B12)],
                          lip: const Color(0xFF8C5108),
                          onTap: () => notifier.enqueueMutation(
                            mutationType: 'milk_log',
                            displayTitle: 'Lakshmi Morning 4.5L Milk (7.2% Fat)',
                            payload: {
                              'milk_liters': 4.5,
                              'fat_percentage': 7.2,
                              'milking_session': 'morning',
                              'notes': 'Logged offline at dairy shed',
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _quickQueueTile(
                          icon: Icons.school_rounded,
                          label: '+ Study Goal',
                          grad: const [Color(0xFFE06E3F), Color(0xFFB5441E)],
                          lip: const Color(0xFF7D290D),
                          onTap: () => notifier.enqueueMutation(
                            mutationType: 'milestone_toggle',
                            displayTitle: 'Toggle MeeSeva Cert Milestone',
                            payload: {
                              'milestone_id': 'ms_income_cert',
                            },
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Status Banner
                  if (syncState.statusMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7E5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE7CC93)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: AppColors.secondaryGold,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              syncState.statusMessage!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // 3. Pending Outbox Queue Card
                  Depth3DCard(
                    padding: const EdgeInsets.all(14),
                    borderRadius: 18,
                    lipDepth: 3.5,
                    enableHoverTilt: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'PENDING OUTBOX QUEUE',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textMuted,
                                letterSpacing: 0.6,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: syncState.pendingCount > 0
                                    ? const Color(0xFFFFF4E5)
                                    : const Color(0xFFE9F6EE),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${syncState.pendingCount} Queued',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: syncState.pendingCount > 0
                                      ? AppColors.terracottaDark
                                      : AppColors.primaryGreenDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (syncState.pendingQueue.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'No pending offline actions. Turn on Offline Field Mode or tap a quick action above to test batch syncing!',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          )
                        else
                          ...syncState.pendingQueue.map(
                            (item) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFAF2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFE7CC93),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.schedule_rounded,
                                    size: 16,
                                    color: AppColors.terracotta,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.displayTitle,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          '${item.mutationType} • ID: ${item.clientMutationId}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 10),
                        StitchButton(
                          text: syncState.pendingCount > 0
                              ? 'Sync ${syncState.pendingCount} Record(s) Now →'
                              : 'All Records Synced ✓',
                          icon: Icons.sync_rounded,
                          isLoading: syncState.isSyncing,
                          height: 46,
                          onPressed: () async {
                            final summary = await notifier.syncNow();
                            if (summary != null) {
                              ref.read(homeProvider.notifier).fetchHomeDashboard();
                              ref.read(farmProvider.notifier).fetchMyFarm();
                              ref
                                  .read(livestockProvider.notifier)
                                  .fetchLivestockDashboard();
                              ref
                                  .read(educationProvider.notifier)
                                  .fetchEducationDashboard();
                            }
                          },
                        ),
                      ],
                    ),
                  ),

                  // 4. Synced Ledger History
                  if (syncState.syncedHistory.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'RECENTLY SYNCED LEDGER (IDEMPOTENCY PROTECTED):',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textMuted,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...syncState.syncedHistory.take(5).map(
                          (item) => Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3FAF5),
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFFB3DFC2)),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 16,
                                  color: AppColors.primaryGreen,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.displayTitle,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  item.status == 'duplicate_skipped'
                                      ? 'Deduped'
                                      : 'Synced ✓',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryGreenDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickQueueTile({
    required IconData icon,
    required String label,
    required List<Color> grad,
    required Color lip,
    required VoidCallback onTap,
  }) {
    return Depth3DCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      borderRadius: 16,
      lipDepth: 3,
      child: Column(
        children: [
          Tactile3DIconTile(
            icon: icon,
            size: 34,
            iconSize: 18,
            gradientColors: grad,
            lipColor: lip,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

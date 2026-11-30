import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/widgets/stitch_card.dart';
import 'package:villagenova/widgets/voice_mic_fab.dart';
import 'package:villagenova/providers/home_provider.dart';
import 'package:villagenova/models/resident_model.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final Future<void> Function() onOpenAskAI;
  final Future<void> Function() onOpenMySpace;
  final Future<void> Function()? onOpenLivestock;
  final Future<void> Function() onOpenVillage;
  final Future<void> Function() onOpenSchemes;
  final Future<void> Function() onOpenNotifications;

  const HomeScreen({
    super.key,
    required this.onOpenAskAI,
    required this.onOpenMySpace,
    this.onOpenLivestock,
    required this.onOpenVillage,
    required this.onOpenSchemes,
    required this.onOpenNotifications,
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

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeProvider);
    final dashboard = homeState.dashboard;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header Greeting & Location
              _buildGreetingHeader(dashboard),
              const SizedBox(height: 20),

              // 2. Weather Advisory Card
              _buildWeatherCard(dashboard),
              const SizedBox(height: 16),

              // 3. Today's Actions Card (Central Action Hub)
              _buildTodayActionsCard(dashboard),
              const SizedBox(height: 16),

              // 4. Progress Dashboard Card (RE-SHAPE inspired)
              _buildProgressCard(dashboard),
              const SizedBox(height: 16),

              // 5. Quick Activity Buttons
              _buildQuickActionButtons(),
              const SizedBox(height: 16),

              // 5b. Week 18: My Livestock & Dairy Summary Card
              _buildLivestockSummaryCard(dashboard),
              const SizedBox(height: 16),

              // 6. Community & Schemes Row
              _buildCommunityAndSchemeCards(),
              const SizedBox(height: 80), // spacing for FAB
            ],
          ),
        ),
      ),

      // Persistent "Ask VillageNova" Voice Button
      floatingActionButton: VoiceMicFAB(
        onTap: widget.onOpenAskAI,
      ),

      // Standard Bottom Navigation Bar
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
            selectedIcon: Icon(Icons.home, color: AppColors.primaryGreen),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.agriculture_outlined),
            selectedIcon: Icon(Icons.agriculture, color: AppColors.primaryGreen),
            label: 'My Space',
          ),
          NavigationDestination(
            icon: Icon(Icons.holiday_village_outlined),
            selectedIcon: Icon(Icons.holiday_village, color: AppColors.primaryGreen),
            label: 'Village',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_outlined),
            selectedIcon: Icon(Icons.account_balance, color: AppColors.primaryGreen),
            label: 'Schemes',
          ),
        ],
      ),
    );
  }

  Widget _buildGreetingHeader(HomeDashboardModel? dashboard) {
    final unreadCount = dashboard?.unreadNotificationsCount ?? 0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dashboard?.greeting ?? 'Good morning, Ravi 👋',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 16, color: AppColors.primaryGreen),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      dashboard?.locationLabel ?? 'Ananthagiri • Vikarabad',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Week 17 Notification Bell & Voice Alerts Launcher
            GestureDetector(
              onTap: () async {
                await widget.onOpenNotifications();
                if (mounted) {
                  ref.read(homeProvider.notifier).fetchHomeDashboard();
                }
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Icon(
                      Icons.notifications_none,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626),
                          borderRadius: BorderRadius.circular(10),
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
            const SizedBox(width: 8),
            // AI Quick Launcher Badge
            GestureDetector(
              onTap: widget.onOpenAskAI,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primaryGreenLight),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome, size: 15, color: AppColors.primaryGreen),
                    SizedBox(width: 5),
                    Text(
                      'Ask AI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryGreenDark,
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

  Widget _buildWeatherCard(HomeDashboardModel? dashboard) {
    return StitchCard(
      backgroundColor: const Color(0xFFF0F7FF),
      borderColor: const Color(0xFFBAE6FD),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.cloudy_snowing, color: Color(0xFF0284C7), size: 32),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dashboard?.weatherHeadline ?? 'Rain Expected Today (6:00 PM)',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0369A1),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dashboard?.weatherAdvisory ?? '14 mm forecast • Avoid irrigation this evening',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF075985),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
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
                children: ['irrigation', 'scouting', 'fertilizer', 'spray', 'weeding'].map((t) {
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
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: costController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Cost Incurred (₹)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    final nav = Navigator.of(ctx);
                    final messenger = ScaffoldMessenger.of(context);
                    final cost = double.tryParse(costController.text) ?? 0.0;
                    await ref.read(homeProvider.notifier).logActionAsActivity(
                          taskId: action.id,
                          activityType: activityType,
                          description: descController.text.trim().isEmpty
                              ? action.title
                              : descController.text.trim(),
                          cost: cost,
                        );
                    if (ctx.mounted) nav.pop();
                    if (mounted) {
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Logged to My Farm & updated weekly progress!')),
                      );
                    }
                  },
                  child: const Text('Save & Complete Task', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "TODAY'S ACTIONS",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                'Personalized for $cropLabel',
                style: const TextStyle(fontSize: 12, color: AppColors.primaryGreen, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...actions.map((action) {
            final isDone = action.completed;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: isDone ? const Color(0xFFF9FAFB) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                leading: Checkbox(
                  value: isDone,
                  activeColor: AppColors.primaryGreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                  onChanged: (_) => ref.read(homeProvider.notifier).toggleAction(action.id),
                ),
                title: Text(
                  action.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                    color: isDone ? AppColors.textMuted : AppColors.textPrimary,
                  ),
                ),
                trailing: isDone
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Done ✓',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primaryGreenDark),
                        ),
                      )
                    : TextButton.icon(
                        onPressed: () => _showLogFromActionSheet(action),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFF0FDF4),
                          foregroundColor: AppColors.primaryGreenDark,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: const BorderSide(color: Color(0xFFBBF7D0)),
                          ),
                        ),
                        icon: const Icon(Icons.add_task, size: 14),
                        label: const Text('Log', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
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
    final progressVal = totalCount > 0 ? (completedCount / totalCount).clamp(0.0, 1.0) : 0.0;

    return StitchCard(
      backgroundColor: const Color(0xFFFAF5FF),
      borderColor: const Color(0xFFE9D5FF),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'THIS WEEK PROGRESS',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF7E22CE),
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '$percentage%',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF7E22CE),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progressVal,
              minHeight: 10,
              backgroundColor: const Color(0xFFF3E8FF),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF9333EA)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$completedCount of $totalCount planned activities logged this week',
            style: const TextStyle(fontSize: 13, color: Color(0xFF6B21A8), fontWeight: FontWeight.w500),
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
            icon: Icons.edit_calendar_outlined,
            label: '+ Log Activity',
            onTap: widget.onOpenMySpace,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildQuickActionButton(
            icon: Icons.camera_alt_outlined,
            label: '📷 Crop Photo',
            onTap: widget.onOpenMySpace,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildQuickActionButton(
            icon: Icons.currency_rupee,
            label: '💰 Add Expense',
            onTap: widget.onOpenMySpace,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: AppColors.primaryGreen),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLivestockSummaryCard(HomeDashboardModel? dashboard) {
    final herdCount = dashboard?.livestockCount ?? 2;
    final todayMilk = dashboard?.todayMilkLiters ?? 8.6;
    final dueVaccines = dashboard?.dueVaccinationsCount ?? 2;

    return StitchCard(
      backgroundColor: const Color(0xFFFFFBEB),
      borderColor: const Color(0xFFFDE68A),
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
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('🐃', style: TextStyle(fontSize: 24)),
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
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF78350F),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$herdCount animals • ${todayMilk.toStringAsFixed(1)} L milk today',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF92400E),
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
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB91C1C),
                ),
              ),
            ),
          ],
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, color: Color(0xFF92400E), size: 22),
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
          child: StitchCard(
            onTap: widget.onOpenVillage,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.campaign_outlined, color: AppColors.warning, size: 28),
                const SizedBox(height: 8),
                const Text('My Village', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('$updatesCnt verified updates', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StitchCard(
            onTap: () async {
              await widget.onOpenSchemes();
              if (mounted) {
                ref.read(homeProvider.notifier).fetchHomeDashboard();
              }
            },
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.stars_outlined, color: AppColors.primaryGreen, size: 28),
                const SizedBox(height: 8),
                const Text('Schemes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('$schemesCnt matched • $trackedCnt tracked', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

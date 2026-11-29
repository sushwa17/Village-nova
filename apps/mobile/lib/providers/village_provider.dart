import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/models/village_feed_model.dart';
import 'package:villagenova/core/network/api_client.dart';
import 'package:villagenova/providers/auth_provider.dart';

enum VillageStatus { initial, loading, loaded, error }

class VillageState {
  final VillageStatus status;
  final VillageFeedModel? feed;
  final String selectedCategory; // 'all', 'panchayat', 'agriculture', 'health', 'emergency'
  final String selectedScenario; // 'default', 'clear_morning', 'high_wind', 'dry_spell'
  final bool isPostingNotice;
  final String? errorMessage;

  const VillageState({
    this.status = VillageStatus.initial,
    this.feed,
    this.selectedCategory = 'all',
    this.selectedScenario = 'default',
    this.isPostingNotice = false,
    this.errorMessage,
  });

  VillageState copyWith({
    VillageStatus? status,
    VillageFeedModel? feed,
    String? selectedCategory,
    String? selectedScenario,
    bool? isPostingNotice,
    String? errorMessage,
  }) {
    return VillageState(
      status: status ?? this.status,
      feed: feed ?? this.feed,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedScenario: selectedScenario ?? this.selectedScenario,
      isPostingNotice: isPostingNotice ?? this.isPostingNotice,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  List<VillageUpdateModel> get filteredBulletins {
    if (feed == null) return [];
    if (selectedCategory == 'all') return feed!.bulletins;
    if (selectedCategory == 'emergency') {
      return feed!.bulletins.where((b) => b.isEmergency).toList();
    }
    return feed!.bulletins
        .where((b) => b.category.toLowerCase() == selectedCategory.toLowerCase())
        .toList();
  }
}

class VillageNotifier extends StateNotifier<VillageState> {
  final ApiClient apiClient;

  VillageNotifier(this.apiClient) : super(const VillageState()) {
    fetchVillageFeed();
  }

  void setCategory(String category) {
    state = state.copyWith(selectedCategory: category);
  }

  Future<void> fetchVillageFeed({String villageId = '3fa85f64-5717-4562-b3fc-2c963f66afa6'}) async {
    state = state.copyWith(status: VillageStatus.loading);
    try {
      final response = await apiClient.dio.get('/villages/$villageId/feed');
      if (response.statusCode == 200 && response.data['data'] != null) {
        final model = VillageFeedModel.fromJson(response.data['data'] as Map<String, dynamic>);
        state = state.copyWith(status: VillageStatus.loaded, feed: model);
        return;
      }
    } catch (_) {
      // Offline fallback
    }
    _setFallbackFeed();
  }

  Future<void> simulateWeatherScenario(
    String scenario, {
    String villageId = '3fa85f64-5717-4562-b3fc-2c963f66afa6',
  }) async {
    state = state.copyWith(selectedScenario: scenario);
    try {
      final response = await apiClient.dio.get(
        '/villages/$villageId/weather',
        queryParameters: {'scenario': scenario},
      );
      if (response.statusCode == 200 && response.data['data'] != null && state.feed != null) {
        final weatherModel = VillageWeatherModel.fromJson(response.data['data'] as Map<String, dynamic>);
        final updatedFeed = VillageFeedModel(
          villageId: state.feed!.villageId,
          villageName: state.feed!.villageName,
          mandal: state.feed!.mandal,
          district: state.feed!.district,
          activeAlertsCount: state.feed!.activeAlertsCount,
          weather: weatherModel,
          mandiPrices: state.feed!.mandiPrices,
          bulletins: state.feed!.bulletins,
        );
        state = state.copyWith(feed: updatedFeed);
        return;
      }
    } catch (_) {
      // Offline simulated fallback
    }

    if (state.feed != null) {
      final localWeather = _offlineWeatherForScenario(scenario, state.feed!.villageName);
      final updatedFeed = VillageFeedModel(
        villageId: state.feed!.villageId,
        villageName: state.feed!.villageName,
        mandal: state.feed!.mandal,
        district: state.feed!.district,
        activeAlertsCount: state.feed!.activeAlertsCount,
        weather: localWeather,
        mandiPrices: state.feed!.mandiPrices,
        bulletins: state.feed!.bulletins,
      );
      state = state.copyWith(feed: updatedFeed);
    }
  }

  Future<bool> postBulletin({
    required String title,
    required String content,
    required String category,
    bool isEmergency = false,
    String villageId = '3fa85f64-5717-4562-b3fc-2c963f66afa6',
  }) async {
    state = state.copyWith(isPostingNotice: true);
    try {
      await apiClient.dio.post(
        '/villages/$villageId/bulletins',
        data: {
          'title': title,
          'content': content,
          'category': category,
          'is_emergency': isEmergency,
          'author_name': 'Ravi (Resident Contributor)',
          'author_role': 'Farmer / Resident',
        },
      );
    } catch (_) {
      // Offline optimistic insert keeps bulletin visible locally
    }

    if (state.feed != null) {
      final newBulletin = VillageUpdateModel(
        id: 'bul_${DateTime.now().millisecondsSinceEpoch}',
        villageId: villageId,
        title: title,
        content: content,
        category: category,
        isEmergency: isEmergency,
        isVerified: true,
        authorName: 'Ravi (Resident Contributor)',
        authorRole: 'Verified Citizen',
        createdAt: DateTime.now().toIso8601String(),
      );

      final updatedBulletins = [newBulletin, ...state.feed!.bulletins];
      final alertsCount = updatedBulletins.where((b) => b.isEmergency).length;

      final updatedFeed = VillageFeedModel(
        villageId: state.feed!.villageId,
        villageName: state.feed!.villageName,
        mandal: state.feed!.mandal,
        district: state.feed!.district,
        activeAlertsCount: alertsCount,
        weather: state.feed!.weather,
        mandiPrices: state.feed!.mandiPrices,
        bulletins: updatedBulletins,
      );

      state = state.copyWith(feed: updatedFeed, isPostingNotice: false);
      return true;
    }

    state = state.copyWith(isPostingNotice: false);
    return true;
  }

  VillageWeatherModel _offlineWeatherForScenario(String scenario, String villageName) {
    if (scenario == 'clear_morning') {
      return VillageWeatherModel(
        villageName: villageName,
        tempC: 27.5,
        condition: 'Clear & Calm Morning',
        humidityPct: 64,
        windSpeedKmh: 8.2,
        rainProbPct: 10,
        rainfallMm: 0.0,
        sprayRiskLevel: 'SAFE',
        sprayAction: 'SPRAY_ALLOWED',
        bestSprayWindow: 'Safe Today (7:00 AM - 3:00 PM)',
        irrigationAction: 'NORMAL_MONITORING',
        advisory: 'Optimal calm weather (8.2 km/h wind, 10% rain risk). Safe window for foliar spraying until 3:00 PM.',
        hourly: const [
          WeatherHourModel(time: '7:00 AM', tempC: 24.0, rainProb: 5, condition: 'Clear', icon: 'sunny', spraySafe: true),
          WeatherHourModel(time: '9:00 AM', tempC: 27.5, rainProb: 10, condition: 'Calm', icon: 'sunny', spraySafe: true),
          WeatherHourModel(time: '11:00 AM', tempC: 30.0, rainProb: 10, condition: 'Sunny', icon: 'partly_cloudy', spraySafe: true),
          WeatherHourModel(time: '1:00 PM', tempC: 31.5, rainProb: 15, condition: 'Partly Cloudy', icon: 'partly_cloudy', spraySafe: true),
          WeatherHourModel(time: '3:00 PM', tempC: 31.0, rainProb: 15, condition: 'Clouds', icon: 'cloudy', spraySafe: true),
        ],
      );
    } else if (scenario == 'high_wind') {
      return VillageWeatherModel(
        villageName: villageName,
        tempC: 32.0,
        condition: 'Gusty Crosswinds',
        humidityPct: 58,
        windSpeedKmh: 22.5,
        rainProbPct: 15,
        rainfallMm: 0.0,
        sprayRiskLevel: 'HIGH_RISK',
        sprayAction: 'HOLD_SPRAY',
        bestSprayWindow: 'Tomorrow Dawn 5:45 AM - 8:30 AM',
        irrigationAction: 'NORMAL_MONITORING',
        advisory: 'High wind drift alert (22.5 km/h). Hold spraying to avoid off-target spray drift.',
        hourly: const [
          WeatherHourModel(time: '2:00 PM', tempC: 32.0, rainProb: 15, condition: 'Windy', icon: 'cloudy', windSpeedKmh: 22.5, spraySafe: false),
          WeatherHourModel(time: '4:00 PM', tempC: 31.0, rainProb: 15, condition: 'Gusty', icon: 'cloudy', windSpeedKmh: 24.0, spraySafe: false),
          WeatherHourModel(time: '6:00 PM', tempC: 28.5, rainProb: 10, condition: 'Breezy', icon: 'partly_cloudy', windSpeedKmh: 17.5, spraySafe: false),
          WeatherHourModel(time: '8:00 PM', tempC: 26.0, rainProb: 10, condition: 'Calm', icon: 'sunny', windSpeedKmh: 11.0, spraySafe: true),
          WeatherHourModel(time: '6:00 AM', tempC: 23.5, rainProb: 5, condition: 'Calm Dawn', icon: 'sunny', windSpeedKmh: 7.5, spraySafe: true),
        ],
      );
    } else if (scenario == 'dry_spell') {
      return VillageWeatherModel(
        villageName: villageName,
        tempC: 35.2,
        condition: 'Hot & Dry Spell',
        humidityPct: 42,
        windSpeedKmh: 11.0,
        rainProbPct: 5,
        rainfallMm: 0.0,
        sprayRiskLevel: 'SAFE',
        sprayAction: 'SPRAY_ALLOWED',
        bestSprayWindow: 'Early Morning 6:00 AM - 9:00 AM',
        irrigationAction: 'LIGHT_PROTECTIVE_IRRIGATION',
        advisory: 'Dry spell conditions (0mm rain). Schedule protective irrigation for sensitive flowering/pod stages.',
        hourly: const [
          WeatherHourModel(time: '2:00 PM', tempC: 35.2, rainProb: 5, condition: 'Hot Sun', icon: 'sunny', spraySafe: true),
          WeatherHourModel(time: '4:00 PM', tempC: 34.0, rainProb: 5, condition: 'Warm', icon: 'sunny', spraySafe: true),
          WeatherHourModel(time: '6:00 PM', tempC: 30.5, rainProb: 10, condition: 'Clear', icon: 'partly_cloudy', spraySafe: true),
          WeatherHourModel(time: '8:00 PM', tempC: 28.0, rainProb: 5, condition: 'Clear', icon: 'sunny', spraySafe: true),
          WeatherHourModel(time: '6:00 AM', tempC: 24.5, rainProb: 5, condition: 'Cool Dawn', icon: 'sunny', spraySafe: true),
        ],
      );
    }

    return VillageWeatherModel(
      villageName: villageName,
      tempC: 29.4,
      condition: 'Scattered Rain & Thunderstorms',
      humidityPct: 82,
      windSpeedKmh: 14.5,
      rainProbPct: 85,
      rainfallMm: 14.0,
      expectedRainTime: '6:00 PM today',
      sprayRiskLevel: 'HIGH_RISK',
      sprayAction: 'HOLD_SPRAY',
      bestSprayWindow: 'Tomorrow 6:00 AM - 10:00 AM (Post-Rain Dry Window)',
      irrigationAction: 'HOLD_IRRIGATION',
      advisory: 'Heavy rain (14mm) expected around 6:00 PM. Conclude pesticide spray and field hoeing by 4:30 PM. Keep drainage channels unobstructed.',
      hourly: const [
        WeatherHourModel(time: '2:00 PM', tempC: 31.0, rainProb: 20, condition: 'Partly Cloudy', icon: 'partly_cloudy', spraySafe: true),
        WeatherHourModel(time: '4:00 PM', tempC: 29.5, rainProb: 45, condition: 'Overcast Clouds', icon: 'cloudy', spraySafe: false),
        WeatherHourModel(time: '6:00 PM', tempC: 26.0, rainProb: 90, condition: 'Thunderstorm', icon: 'thunderstorm', rainfallMm: 10.5, windSpeedKmh: 21.0, spraySafe: false),
        WeatherHourModel(time: '8:00 PM', tempC: 24.5, rainProb: 70, condition: 'Showers', icon: 'rain', rainfallMm: 3.0, spraySafe: false),
        WeatherHourModel(time: '10:00 PM', tempC: 24.0, rainProb: 30, condition: 'Cloudy', icon: 'cloudy', spraySafe: true),
      ],
    );
  }

  void _setFallbackFeed() {
    final weather = _offlineWeatherForScenario('default', 'Ananthagiri');

    const mandi = [
      MandiPriceModel(
        commodity: 'Soybean (JS-335 / Yellow)',
        market: 'Vikarabad APMC',
        modalPrice: 4850.0,
        minPrice: 4620.0,
        maxPrice: 4980.0,
        unit: 'Quintal',
        priceChange: 70.0,
        trend: 'up',
        reportedDate: 'Today',
        arrivalsQuintals: 2400,
        mspPrice: 4892.0,
        distanceKm: 14.0,
        weighbridgeQueueMins: 20,
        weighbridgeStatus: 'FAST_TRACK',
        activeLotsCount: 48,
        moistureFaqPct: 10.0,
        bestSellNote: 'Top net return nearby with 20-min weighbridge slot; FAQ moisture <= 10%.',
      ),
      MandiPriceModel(
        commodity: 'Cotton (Medium Staple)',
        market: 'Tandur APMC',
        modalPrice: 7200.0,
        minPrice: 6900.0,
        maxPrice: 7450.0,
        unit: 'Quintal',
        priceChange: 120.0,
        trend: 'up',
        reportedDate: 'Today',
        arrivalsQuintals: 1800,
        mspPrice: 7121.0,
        distanceKm: 38.0,
        weighbridgeQueueMins: 28,
        weighbridgeStatus: 'MODERATE',
        activeLotsCount: 36,
        moistureFaqPct: 8.0,
        bestSellNote: 'Trading above MSP (₹7,121/qtl) with strong ginning mill procurement.',
      ),
      MandiPriceModel(
        commodity: 'Red Gram / Tur (Desi)',
        market: 'Vikarabad APMC',
        modalPrice: 6900.0,
        minPrice: 6650.0,
        maxPrice: 7150.0,
        unit: 'Quintal',
        priceChange: -40.0,
        trend: 'down',
        reportedDate: 'Today',
        arrivalsQuintals: 950,
        mspPrice: 7550.0,
        distanceKm: 14.0,
        weighbridgeQueueMins: 15,
        weighbridgeStatus: 'FAST_TRACK',
        activeLotsCount: 19,
        moistureFaqPct: 12.0,
        bestSellNote: 'Open rate below MSP (₹7,550/qtl); check NAFED slot before selling.',
      ),
      MandiPriceModel(
        commodity: 'Maize (Hybrid Yellow)',
        market: 'Sadasivpet APMC',
        modalPrice: 2150.0,
        minPrice: 2050.0,
        maxPrice: 2220.0,
        unit: 'Quintal',
        priceChange: 0.0,
        trend: 'stable',
        reportedDate: 'Today',
        arrivalsQuintals: 1500,
        mspPrice: 2225.0,
        distanceKm: 42.0,
        weighbridgeQueueMins: 22,
        weighbridgeStatus: 'FAST_TRACK',
        activeLotsCount: 29,
        moistureFaqPct: 14.0,
        bestSellNote: 'Poultry feed mill buyers active; keep moisture <= 14%.',
      ),
    ];

    final bulletins = [
      VillageUpdateModel(
        id: 'bul_001',
        villageId: '3fa85f64-5717-4562-b3fc-2c963f66afa6',
        title: '⚡ 3-Phase Agricultural Power Schedule Changed',
        content: 'Due to grid maintenance, 3-phase power for borewells will run from 4:00 AM to 11:00 AM and 7:00 PM to 10:00 PM starting Tuesday.',
        category: 'panchayat',
        isEmergency: true,
        isVerified: true,
        authorName: 'TSSPDCL Vikarabad & Gram Panchayat',
        authorRole: 'Assistant Engineer / Panchayat Admin',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
      ),
      VillageUpdateModel(
        id: 'bul_002',
        villageId: '3fa85f64-5717-4562-b3fc-2c963f66afa6',
        title: '🌾 Subsidized Gypsum & Bio-fertilizer Distribution',
        content: 'Rythu Bharosa Kendra (RBK) Ananthagiri has received 200 bags of agricultural gypsum and Trichoderma. Bring Pattadar Passbook before Friday 5 PM.',
        category: 'agriculture',
        isEmergency: false,
        isVerified: true,
        authorName: 'Agriculture Extension Officer (AEO)',
        authorRole: 'Department of Agriculture',
        createdAt: DateTime.now().subtract(const Duration(hours: 8)).toIso8601String(),
      ),
      VillageUpdateModel(
        id: 'bul_003',
        villageId: '3fa85f64-5717-4562-b3fc-2c963f66afa6',
        title: '🏥 Free Monsoon Health & Eye Checkup Camp',
        content: 'Primary Health Centre (PHC) Ananthagiri is organizing a free health screening camp at Zilla Parishad High School ground this Saturday 9 AM.',
        category: 'health',
        isEmergency: false,
        isVerified: true,
        authorName: 'Dr. Sunitha Reddy',
        authorRole: 'Medical Officer, PHC Ananthagiri',
        createdAt: DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      ),
    ];

    final fallback = VillageFeedModel(
      villageId: '3fa85f64-5717-4562-b3fc-2c963f66afa6',
      villageName: 'Ananthagiri',
      mandal: 'Vikarabad',
      district: 'Vikarabad',
      activeAlertsCount: 1,
      weather: weather,
      mandiPrices: mandi,
      bulletins: bulletins,
    );

    state = state.copyWith(status: VillageStatus.loaded, feed: fallback);
  }
}

final villageProvider = StateNotifierProvider<VillageNotifier, VillageState>((ref) {
  final client = ref.watch(apiClientProvider);
  return VillageNotifier(client);
});

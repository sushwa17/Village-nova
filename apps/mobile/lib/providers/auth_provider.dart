import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:villagenova/core/network/api_client.dart';
import 'package:villagenova/models/resident_model.dart';

enum AuthStatus { unauthenticated, loading, authenticated, error }

class AuthState {
  final AuthStatus status;
  final ResidentProfileModel? resident;
  final String? accessToken;
  final String? errorMessage;
  final String? phoneNumber;
  final String preferredLanguage;
  final bool isNewAccount;

  const AuthState({
    this.status = AuthStatus.unauthenticated,
    this.resident,
    this.accessToken,
    this.errorMessage,
    this.phoneNumber,
    this.preferredLanguage = 'en',
    this.isNewAccount = false,
  });

  AuthState copyWith({
    AuthStatus? status,
    ResidentProfileModel? resident,
    String? accessToken,
    String? errorMessage,
    bool clearError = false,
    String? phoneNumber,
    String? preferredLanguage,
    bool? isNewAccount,
  }) {
    return AuthState(
      status: status ?? this.status,
      resident: resident ?? this.resident,
      accessToken: accessToken ?? this.accessToken,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      phoneNumber: phoneNumber ?? this.phoneNumber,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      isNewAccount: isNewAccount ?? this.isNewAccount,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiClient apiClient;

  static const String _kTokenKey = 'vn_member_access_token';
  static const String _kProfileKey = 'vn_member_profile_json';
  static const String _kLangKey = 'vn_preferred_language';

  AuthNotifier(this.apiClient) : super(const AuthState()) {
    _restoreSavedSession();
  }

  Future<void> _restoreSavedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString(_kLangKey) ?? 'en';
      final savedToken = prefs.getString(_kTokenKey);
      final savedProfileRaw = prefs.getString(_kProfileKey);
      if (savedToken != null && savedToken.isNotEmpty && savedProfileRaw != null) {
        final decoded = jsonDecode(savedProfileRaw) as Map<String, dynamic>;
        final profile = ResidentProfileModel.fromJson(decoded);
        apiClient.setAuthSession(accessToken: savedToken, userId: profile.id);
        state = state.copyWith(
          status: AuthStatus.authenticated,
          resident: profile,
          accessToken: savedToken,
          phoneNumber: profile.phoneNumber,
          preferredLanguage: profile.preferredLanguage,
        );
      } else {
        state = state.copyWith(preferredLanguage: savedLang);
      }
    } catch (_) {
      // Ignore storage failures in restricted browsers
    }
  }

  Future<void> _persistSession(String token, ResidentProfileModel profile) async {
    apiClient.setAuthSession(accessToken: token, userId: profile.id);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kTokenKey, token);
      await prefs.setString(_kProfileKey, jsonEncode(profile.toJson()));
      await prefs.setString(_kLangKey, profile.preferredLanguage);
    } catch (_) {}
  }

  Future<void> setPreferredLanguage(String code) async {
    state = state.copyWith(preferredLanguage: code);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLangKey, code);
    } catch (_) {}
  }

  String _extractError(Object e, String fallback) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['detail'] != null) {
        return data['detail'].toString();
      }
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
    }
    return fallback;
  }

  Future<bool> registerAccount({
    required String fullName,
    required String phoneNumber,
    String? email,
    required String password,
    required String district,
    required String villageName,
    String? mandal,
    double? latitude,
    double? longitude,
    String preferredLanguage = 'en',
    List<String> roles = const ['farmer'],
    String primaryCrop = 'Paddy',
    double landAcres = 2.5,
    String? soilType,
    String waterSource = 'borewell',
  }) async {
    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    try {
      final resp = await apiClient.dio.post(
        '/auth/register',
        data: {
          'full_name': fullName.trim(),
          'phone_number': phoneNumber.trim(),
          if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
          'password': password,
          'district': district,
          'village_name': villageName,
          if (mandal != null) 'mandal': mandal,
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
          'preferred_language': preferredLanguage,
          'roles': roles,
          'primary_crop': primaryCrop,
          'land_acres': landAcres,
          if (soilType != null) 'soil_type': soilType,
          'water_source': waterSource,
        },
      );
      if ((resp.statusCode == 200 || resp.statusCode == 201) && resp.data['data'] != null) {
        final data = Map<String, dynamic>.from(resp.data['data'] as Map);
        final token = data['access_token']?.toString() ?? '';
        final profile = ResidentProfileModel.fromJson(
          Map<String, dynamic>.from(data['user'] as Map),
        );
        await _persistSession(token, profile);
        state = state.copyWith(
          status: AuthStatus.authenticated,
          resident: profile,
          accessToken: token,
          phoneNumber: profile.phoneNumber,
          preferredLanguage: profile.preferredLanguage,
          isNewAccount: true,
          clearError: true,
        );
        return true;
      }
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: _extractError(e, 'Could not create account. Please try again.'),
      );
      return false;
    }
    state = state.copyWith(
      status: AuthStatus.error,
      errorMessage: 'Unexpected registration response.',
    );
    return false;
  }

  Future<bool> loginWithPassword({
    required String identifier,
    required String password,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    try {
      final resp = await apiClient.dio.post(
        '/auth/login',
        data: {
          'identifier': identifier.trim(),
          'password': password,
        },
      );
      if (resp.statusCode == 200 && resp.data['data'] != null) {
        final data = Map<String, dynamic>.from(resp.data['data'] as Map);
        final token = data['access_token']?.toString() ?? '';
        final profile = ResidentProfileModel.fromJson(
          Map<String, dynamic>.from(data['user'] as Map),
        );
        await _persistSession(token, profile);
        state = state.copyWith(
          status: AuthStatus.authenticated,
          resident: profile,
          accessToken: token,
          phoneNumber: profile.phoneNumber,
          preferredLanguage: profile.preferredLanguage,
          isNewAccount: false,
          clearError: true,
        );
        return true;
      }
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: _extractError(e, 'Invalid phone/email or password.'),
      );
      return false;
    }
    return false;
  }

  Future<void> sendOtp(String phone) async {
    state = state.copyWith(status: AuthStatus.loading, phoneNumber: phone, clearError: true);
    await Future.delayed(const Duration(milliseconds: 350));
    state = state.copyWith(status: AuthStatus.unauthenticated);
  }

  Future<bool> verifyOtp(String otp, {String? fullName}) async {
    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    final phone = state.phoneNumber ?? '';
    try {
      final resp = await apiClient.dio.post(
        '/auth/otp-login',
        data: {
          'phone_number': phone,
          'otp_code': otp,
          if (fullName != null && fullName.trim().isNotEmpty) 'full_name': fullName.trim(),
          'preferred_language': state.preferredLanguage,
        },
      );
      if (resp.statusCode == 200 && resp.data['data'] != null) {
        final data = Map<String, dynamic>.from(resp.data['data'] as Map);
        final token = data['access_token']?.toString() ?? '';
        final profile = ResidentProfileModel.fromJson(
          Map<String, dynamic>.from(data['user'] as Map),
        );
        final isNew = data['is_new_account'] as bool? ?? true;
        await _persistSession(token, profile);
        state = state.copyWith(
          status: AuthStatus.authenticated,
          resident: profile,
          accessToken: token,
          phoneNumber: profile.phoneNumber,
          preferredLanguage: profile.preferredLanguage,
          isNewAccount: isNew,
          clearError: true,
        );
        return true;
      }
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: _extractError(e, 'OTP verification failed.'),
      );
      return false;
    }
    return false;
  }

  Future<bool> updatePersonalInfo({
    String? fullName,
    String? phoneNumber,
    String? email,
    String? district,
    String? villageName,
    String? mandal,
    double? latitude,
    double? longitude,
    String? preferredLanguage,
    List<String>? roles,
    String? primaryCrop,
    double? landAcres,
    String? soilType,
    String? waterSource,
  }) async {
    try {
      final resp = await apiClient.dio.put(
        '/auth/profile',
        data: {
          if (fullName != null && fullName.trim().isNotEmpty) 'full_name': fullName.trim(),
          if (phoneNumber != null) 'phone_number': phoneNumber.trim(),
          if (email != null) 'email': email.trim(),
          if (district != null) 'district': district,
          if (villageName != null) 'village_name': villageName,
          if (mandal != null) 'mandal': mandal,
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
          if (preferredLanguage != null) 'preferred_language': preferredLanguage,
          if (roles != null) 'roles': roles,
          if (primaryCrop != null) 'primary_crop': primaryCrop,
          if (landAcres != null) 'land_acres': landAcres,
          if (soilType != null) 'soil_type': soilType,
          if (waterSource != null) 'water_source': waterSource,
        },
      );
      if (resp.statusCode == 200 && resp.data['data'] != null) {
        final data = Map<String, dynamic>.from(resp.data['data'] as Map);
        final token = data['access_token']?.toString() ?? state.accessToken ?? '';
        final profile = ResidentProfileModel.fromJson(
          Map<String, dynamic>.from(data['user'] as Map),
        );
        await _persistSession(token, profile);
        state = state.copyWith(
          status: AuthStatus.authenticated,
          resident: profile,
          accessToken: token,
          phoneNumber: profile.phoneNumber,
          preferredLanguage: profile.preferredLanguage,
          clearError: true,
        );
        return true;
      }
    } catch (e) {
      state = state.copyWith(
        errorMessage: _extractError(e, 'Could not update personal details.'),
      );
      return false;
    }
    return false;
  }

  void setResidentProfile(ResidentProfileModel profile, {String? accessToken}) {
    final tok = accessToken ?? state.accessToken;
    if (tok != null && tok.isNotEmpty) {
      _persistSession(tok, profile);
    } else {
      apiClient.setAuthSession(accessToken: '', userId: profile.id);
    }
    state = state.copyWith(
      status: AuthStatus.authenticated,
      resident: profile,
      accessToken: tok,
      preferredLanguage: profile.preferredLanguage,
    );
  }

  Future<void> signOut() async {
    apiClient.clearAuthSession();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kTokenKey);
      await prefs.remove(_kProfileKey);
    } catch (_) {}
    state = AuthState(
      status: AuthStatus.unauthenticated,
      preferredLanguage: state.preferredLanguage,
    );
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final client = ref.watch(apiClientProvider);
  return AuthNotifier(client);
});

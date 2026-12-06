import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

class ApiClient {
  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_envApiBaseUrl.isNotEmpty) {
      return _envApiBaseUrl;
    }
    if (kIsWeb) {
      final host = Uri.base.host.toLowerCase();
      if (host == 'localhost' || host == '127.0.0.1' || host.isEmpty) {
        return 'http://127.0.0.1:8000/v1';
      }
      // Production HTTPS (e.g. Vercel unified deployment): same-origin /v1
      return '${Uri.base.origin}/v1';
    }
    return 'http://10.0.2.2:8000/v1';
  }

  late final Dio dio;
  String? _memberAccessToken;
  String? _memberUserId;

  void setAuthSession({required String accessToken, String? userId}) {
    _memberAccessToken = accessToken.trim().isEmpty ? null : accessToken.trim();
    _memberUserId = userId;
  }

  void clearAuthSession() {
    _memberAccessToken = null;
    _memberUserId = null;
  }

  String? get currentAccessToken => _memberAccessToken;
  String? get currentUserId => _memberUserId;

  ApiClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 25),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // 1. Prefer signed VillageNova Member Account JWT (persists personal profile across serverless instances)
          if (_memberAccessToken != null && _memberAccessToken!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_memberAccessToken';
            options.headers.remove('X-Resident-ID');
            return handler.next(options);
          }

          // 2. Fallback to Supabase session token if initialized
          Session? session;
          try {
            session = Supabase.instance.client.auth.currentSession;
          } catch (_) {}
          if (session != null) {
            options.headers['Authorization'] = 'Bearer ${session.accessToken}';
            options.headers.remove('X-Resident-ID');
          } else if (_memberUserId != null && _memberUserId!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer dev-$_memberUserId';
            options.headers['X-Resident-ID'] = _memberUserId;
          } else {
            options.headers['Authorization'] =
                'Bearer dev-00000000-0000-0000-0000-000000000001';
            options.headers['X-Resident-ID'] =
                '00000000-0000-0000-0000-000000000001';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          return handler.next(e);
        },
      ),
    );
  }
}

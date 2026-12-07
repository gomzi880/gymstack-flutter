import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../services/session_service.dart';

class ApiClient {
  ApiClient._() {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = SessionService.instance.authToken;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          if (kDebugMode) {
            debugPrint('--> ${options.method} ${options.uri}');
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          if (kDebugMode) {
            debugPrint('<-- ${response.statusCode} ${response.requestOptions.uri}');
          }
          handler.next(response);
        },
        onError: (error, handler) {
          if (kDebugMode) {
            debugPrint('<-- ERR ${error.response?.statusCode} ${error.requestOptions.uri}: ${error.message}');
          }
          handler.next(error);
        },
      ),
    );
  }

  static const String baseUrl = 'https://manage.gymstack.in/api/';
  static final ApiClient instance = ApiClient._();

  late final Dio _dio;
  Dio get dio => _dio;
}

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  late final Dio dio;

  // Utilisation de JSONPlaceholder pour les tests
  static const String baseUrl = 'https://jsonplaceholder.typicode.com';

  void init() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Intercepteur pour le logging en développement
    if (kDebugMode) {
      dio.interceptors.add(LogInterceptor(
        requestBody: true,
        responseBody: true,
        error: true,
      ));
    }

    // Intercepteur pour gérer les erreurs
    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) {
          // Gestion centralisée des erreurs
          String errorMessage = 'Une erreur est survenue';

          if (error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.receiveTimeout ||
              error.type == DioExceptionType.sendTimeout) {
            errorMessage = 'Délai d\'attente dépassé';
          } else if (error.type == DioExceptionType.connectionError) {
            errorMessage = 'Erreur de connexion';
          } else if (error.response?.statusCode == 404) {
            errorMessage = 'Ressource non trouvée';
          } else if (error.response?.statusCode == 500) {
            errorMessage = 'Erreur serveur';
          }

          return handler.next(DioException(
            requestOptions: error.requestOptions,
            error: errorMessage,
            response: error.response,
            type: error.type,
          ));
        },
      ),
    );
  }
}

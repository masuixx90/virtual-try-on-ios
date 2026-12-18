import 'dart:io';

import 'package:dio/dio.dart';

import '../config.dart';
import '../storage/local_store.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.status, this.code});
  final String message;
  final int? status;
  final String? code;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.base,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 90),
        headers: {'Accept': 'application/json'},
      ),
    );
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = LocalStore.token;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          options.headers['Accept-Language'] = _languageHeader();
          handler.next(options);
        },
        onError: (error, handler) {
          final status = error.response?.statusCode;
          if (status == 401) {
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  late final Dio _dio;
  void Function()? onUnauthorized;

  /// 手动选择优先；未选择时跟随系统语言（zh_TW → zh-Hant）。
  static String _languageHeader() {
    final selected = LocalStore.localeCode;
    if (selected.isNotEmpty) return selected;
    final raw = Platform.localeName.replaceAll('_', '-');
    final lower = raw.toLowerCase();
    if (lower.startsWith('zh')) {
      if (lower.contains('tw') || lower.contains('hk') || lower.contains('mo') || lower.contains('hant')) {
        return 'zh-Hant';
      }
      return 'zh-Hans';
    }
    if (lower.startsWith('en')) return 'en';
    return 'zh-Hans';
  }

  Dio get raw => _dio;

  static ApiException toException(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final response = error.response;
      final data = response?.data;
      String message = '';
      String? code;
      if (data is Map) {
        message = (data['message'] ?? data['detail'] ?? '').toString();
        code = data['code']?.toString();
      } else if (data is String) {
        message = data;
      }
      if (message.isEmpty) {
        message = switch (error.type) {
          DioExceptionType.connectionTimeout ||
          DioExceptionType.sendTimeout ||
          DioExceptionType.receiveTimeout =>
            'network timeout',
          DioExceptionType.connectionError => 'network unreachable',
          _ => error.message ?? 'request failed',
        };
      }
      return ApiException(message, status: response?.statusCode, code: code);
    }
    return ApiException(error.toString());
  }

  Future<Map<String, dynamic>> getMap(String path, {Map<String, dynamic>? query}) async {
    try {
      final res = await _dio.get<dynamic>(path, queryParameters: query);
      return _asMap(res.data);
    } catch (error) {
      throw toException(error);
    }
  }

  Future<List<Map<String, dynamic>>> getList(String path, {Map<String, dynamic>? query}) async {
    try {
      final res = await _dio.get<dynamic>(path, queryParameters: query);
      final data = res.data;
      if (data is List) return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      return const [];
    } catch (error) {
      throw toException(error);
    }
  }

  Future<Map<String, dynamic>> postMap(String path, {Object? data, Map<String, dynamic>? query}) async {
    try {
      final res = await _dio.post<dynamic>(path, data: data, queryParameters: query);
      return _asMap(res.data);
    } catch (error) {
      throw toException(error);
    }
  }

  Future<Map<String, dynamic>> patchMap(String path, {Object? data}) async {
    try {
      final res = await _dio.patch<dynamic>(path, data: data);
      return _asMap(res.data);
    } catch (error) {
      throw toException(error);
    }
  }

  Future<Map<String, dynamic>> putMap(String path, {Object? data}) async {
    try {
      final res = await _dio.put<dynamic>(path, data: data);
      return _asMap(res.data);
    } catch (error) {
      throw toException(error);
    }
  }

  Future<Map<String, dynamic>> deleteMap(String path) async {
    try {
      final res = await _dio.delete<dynamic>(path);
      return _asMap(res.data);
    } catch (error) {
      throw toException(error);
    }
  }

  Future<void> deleteVoid(String path) async {
    try {
      await _dio.delete<dynamic>(path);
    } catch (error) {
      throw toException(error);
    }
  }

  Future<Map<String, dynamic>> upload(
    String path, {
    required File file,
    Map<String, dynamic> fields = const {},
    Map<String, dynamic> query = const {},
    String fieldName = 'file',
  }) async {
    try {
      final form = FormData.fromMap({
        ...fields,
        fieldName: await MultipartFile.fromFile(file.path, filename: file.uri.pathSegments.last),
      });
      final res = await _dio.post<dynamic>(path, data: form, queryParameters: query);
      return _asMap(res.data);
    } catch (error) {
      throw toException(error);
    }
  }

  Future<Map<String, dynamic>> uploadMany(
    String path, {
    required List<File> files,
    Map<String, dynamic> query = const {},
    String fieldName = 'files',
  }) async {    try {
      final form = FormData();
      for (final file in files) {
        form.files.add(MapEntry(
          fieldName,
          await MultipartFile.fromFile(file.path, filename: file.uri.pathSegments.last),
        ));
      }
      final res = await _dio.post<dynamic>(path, data: form, queryParameters: query);
      return _asMap(res.data);
    } catch (error) {
      throw toException(error);
    }
  }

  /// 双文件上传：一次请求同时提交全身照与正面大头照。
  Future<Map<String, dynamic>> uploadDual(
    String path, {
    required File first,
    required String firstField,
    required File second,
    required String secondField,
    Map<String, dynamic> fields = const {},
    Map<String, dynamic> query = const {},
  }) async {
    try {
      final form = FormData.fromMap({
        ...fields,
        firstField: await MultipartFile.fromFile(
          first.path,
          filename: first.uri.pathSegments.last,
        ),
        secondField: await MultipartFile.fromFile(
          second.path,
          filename: second.uri.pathSegments.last,
        ),
      });
      final res = await _dio.post<dynamic>(path, data: form, queryParameters: query);
      return _asMap(res.data);
    } catch (error) {
      throw toException(error);
    }
  }

  static Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }
}

final api = ApiClient();

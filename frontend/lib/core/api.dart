
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String get baseUrl {
  if (kIsWeb) {
    return 'http://localhost:3000/api';
  }

  if (defaultTargetPlatform == TargetPlatform.android) {
    // Physical phone uses laptop Wi-Fi IP.
    // Android emulator uses 10.0.2.2.
    return 'http://192.168.1.3:3000/api';
  }

  return 'http://localhost:3000/api';
}

class Api {
  String? token;

  final Dio dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));

  Api() {
    dio.interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
      if (token != null) o.headers['Authorization'] = 'Bearer $token';
      h.next(o);
    }));
  }
}

final apiProvider = Provider<Api>((ref) => Api());

String errMsg(Object e) {
  if (e is DioException) {
    final d = e.response?.data;
    if (d is Map && d['error'] != null) return d['error'].toString();
    if (e.response == null) {
      return 'Cannot reach the server. Check that the API is running.';
    }
  }
  return 'Something went wrong. Please try again.';
}


import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String get baseUrl =>
    'https://employee-management-system-backend-m14q.onrender.com/api';

class Api {
  String? token;

  final Dio dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
  ));

  Api() {
    dio.interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
      if (token != null) {
        o.headers['Authorization'] = 'Bearer $token';
      }
      h.next(o);
    }));
  }
}

final apiProvider = Provider<Api>((ref) => Api());

String errMsg(Object e) {
  if (e is DioException) {
    final d = e.response?.data;
    if (d is Map && d['error'] != null) {
      return d['error'].toString();
    }
    if (e.response == null) {
      return 'Cannot reach the server. Check your internet connection.';
    }
  }
  return 'Something went wrong. Please try again.';
}

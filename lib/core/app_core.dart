import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppException implements Exception {
  AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AppException(message: $message, cause: $cause)';
}

class AppLogger {
  static void info(String message, {Object? payload}) {
    developer.log(message, name: 'QianQiu', error: payload);
  }

  static void error(String message, Object error, StackTrace stackTrace) {
    developer.log(message, name: 'QianQiu', error: error, stackTrace: stackTrace);
  }
}

class AppColors {
  static const primary = Color(0xFF2563EB);
  static const secondary = Color(0xFF3B82F6);
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const lightBackground = Color(0xFFF8FAFC);
  static const darkBackground = Color(0xFF0F172A);
}

class AppFormatters {
  static final _currency = NumberFormat.currency(locale: 'zh_CN', symbol: '¥', decimalDigits: 2);
  static final _compact = NumberFormat.compact(locale: 'zh_CN');

  static String currency(num value) => _currency.format(value);

  static String compact(num value) => _compact.format(value);

  static String percentage(num value) => '${(value * 100).toStringAsFixed(1)}%';

  static String dateTime(DateTime value) => DateFormat('MM-dd HH:mm').format(value);

  static String date(DateTime value) => DateFormat('yyyy-MM-dd').format(value);
}

class AppSpacing {
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
}

class AppDurations {
  static const fast = Duration(milliseconds: 200);
  static const medium = Duration(milliseconds: 260);
  static const slow = Duration(milliseconds: 300);
}

class NetworkClient {
  NetworkClient()
      : dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 12),
            sendTimeout: const Duration(seconds: 12),
            headers: {
              'Accept': 'application/json',
            },
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) {
          AppLogger.error('Network error', error, error.stackTrace ?? StackTrace.current);
          handler.next(error);
        },
      ),
    );
  }

  final Dio dio;
}

extension ThemeModeLabel on ThemeMode {
  String get label {
    switch (this) {
      case ThemeMode.system:
        return '跟随系统';
      case ThemeMode.light:
        return '浅色模式';
      case ThemeMode.dark:
        return '深色模式';
    }
  }
}

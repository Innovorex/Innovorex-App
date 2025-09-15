import 'package:flutter/foundation.dart';

/// Custom logger for the Innovorex AI application
/// Only logs in debug mode to avoid console output in production
class AppLogger {
  static const bool _enableLogging = kDebugMode;
  
  /// Log an informational message
  static void info(String message) {
    if (_enableLogging) {
      debugPrint('[INFO] $message');
    }
  }
  
  /// Log a warning message
  static void warning(String message) {
    if (_enableLogging) {
      debugPrint('[WARNING] $message');
    }
  }
  
  /// Log an error message
  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    if (_enableLogging) {
      debugPrint('[ERROR] $message');
      if (error != null) {
        debugPrint('[ERROR DETAILS] $error');
      }
      if (stackTrace != null && kDebugMode) {
        debugPrint('[STACK TRACE] $stackTrace');
      }
    }
  }
  
  /// Log a debug message
  static void debug(String message) {
    if (_enableLogging) {
      debugPrint('[DEBUG] $message');
    }
  }
  
  /// Log a success message
  static void success(String message) {
    if (_enableLogging) {
      debugPrint('[SUCCESS] $message');
    }
  }
  
  /// Silently log (only in verbose mode, not in normal debug)
  static void silent(String message) {
    // Only log if explicitly enabled via environment variable or similar
    // This prevents expected errors from cluttering the console
    if (_enableLogging && const bool.fromEnvironment('VERBOSE_LOGGING', defaultValue: false)) {
      debugPrint('[SILENT] $message');
    }
  }
}
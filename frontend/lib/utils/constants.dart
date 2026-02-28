import 'package:flutter/foundation.dart' show kIsWeb;

class AppConstants {
  static String get _baseOrigin {
    if (kIsWeb) {
      // On web, detect the current domain (works on localhost AND Railway)
      final origin = Uri.base.origin;
      // If running on Flutter dev server (port 8080), point to backend on 8000
      if (origin.contains(':8080')) {
        return origin.replaceFirst(':8080', ':8000');
      }
      return origin;
    }
    // On mobile, default to localhost
    return 'http://localhost:8000';
  }

  static String get apiBaseUrl => '$_baseOrigin/api';
  static String get uploadsBaseUrl => '$_baseOrigin/uploads';
}

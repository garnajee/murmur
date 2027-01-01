import 'package:flutter/services.dart';

String appUpdateErrorMessage(Object error) {
  if (error is! PlatformException) {
    return 'The update could not be completed. Retry or open the official releases.';
  }
  switch (error.code) {
    case 'update_dns':
      return 'GitHub could not be reached. Check your connection or DNS.';
    case 'update_timeout':
      return 'GitHub took too long to respond. Please retry.';
    case 'update_tls':
      return 'Secure GitHub connection failed. Check your device date or network.';
    case 'update_network':
      return 'Cannot connect to GitHub. Check your Internet connection.';
    case 'update_http':
      final details = error.details;
      final status = details is Map ? details['httpStatus'] : null;
      if (status == 403 || status == 429) {
        return 'GitHub refused the request. Retry later or try another network.';
      }
      return 'GitHub is temporarily unavailable. Please retry later.';
    case 'update_release':
      return 'The official release files are unavailable or incomplete. Please retry later.';
    case 'update_verification':
      return 'The update could not be verified. Installation was refused.';
    default:
      return 'The update could not be completed. Retry or open the official releases.';
  }
}

String? appUpdateWarning(Map<dynamic, dynamic> status) {
  final code = status['warningCode'];
  if (status['stale'] != true || code is! String) return null;
  return appUpdateErrorMessage(
    PlatformException(
      code: code,
      details: {'httpStatus': status['warningStatus']},
    ),
  );
}

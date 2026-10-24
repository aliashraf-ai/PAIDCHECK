/// Outbound links, opened in the browser and never fetched (PRD 12.6).
///
/// Empty means "not published yet": the UI then explains instead of
/// opening anything.
library;

import 'package:url_launcher/url_launcher.dart';

class AppLinks {
  AppLinks._();

  // TODO(config): fill these in before the release build (PRD 10.2 "Who built it").
  static const demoVideo = '';
  static const sourceCode = '';
  static const linkedIn = '';
  static const privacyPolicy = '';
}

/// Opens [url] externally. Returns false when the link is unset or fails.
Future<bool> openLink(String url) async {
  if (url.isEmpty) return false;
  try {
    return await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

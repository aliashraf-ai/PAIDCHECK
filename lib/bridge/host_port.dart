/// What the Android host activity gives the check flow: the shared or picked
/// screenshot, the secure-window flag and "close this task". Behind
/// interfaces so the flow and the screens run without Android.
library;

import 'package:flutter/services.dart';

enum ImageIntakeError { notAnImage, unreadable, tooLarge, nothing }

/// One screenshot's bytes, read the moment it was shared (never stored).
class ImageIntake {
  final Uint8List? bytes;

  /// How many images were shared; only the first is checked.
  final int count;
  final ImageIntakeError? error;

  const ImageIntake({this.bytes, this.count = 1, this.error});

  const ImageIntake.failed(ImageIntakeError this.error)
      : bytes = null,
        count = 0;

  bool get ok => bytes != null && error == null;
}

abstract interface class ImageSource {
  /// The image(s) another app shared to PaidCheck (WhatsApp).
  Future<ImageIntake> shared();

  /// Opens the system picker. No storage permission is needed or requested.
  Future<ImageIntake> pickFromGallery();
}

/// `FLAG_SECURE`: keeps the screen out of screenshots, recents and casting.
abstract interface class ScreenSecurity {
  Future<void> setSecure(bool on);
}

/// Ends the share task so the person lands back in the WhatsApp chat.
abstract interface class ShareHost {
  Future<void> finish();
}

class ChannelHost implements ImageSource, ScreenSecurity, ShareHost {
  static const _share = MethodChannel('com.paidcheck/share');
  static const _window = MethodChannel('com.paidcheck/window');

  const ChannelHost();

  ImageIntake _parse(Object? raw) {
    if (raw is! Map) return const ImageIntake.failed(ImageIntakeError.nothing);
    final error = raw['error'];
    if (error is String) {
      return ImageIntake.failed(switch (error) {
        'not_image' => ImageIntakeError.notAnImage,
        'too_large' => ImageIntakeError.tooLarge,
        'cancelled' => ImageIntakeError.nothing,
        _ => ImageIntakeError.unreadable,
      });
    }
    final bytes = raw['bytes'];
    if (bytes is! Uint8List || bytes.isEmpty) {
      return const ImageIntake.failed(ImageIntakeError.unreadable);
    }
    return ImageIntake(bytes: bytes, count: (raw['count'] as num?)?.toInt() ?? 1);
  }

  Future<ImageIntake> _call(String method) async {
    try {
      return _parse(await _share.invokeMethod<Object?>(method));
    } on PlatformException {
      return const ImageIntake.failed(ImageIntakeError.unreadable);
    } on MissingPluginException {
      return const ImageIntake.failed(ImageIntakeError.nothing);
    }
  }

  @override
  Future<ImageIntake> shared() => _call('getSharedImage');

  @override
  Future<ImageIntake> pickFromGallery() => _call('pickImage');

  @override
  Future<void> finish() async {
    try {
      await _share.invokeMethod<void>('finish');
    } on MissingPluginException {
      // Not running inside the share activity.
    }
  }

  @override
  Future<void> setSecure(bool on) async {
    try {
      await _window.invokeMethod<void>('setSecure', on);
    } on MissingPluginException {
      // Tests and non-Android hosts have no window to protect.
    }
  }
}

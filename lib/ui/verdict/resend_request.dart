/// "Ask buyer to resend": a ready message in English and Urdu, copied to the clipboard so the owner can
/// paste it into the chat. It names no amount, name or payment: it only says what to resend.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../kit/kit.dart';

const resendMessageEnglish =
    "Hello, the receipt you sent doesn't show the sender's name. Please open the receipt, tap "
    "'Additional Information' to expand it, and send the receipt again. Thank you.";

const resendMessageUrdu =
    "السلام علیکم، آپ کی بھیجی ہوئی رسید میں بھیجنے والے کا نام نظر نہیں آ رہا۔ براہِ کرم رسید کھول کر "
    "'Additional Information' پر ٹیپ کریں تاکہ تفصیل کھل جائے، پھر رسید دوبارہ بھیجیں۔ شکریہ۔";

/// What lands on the clipboard: English first, then Urdu.
const resendMessage = '$resendMessageEnglish\n\n$resendMessageUrdu';

class ResendButton extends StatelessWidget {
  const ResendButton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: 'Ask buyer to resend',
      kind: AppButtonKind.secondary,
      icon: LucideIcons.copy,
      onPressed: () async {
        await Clipboard.setData(const ClipboardData(text: resendMessage));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Message copied: English and Urdu')));
      },
    );
  }
}

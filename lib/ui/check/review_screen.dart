import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/money.dart';
import '../kit/kit.dart';

/// What the person confirmed on the review form.
class ReviewResult {
  final int amountPaisa;
  final String? tid;
  final String? payerName;
  final String? orderNote;

  const ReviewResult({
    required this.amountPaisa,
    this.tid,
    this.payerName,
    this.orderNote,
  });
}

/// Check details (H5 / H6). Shown only when a needed field is missing or
/// ambiguous (§8.4). Amount and TID are the prominent fields.
class ReviewScreen extends StatefulWidget {
  final int? initialAmountPaisa;
  final String? initialTid;
  final String? initialName;
  final String sourceLabel;
  final String readTime;
  final String? network;
  final bool tidUnclear;

  /// Raw OCR text, debug builds only (null in release). Shown at the bottom.
  final String? debugText;
  final VoidCallback onBack;
  final ValueChanged<ReviewResult> onSubmit;

  const ReviewScreen({
    super.key,
    required this.onBack,
    required this.onSubmit,
    this.debugText,
    this.initialAmountPaisa,
    this.initialTid,
    this.initialName,
    this.sourceLabel = 'Screenshot from WhatsApp',
    this.readTime = 'Read on this phone',
    this.network,
    this.tidUnclear = false,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final _amount = TextEditingController(
    text: widget.initialAmountPaisa == null
        ? ''
        : formatPaisa(widget.initialAmountPaisa!)
            .replaceFirst('Rs ', '')
            .replaceAll(RegExp(r'\.00$'), ''),
  );
  late final _tid = TextEditingController(text: widget.initialTid ?? '');
  late final _name = TextEditingController(text: widget.initialName ?? '');
  final _note = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _tid.dispose();
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  int? get _amountPaisa => parseAmountToPaisa(_amount.text);

  bool get _tidMissing => _tid.text.trim().isEmpty;

  void _submit() {
    final amount = _amountPaisa;
    if (amount == null || amount <= 0) return;
    String? clean(TextEditingController c) {
      final v = c.text.trim();
      return v.isEmpty ? null : v;
    }

    widget.onSubmit(ReviewResult(
      amountPaisa: amount,
      tid: clean(_tid),
      payerName: clean(_name),
      orderNote: clean(_note),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final showTidError = widget.tidUnclear && _tidMissing;

    return ScreenFrame(
      title: 'Check details',
      onBack: widget.onBack,
      note: 'Fix anything the scan misread. Edited checks are marked in history.',
      actions: [
        ListenableBuilder(
          listenable: _amount,
          builder: (context, _) => AppButton(
            label: 'Check payment',
            onPressed: (_amountPaisa ?? 0) > 0 ? _submit : null,
          ),
        ),
      ],
      children: [
        AppCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.subtle,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(LucideIcons.image, size: 18, color: AppColors.textSecondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.sourceLabel, style: AppText.smallMedium),
                    Text(
                      widget.readTime,
                      style: AppText.caption.copyWith(color: AppColors.textTertiary),
                    ),
                  ],
                ),
              ),
              if (widget.network != null) StatusChip.neutral(widget.network!),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppField(
          label: 'Amount',
          controller: _amount,
          prefix: 'Rs ',
          emphasis: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          formatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,.]'))],
        ),
        const SizedBox(height: 14),
        ListenableBuilder(
          listenable: _tid,
          builder: (context, _) => AppField(
            label: 'Transaction ID',
            controller: _tid,
            hint: 'Type the ID from the screenshot',
            capitalization: TextCapitalization.characters,
            errorText: widget.tidUnclear && _tidMissing
                ? "Couldn't read it clearly — type it exactly as shown"
                : null,
          ),
        ),
        const SizedBox(height: 14),
        AppField(
          label: 'Sender name',
          controller: _name,
          capitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 14),
        AppField(
          label: 'Order note (optional)',
          controller: _note,
          hint: 'e.g. Chocolate cake for Sana',
          capitalization: TextCapitalization.sentences,
        ),
        if (showTidError) ...[
          const SizedBox(height: 16),
          const NoteBanner(
            'Without an ID, PaidCheck can still match bank transfers by amount and exact name.',
          ),
        ],
        if (kDebugMode && widget.debugText != null) ...[
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DEBUG · raw OCR text', style: AppText.smallMedium),
                const SizedBox(height: 6),
                SelectableText(
                  widget.debugText!.isEmpty ? '(nothing read)' : widget.debugText!,
                  style: AppText.caption,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

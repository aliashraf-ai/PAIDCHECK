/// Debug-only: every kit widget in every state, for comparing against the
/// Figma Components page (PRD 10.6).
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/db/tables.dart';
import '../../matcher/verdict.dart';
import '../kit/kit.dart';

class KitGalleryScreen extends StatefulWidget {
  const KitGalleryScreen({super.key});

  @override
  State<KitGalleryScreen> createState() => _KitGalleryScreenState();
}

class _KitGalleryScreenState extends State<KitGalleryScreen> {
  bool _toggle = true;
  bool _check = true;
  int _seg = 15;
  int _radio = 0;
  int _nav = 0;
  int _filter = 0;
  String _pin = '';
  final _field = TextEditingController(text: 'Ayesha Khan');
  final _error = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    _error.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      bottomNavigationBar: BottomNav(index: _nav, onChanged: (i) => setState(() => _nav = i)),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppBarRow(title: 'Kit gallery', onBack: () => Navigator.of(context).maybePop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  const GroupLabel('Buttons'),
                  const AppButton(label: 'Primary', onPressed: _noop),
                  const SizedBox(height: 8),
                  const AppButton(label: 'Secondary', kind: AppButtonKind.secondary, onPressed: _noop),
                  const SizedBox(height: 8),
                  const AppButton(label: 'Danger', kind: AppButtonKind.danger, onPressed: _noop),
                  const SizedBox(height: 8),
                  const AppButton(label: 'Ghost', kind: AppButtonKind.ghost, onPressed: _noop),
                  const SizedBox(height: 8),
                  const AppButton(label: 'With icon', icon: LucideIcons.image, onPressed: _noop),
                  const SizedBox(height: 8),
                  const AppButton(label: 'Disabled', onPressed: null),
                  const GroupLabel('Chips'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in CheckStatus.values) StatusChip.check(s),
                      for (final s in PaymentStatus.values) StatusChip.payment(s),
                      const StatusChip(
                        label: 'Pro',
                        color: AppColors.ink900,
                        tint: AppColors.gold,
                        icon: LucideIcons.crown,
                      ),
                      const StatusChip.neutral('Edited', icon: LucideIcons.pencil),
                    ],
                  ),
                  const GroupLabel('Verdict colours'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final v in VerdictState.values)
                        StatusChip(
                          label: VerdictStyle.of(v).title,
                          color: VerdictStyle.of(v).color,
                          tint: VerdictStyle.of(v).tint,
                          icon: VerdictStyle.of(v).icon,
                        ),
                    ],
                  ),
                  const GroupLabel('Note banners'),
                  const NoteBanner('Neutral note with one idea.'),
                  const SizedBox(height: 8),
                  const NoteBanner('Warning note.', icon: LucideIcons.triangleAlert, tone: NoteTone.warning),
                  const SizedBox(height: 8),
                  const NoteBanner('Danger note.', icon: LucideIcons.triangleAlert, tone: NoteTone.danger),
                  const SizedBox(height: 8),
                  const NoteBanner('Success note.', icon: LucideIcons.shieldCheck, tone: NoteTone.success),
                  const GroupLabel('Card, rows'),
                  const PaymentCard(
                    eyebrow: 'Payment found',
                    amount: 'Rs 2,500',
                    rows: [KvRow('From', 'Ayesha Khan'), KvRow('Transaction ID', '8T4K2M9QXL', mono: true)],
                  ),
                  const SizedBox(height: 12),
                  ListGroup(
                    children: [
                      ListRow(
                        lead: const RowLead.initials('AK'),
                        title: 'Ayesha Khan',
                        subtitle: 'JazzCash · 3:41 PM',
                        trailing: StatusChip.payment(PaymentStatus.fulfilled),
                      ),
                      ListRow(
                        lead: const RowLead.icon(LucideIcons.lock,
                            color: AppColors.conflict, tint: AppColors.conflictTint),
                        title: 'Two orders, one payment',
                        subtitle: 'Zara Ali · Rs 4,000',
                      ),
                    ],
                  ),
                  const GroupLabel('Fields'),
                  AppField(label: 'Sender name', controller: _field),
                  const SizedBox(height: 12),
                  AppField(
                    label: 'Transaction ID',
                    controller: _error,
                    hint: 'Type the ID from the screenshot',
                    errorText: "Couldn't read it clearly — type it exactly as shown",
                  ),
                  const GroupLabel('Controls'),
                  Row(
                    children: [
                      AppToggle(value: _toggle, onChanged: (v) => setState(() => _toggle = v)),
                      AppToggle(value: !_toggle, onChanged: (v) => setState(() => _toggle = !v)),
                      AppCheckbox(value: _check, onChanged: (v) => setState(() => _check = v)),
                      AppCheckbox(value: !_check, onChanged: (v) => setState(() => _check = !v)),
                    ],
                  ),
                  Segmented<int>(
                    values: const [10, 15, 20, 30],
                    selected: _seg,
                    labelOf: (v) => v == 30 ? '30 min' : '$v',
                    onChanged: (v) => setState(() => _seg = v),
                  ),
                  const SizedBox(height: 12),
                  RadioCard(
                    selected: _radio == 0,
                    title: 'Order A',
                    subtitle: 'Claimed 2:10 PM',
                    onTap: () => setState(() => _radio = 0),
                  ),
                  const SizedBox(height: 8),
                  RadioCard(
                    selected: _radio == 1,
                    title: 'Neither — release the payment',
                    onTap: () => setState(() => _radio = 1),
                  ),
                  const SizedBox(height: 12),
                  FilterChips(
                    labels: const ['All', 'Needs action', 'Confirmed', 'Rejected'],
                    selected: _filter,
                    onChanged: (i) => setState(() => _filter = i),
                  ),
                  const GroupLabel('PIN'),
                  Center(child: PinDots(filled: _pin.length)),
                  const SizedBox(height: 12),
                  PinKeypad(
                    onDigit: (d) => setState(() => _pin = _pin.length < 4 ? _pin + d : _pin),
                    onDelete: () => setState(
                        () => _pin = _pin.isEmpty ? '' : _pin.substring(0, _pin.length - 1)),
                  ),
                  const GroupLabel('Verdict hero'),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: VerdictHero(
                        style: VerdictStyle.of(VerdictState.verifiedMatch),
                        caption: 'Check #128 · 3:42 PM',
                      ),
                    ),
                  ),
                  const GroupLabel('Demo banner'),
                  DemoBanner(onExit: () {}),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _noop() {}

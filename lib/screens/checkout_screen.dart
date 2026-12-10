import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../ui/concert_theme.dart';
import '../ui/theme.dart';
import '../ui/widgets/glass.dart';
import '../ui/widgets/poster.dart';
import '../ui/widgets/pressable.dart';
import '../ui/widgets/rolling_price.dart';
import 'ticket_screen.dart';

/// Step 4: summary, 10-minute hold, contact + (simulated) payment.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.selection});

  final Selection selection;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const holdSeconds = 600;
  final _name = TextEditingController();
  final _email = TextEditingController();
  Timer? _timer;
  int _left = holdSeconds;
  String _payment = 'QRIS';
  bool _paying = false;
  late final ConcertTheme _theme = ConcertTheme(widget.selection.concert);

  static const methods = [
    _Method('QRIS', Icons.qr_code_2_rounded),
    _Method('GoPay', Icons.account_balance_wallet_rounded),
    _Method('BCA Virtual Account', Icons.account_balance_rounded),
    _Method('Credit Card', Icons.credit_card_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) {
        _timer?.cancel();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your hold expired. Please choose again.')));
        Navigator.of(context).pop();
      }
    });
    _name.addListener(_refresh);
    _email.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _timer?.cancel();
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  bool get _valid => _name.text.trim().length >= 2 && RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim());

  Future<void> _pay() async {
    FocusScope.of(context).unfocus();
    setState(() => _paying = true);
    HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (!mounted) return;
    final booking = AppScope.of(context).confirm(selection: widget.selection, holder: _name.text.trim(), email: _email.text.trim(), payment: _payment);
    _timer?.cancel();
    HapticFeedback.heavyImpact();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => TicketScreen(booking: booking, celebrate: true)),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sel = widget.selection;
    final mm = (_left ~/ 60).toString().padLeft(2, '0');
    final ss = (_left % 60).toString().padLeft(2, '0');
    final urgent = _left < 120;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        title: const Text('Checkout', style: T.headline),
        flexibleSpace: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_theme.accent.withValues(alpha: 0.18), AppColors.bg]))),
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: (urgent ? AppColors.danger : Colors.white).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              Icon(Icons.timer_outlined, size: 15, color: urgent ? AppColors.danger : Colors.white),
              const SizedBox(width: 4),
              Text('$mm:$ss', style: TextStyle(fontFeatures: const [FontFeature.tabularFigures()], fontWeight: FontWeight.w700, color: urgent ? AppColors.danger : Colors.white)),
            ]),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.of(context).padding.bottom + 110),
        children: [
          const StepHeader(step: 4, title: 'Review & pay', subtitle: 'Seats are held for you for 10 minutes'),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(22)),
            child: Column(
              children: [
                SizedBox(height: 110, child: Poster(concert: sel.concert, radius: 22, showTitle: false)),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sel.concert.artist, style: T.title),
                      const SizedBox(height: 2),
                      Text('${sel.concert.date} · ${sel.concert.time} · ${sel.concert.venue}', style: T.dim),
                      const Divider(height: 28, color: AppColors.line),
                      Row(children: [
                        CategoryDot(color: sel.category.color, size: 12),
                        const SizedBox(width: 10),
                        Expanded(child: Text('${sel.category.name} · ${sel.zoneName}', style: T.headline)),
                      ]),
                      const SizedBox(height: 6),
                      Text(sel.seatSummary, style: T.dim),
                      const Divider(height: 28, color: AppColors.line),
                      _line('${sel.count} × ${rupiah(sel.category.price)}', rupiah(sel.subtotal)),
                      _line('Service fee (5%)', rupiah(sel.fee)),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(children: [
                          const Expanded(child: Text('Total', style: T.headline)),
                          RollingPrice(value: sel.total, style: T.headline.copyWith(color: _theme.accent)),
                        ]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text('TICKET HOLDER', style: T.label),
          const SizedBox(height: 10),
          TextField(controller: _name, textInputAction: TextInputAction.next, decoration: fieldDecoration('Full name')),
          const SizedBox(height: 10),
          TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: fieldDecoration('Email for your e-ticket')),
          const SizedBox(height: 22),
          Text('PAYMENT', style: T.label),
          const SizedBox(height: 10),
          for (final m in methods)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Pressable(
                scale: 0.97,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _payment = m.name);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _payment == m.name ? _theme.accent : Colors.transparent, width: 1.4),
                  ),
                  child: Row(children: [
                    Icon(m.icon, color: Colors.white, size: 22),
                    const SizedBox(width: 12),
                    Expanded(child: Text(m.name, style: T.body)),
                    Icon(_payment == m.name ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: _payment == m.name ? _theme.accent : AppColors.textDim),
                  ]),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text('Demo app — no real payment is made.', style: T.dim.copyWith(fontSize: 12)),
        ],
      ),
      bottomSheet: Container(
        color: AppColors.bg,
        padding: EdgeInsets.fromLTRB(16, 10, 16, MediaQuery.of(context).padding.bottom + 12),
        child: _paying
            ? SizedBox(height: 56, child: Center(child: CircularProgressIndicator(color: _theme.accent)))
            : PrimaryButton(
                label: 'Pay $_payment',
                trailing: rupiah(sel.total),
                color: _theme.accent,
                foreground: _theme.onAccent,
                onPressed: _valid ? _pay : null,
              ),
      ),
    );
  }

  Widget _line(String a, String b, {bool bold = false}) {
    final style = bold ? T.headline : T.body.copyWith(color: AppColors.textDim);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [Expanded(child: Text(a, style: style)), Text(b, style: style)]),
    );
  }
}

class _Method {
  const _Method(this.name, this.icon);

  final String name;
  final IconData icon;
}

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/concert_theme.dart';
import '../ui/theme.dart';
import '../ui/widgets/confetti.dart';
import '../ui/widgets/glass.dart';
import '../ui/widgets/tilt_card.dart';
import '../ui/widgets/poster.dart';
import '../ui/widgets/qr_code.dart';

/// E-ticket. When [celebrate] is true it plays a short success intro.
class TicketScreen extends StatefulWidget {
  const TicketScreen({super.key, required this.booking, this.celebrate = false});

  final Booking booking;
  final bool celebrate;

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700));
  late final ConcertTheme _theme = ConcertTheme(widget.booking.selection.concert);
  late final Animation<double> _successFade = CurvedAnimation(parent: _intro, curve: const Interval(0.6, 1));

  @override
  void initState() {
    super.initState();
    if (widget.celebrate) {
      _intro.forward();
    } else {
      _intro.value = 1;
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final sel = b.selection;
    final media = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          Positioned.fill(child: AuroraBackground(theme: _theme, intensity: 0.8)),
          ListView(
            padding: EdgeInsets.fromLTRB(20, media.padding.top + 8, 20, media.padding.bottom + 24),
            children: [
              Row(
                children: [
                  CircleIconButton(icon: Icons.close_rounded, onTap: () => Navigator.of(context).pop()),
                  const Spacer(),
                  if (widget.celebrate)
                    FadeTransition(
                      opacity: _successFade,
                      child: Row(children: [
                        const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                        const SizedBox(width: 6),
                        Text('Payment successful', style: T.headline.copyWith(color: AppColors.success, fontSize: 15)),
                      ]),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              // the "printer slot" the ticket slides out of
              if (widget.celebrate)
                Container(
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [BoxShadow(color: _theme.accent.withValues(alpha: 0.5), blurRadius: 18)],
                  ),
                ),
              AnimatedBuilder(
                  animation: _intro,
                  builder: (context, child) {
                    final t = Curves.easeOutCubic.transform(const Interval(0, 0.75).transform(_intro.value));
                    // clip only while printing, so the 3D tilt is never cut off afterwards
                    return ClipRect(
                      clipBehavior: t < 1 ? Clip.hardEdge : Clip.none,
                      child: FractionalTranslation(translation: Offset(0, -(1 - t)), child: child),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 30),
                    child: TiltCard(child: _ticket(b, sel)),
                  ),
              ),
              Text(
                'Show this QR at Gate ${sel.block == null ? 'F (Floor)' : _gate(sel.block!)}. Drag the ticket to see the hologram.',
                style: T.dim,
                textAlign: TextAlign.center,
              ),
            ],
          ),
          if (widget.celebrate)
            Positioned.fill(
              child: Confetti(colors: [_theme.accent, _theme.accent2, Colors.white, const Color(0xFFFFD166)]),
            ),
        ],
      ),
    );
  }

  String _gate(Block block) => String.fromCharCode(65 + (block.sector ~/ 2) % 8);

  Widget _ticket(Booking b, Selection sel) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: sel.concert.palette.first.withValues(alpha: 0.25), blurRadius: 40, offset: const Offset(0, 20))],
      ),
      child: Column(
        children: [
          SizedBox(height: 210, child: Poster(concert: sel.concert, radius: 28)),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Column(
              children: [
                Row(children: [
                  _info('DATE', sel.concert.date),
                  _info('DOORS', sel.concert.time),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  _info('ZONE', '${sel.category.name} · ${sel.zoneName}', color: sel.category.color),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  _info(sel.block == null ? 'ADMISSION' : 'SEATS', sel.block == null ? '${sel.quantity} × standing' : '${sel.block!.label} · ${sel.seats.map((s) => s.label).join(', ')}'),
                ]),
              ],
            ),
          ),
          _perforation(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
            child: Column(
              children: [
                FauxQr(data: b.code, size: 170),
                const SizedBox(height: 12),
                Text(b.code, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 3)),
                const SizedBox(height: 2),
                Text('${b.holder} · ${sel.count} ticket${sel.count > 1 ? 's' : ''}', style: T.dim),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(String label, String value, {Color? color}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: T.label.copyWith(fontSize: 10)),
          const SizedBox(height: 4),
          Row(children: [
            if (color != null) ...[CategoryDot(color: color, size: 9), const SizedBox(width: 6)],
            Flexible(child: Text(value, style: T.headline.copyWith(fontSize: 15))),
          ]),
        ],
      ),
    );
  }

  Widget _perforation() {
    return SizedBox(
      height: 28,
      child: Row(
        children: [
          Container(width: 14, height: 28, decoration: const BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.horizontal(right: Radius.circular(14)))),
          Expanded(
            child: LayoutBuilder(builder: (context, c) {
              final count = (c.maxWidth / 12).floor();
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(count, (_) => Container(width: 6, height: 1.5, color: AppColors.line)),
              );
            }),
          ),
          Container(width: 14, height: 28, decoration: const BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.horizontal(left: Radius.circular(14)))),
        ],
      ),
    );
  }
}

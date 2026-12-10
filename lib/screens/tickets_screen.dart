import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets/glass.dart';
import '../ui/widgets/poster.dart';
import '../ui/widgets/pressable.dart';
import 'ticket_screen.dart';

class TicketsScreen extends StatelessWidget {
  const TicketsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final media = MediaQuery.of(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(20, media.padding.top + 12, 20, media.padding.bottom + 100),
      children: [
        Text('YOUR WALLET', style: T.label),
        const SizedBox(height: 6),
        const Text('Tickets', style: T.display),
        const SizedBox(height: 22),
        if (state.bookings.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
            child: Column(children: [
              const Icon(Icons.confirmation_number_outlined, size: 40, color: AppColors.textDim),
              const SizedBox(height: 12),
              const Text('No tickets yet', style: T.headline),
              const SizedBox(height: 4),
              Text('Book a show and your e-ticket will appear here.', style: T.dim, textAlign: TextAlign.center),
            ]),
          ),
        for (final b in state.bookings)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Pressable(
              scale: 0.97,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TicketScreen(booking: b))),
              child: Container(
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(22)),
                child: Row(children: [
                  SizedBox(width: 96, height: 112, child: Poster(concert: b.selection.concert, radius: 22, showTitle: false)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.selection.concert.artist, style: T.headline),
                        const SizedBox(height: 2),
                        Text(b.selection.concert.date, style: T.dim),
                        const SizedBox(height: 8),
                        Row(children: [
                          CategoryDot(color: b.selection.category.color, size: 9),
                          const SizedBox(width: 6),
                          Flexible(child: Text('${b.selection.category.name} · ${b.selection.count} ticket${b.selection.count > 1 ? 's' : ''}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                        ]),
                      ],
                    ),
                  ),
                  const Padding(padding: EdgeInsets.only(right: 12), child: Icon(Icons.qr_code_2_rounded, color: Colors.white)),
                ]),
              ),
            ),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../data/concerts.dart';
import '../data/models.dart';
import '../data/stadium.dart';
import '../ui/concert_theme.dart';
import '../ui/theme.dart';
import '../ui/widgets/glass.dart';
import '../ui/widgets/poster.dart';
import 'seat_map/seat_map_screen.dart';

class EventScreen extends StatelessWidget {
  const EventScreen({super.key, required this.concert});

  final Concert concert;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          Positioned.fill(child: AuroraBackground(theme: ConcertTheme(concert), intensity: 0.5)),
          ListView(
            padding: EdgeInsets.only(bottom: media.padding.bottom + 110),
            children: [
              Hero(
                tag: 'poster-${concert.id}',
                child: Poster(concert: concert, radius: 0, height: media.size.height * 0.5),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      _chip(Icons.calendar_today_rounded, concert.date),
                      const SizedBox(width: 8),
                      _chip(Icons.schedule_rounded, concert.time),
                    ]),
                    const SizedBox(height: 10),
                    _chip(Icons.place_rounded, '${concert.venue}, ${concert.city}'),
                    const SizedBox(height: 22),
                    Text('About', style: T.title),
                    const SizedBox(height: 8),
                    Text(concert.description, style: T.body.copyWith(color: AppColors.textDim)),
                    const SizedBox(height: 26),
                    Text('Ticket categories', style: T.title),
                    const SizedBox(height: 12),
                    for (final c in Stadium.categories)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(children: [
                          CategoryDot(color: c.color, size: 12),
                          const SizedBox(width: 12),
                          Expanded(child: Text(c.name, style: T.body)),
                          if (c.standing) Text('Standing  ', style: T.dim.copyWith(fontSize: 12)),
                          Text(rupiah(c.price), style: T.headline.copyWith(fontSize: 15)),
                        ]),
                      ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            top: media.padding.top + 8,
            left: 16,
            child: CircleIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.of(context).pop()),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: media.padding.bottom + 12,
            child: PrimaryButton(
              color: ConcertTheme(concert).accent,
              foreground: ConcertTheme(concert).onAccent,
              label: 'Choose seats',
              trailing: 'from ${rupiah(priceFrom())}',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SeatMapScreen(concert: concert))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: AppColors.textDim),
        const SizedBox(width: 7),
        Flexible(child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

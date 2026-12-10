import 'package:flutter/material.dart';

import '../data/concerts.dart';
import '../data/models.dart';
import '../ui/theme.dart';
import '../ui/widgets/poster.dart';
import '../ui/widgets/pressable.dart';
import 'event_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Concert c) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EventScreen(concert: c)));

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final featured = concerts.first;
    final rest = concerts.skip(1).toList();
    return ListView(
      padding: EdgeInsets.fromLTRB(20, media.padding.top + 12, 20, media.padding.bottom + 100),
      children: [
        Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('JAKARTA · THIS SEASON', style: T.label),
                const SizedBox(height: 6),
                const Text('Tribune', style: T.display),
              ],
            ),
            const Spacer(),
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(21)),
              child: const Icon(Icons.search_rounded, color: Colors.white),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Pressable(
          scale: 0.97,
          onTap: () => _open(context, featured),
          child: Hero(
            tag: 'poster-${featured.id}',
            child: Poster(concert: featured, height: 420),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          const Icon(Icons.place_rounded, size: 15, color: AppColors.textDim),
          const SizedBox(width: 6),
          Expanded(child: Text('${featured.venue} · ${featured.date}', style: T.dim)),
        ]),
        const SizedBox(height: 30),
        const Text('Upcoming', style: T.title),
        const SizedBox(height: 14),
        for (final c in rest)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Pressable(
              scale: 0.97,
              onTap: () => _open(context, c),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(22)),
                child: Row(
                  children: [
                    SizedBox(
                      width: 92,
                      height: 92,
                      child: Hero(tag: 'poster-${c.id}', child: Poster(concert: c, radius: 16, showTitle: false)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.genre.toUpperCase(), style: T.label.copyWith(fontSize: 10)),
                          const SizedBox(height: 4),
                          Text(c.artist, style: T.headline),
                          Text(c.tour, style: T.dim),
                          const SizedBox(height: 6),
                          Text(c.date, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textDim),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

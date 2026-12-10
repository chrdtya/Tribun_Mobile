import 'package:flutter/material.dart';

import 'models.dart';
import 'stadium.dart';

/// Fictional line-up (portfolio demo).
const concerts = <Concert>[
  Concert(
    id: 'nova',
    artist: 'NOVA LUX',
    tour: 'Afterglow World Tour',
    date: 'Sat, 14 Mar 2026',
    time: '19:30',
    venue: Stadium.name,
    city: 'Jakarta',
    genre: 'Synth-pop',
    description:
        'Three hours of neon, lasers and the album that defined the year. NOVA LUX brings the Afterglow stage — a 60-metre LED canyon — to Jakarta for one night only.',
    palette: [Color(0xFFFF4D8D), Color(0xFF7B5CFF), Color(0xFF15122B)],
  ),
  Concert(
    id: 'arcade',
    artist: 'The Midnight Arcade',
    tour: 'Neon Static Live',
    date: 'Fri, 03 Apr 2026',
    time: '20:00',
    venue: Stadium.name,
    city: 'Jakarta',
    genre: 'Indie rock',
    description: 'Guitars, glitter and a crowd of fifty thousand singing every word. The Midnight Arcade return with their biggest show yet.',
    palette: [Color(0xFF26E0C4), Color(0xFF2B6BFF), Color(0xFF07141F)],
  ),
  Concert(
    id: 'aurora',
    artist: 'AURORA SKIES',
    tour: 'Northern Lights Edition',
    date: 'Sat, 25 Apr 2026',
    time: '19:00',
    venue: Stadium.name,
    city: 'Jakarta',
    genre: 'Electronic',
    description: 'An open-air electronic journey under a sky of drones and light. Expect a two-hour continuous set with a full orchestral finale.',
    palette: [Color(0xFF8CFFB0), Color(0xFF3E7BFF), Color(0xFF0B1426)],
  ),
  Concert(
    id: 'kaliandra',
    artist: 'Kaliandra',
    tour: 'Symphony Night',
    date: 'Sun, 17 May 2026',
    time: '18:30',
    venue: Stadium.name,
    city: 'Jakarta',
    genre: 'Pop · Orchestra',
    description: 'Indonesia\'s favourite voice with a 70-piece orchestra. A once-in-a-decade evening of ballads, strings and fireworks.',
    palette: [Color(0xFFFFC46B), Color(0xFFFF6B6B), Color(0xFF1F1210)],
  ),
];

int priceFrom() => Stadium.categories.map((c) => c.price).reduce((a, b) => a < b ? a : b);

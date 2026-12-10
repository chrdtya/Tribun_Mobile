import 'package:flutter/material.dart';

/// Ticket price category (shared colour from map → checkout → ticket).
class PriceCategory {
  const PriceCategory({required this.id, required this.name, required this.price, required this.color, this.standing = false});

  final String id;
  final String name;
  final int price;
  final Color color;
  final bool standing;
}

class Concert {
  const Concert({
    required this.id,
    required this.artist,
    required this.tour,
    required this.date,
    required this.time,
    required this.venue,
    required this.city,
    required this.genre,
    required this.description,
    required this.palette,
  });

  final String id;
  final String artist;
  final String tour;
  final String date;
  final String time;
  final String venue;
  final String city;
  final String genre;
  final String description;

  /// 3 colours used to paint the generative poster + stage lights.
  final List<Color> palette;
}

/// A seated stand (side + tier), made of several blocks.
class Stand {
  const Stand({required this.id, required this.name, required this.tier, required this.sectors, required this.categoryId});

  final String id;
  final String name;

  /// 0 = lower tier, 1 = upper tier
  final int tier;

  /// indices of the 16 ring sectors this stand covers
  final List<int> sectors;
  final String categoryId;
}

class Block {
  const Block({required this.id, required this.standId, required this.sector, required this.tier, required this.number});

  final String id;
  final String standId;
  final int sector;
  final int tier;

  /// e.g. 104, 212
  final int number;

  int get rows => tier == 0 ? 14 : 18;
  String get label => 'Block $number';
}

/// Standing zone on the pitch.
class FloorZone {
  const FloorZone({required this.id, required this.name, required this.categoryId, required this.rect, required this.capacity});

  final String id;
  final String name;
  final String categoryId;

  /// plan-space rectangle (metres)
  final Rect rect;
  final int capacity;
}

class Seat {
  const Seat({required this.id, required this.row, required this.number, required this.position});

  final String id;
  final int row;
  final int number;
  final Offset position;

  String get rowLetter => String.fromCharCode(65 + row);
  String get label => '$rowLetter$number';
}

/// What the user is buying (seats or standing qty).
class Selection {
  const Selection({
    required this.concert,
    required this.category,
    required this.zoneName,
    this.block,
    this.seats = const [],
    this.quantity = 0,
  });

  final Concert concert;
  final PriceCategory category;
  final String zoneName;
  final Block? block;
  final List<Seat> seats;
  final int quantity;

  int get count => seats.isNotEmpty ? seats.length : quantity;
  int get subtotal => category.price * count;
  int get fee => (subtotal * 0.05).round();
  int get total => subtotal + fee;

  String get seatSummary {
    if (seats.isEmpty) return '$quantity × ${category.name} (standing)';
    final labels = seats.map((s) => s.label).join(', ');
    return '${block?.label ?? ''} · Seat $labels';
  }
}

class Booking {
  const Booking({required this.code, required this.selection, required this.holder, required this.email, required this.payment, required this.createdAt});

  final String code;
  final Selection selection;
  final String holder;
  final String email;
  final String payment;
  final DateTime createdAt;
}

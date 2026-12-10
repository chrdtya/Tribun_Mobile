import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'models.dart';

/// Fictional venue: Arcadia National Stadium.
///
/// Geometry lives in "plan space" (metres, origin = centre of the pitch,
/// +x = east, +y = south). The seating bowl is three concentric ellipses
/// split into 16 equal sectors; the stage sits at the west end.
class Stadium {
  Stadium._();

  static const name = 'Arcadia National Stadium';

  // ── bowl ellipses (semi-axes a, b) ──────────────────────────────────────
  static const inner = Size(70, 50);
  static const mid = Size(92, 70);
  static const outer = Size(112, 88);

  // ── stand heights (z, metres) ───────────────────────────────────────────
  static const lowerZ = [1.5, 7.5];
  static const upperZ = [9.5, 17.0];

  static const pitch = Rect.fromLTRB(-52.5, -34, 52.5, 34);
  static const stage = Rect.fromLTRB(-52.5, -17, -40, 17);
  static const stageHeight = 7.0;

  static const sectorCount = 16;
  static const sectorSweep = 2 * math.pi / sectorCount;

  /// Sector behind the stage (blocked view → not sold).
  static const blockedSectors = {8};

  /// Centre angle of sector i (0 = east, clockwise because +y is south).
  static double sectorAngle(int i) => i * sectorSweep;

  // ── price categories ────────────────────────────────────────────────────
  static const categories = <PriceCategory>[
    PriceCategory(id: 'vip', name: 'VIP Floor', price: 4500000, color: Color(0xFFFF5C8A), standing: true),
    PriceCategory(id: 'fest', name: 'Festival', price: 2250000, color: Color(0xFFFF9F43), standing: true),
    PriceCategory(id: 'cat1', name: 'CAT 1', price: 3200000, color: Color(0xFF8B6CFF)),
    PriceCategory(id: 'cat2', name: 'CAT 2', price: 2600000, color: Color(0xFF4D9DFF)),
    PriceCategory(id: 'cat3', name: 'CAT 3', price: 1750000, color: Color(0xFF2ED3B7)),
    PriceCategory(id: 'cat4', name: 'CAT 4', price: 1100000, color: Color(0xFF9AA8BC)),
  ];

  static PriceCategory category(String id) => categories.firstWhere((c) => c.id == id);

  // ── stands ──────────────────────────────────────────────────────────────
  static const _sides = <String, List<int>>{
    'East': [15, 0, 1],
    'South': [2, 3, 4, 5, 6],
    'West': [7, 9],
    'North': [10, 11, 12, 13, 14],
  };

  static final List<Stand> stands = [
    for (final tier in [0, 1])
      for (final side in _sides.entries)
        Stand(
          id: '${side.key.toLowerCase()}-${tier == 0 ? 'lower' : 'upper'}',
          name: '${side.key} ${tier == 0 ? 'Lower' : 'Upper'}',
          tier: tier,
          sectors: side.value,
          categoryId: _categoryFor(side.key, tier),
        ),
  ];

  static String _categoryFor(String side, int tier) {
    final longSide = side == 'North' || side == 'South';
    if (tier == 0) return longSide ? 'cat1' : 'cat2';
    return longSide ? 'cat3' : 'cat4';
  }

  static Stand stand(String id) => stands.firstWhere((s) => s.id == id);

  static final List<Block> blocks = [
    for (final s in stands)
      for (final sector in s.sectors)
        Block(
          id: '${s.id}-$sector',
          standId: s.id,
          sector: sector,
          tier: s.tier,
          number: (s.tier == 0 ? 100 : 200) + sector + 1,
        ),
  ];

  static List<Block> blocksOf(String standId) => blocks.where((b) => b.standId == standId).toList();

  // ── floor (standing) ────────────────────────────────────────────────────
  static const floorZones = <FloorZone>[
    FloorZone(id: 'vip', name: 'VIP Floor', categoryId: 'vip', rect: Rect.fromLTRB(-38, -26, -14, 26), capacity: 2500),
    FloorZone(id: 'fest', name: 'Festival', categoryId: 'fest', rect: Rect.fromLTRB(-12, -31, 49, 31), capacity: 9000),
  ];

  static FloorZone floor(String id) => floorZones.firstWhere((f) => f.id == id);

  /// Plan-space centre of a block (middle of its sector, mid-depth).
  static Offset blockCenter(Block b) {
    final eIn = b.tier == 0 ? inner : mid;
    final eOut = b.tier == 0 ? mid : outer;
    return onEllipse(Size((eIn.width + eOut.width) / 2, (eIn.height + eOut.height) / 2), sectorAngle(b.sector));
  }

  /// Plan-space centre of a stand.
  static Offset standCenter(Stand s) {
    final list = blocksOf(s.id).map(blockCenter).toList();
    var sum = Offset.zero;
    for (final o in list) {
      sum += o;
    }
    return sum / list.length.toDouble();
  }

  /// Direction (radians) from the pitch centre toward a stand.
  static double standAngle(Stand s) {
    final c = standCenter(s);
    return math.atan2(c.dy, c.dx);
  }

  /// Point on ellipse [e] at angle [t].
  static Offset onEllipse(Size e, double t) => Offset(e.width * math.cos(t), e.height * math.sin(t));

  // ── seats inside a block ────────────────────────────────────────────────
  /// Seat layout in local canvas units. Rows curve gently toward the stage.
  static final Map<String, List<Seat>> _layoutCache = {};

  static List<Seat> seatLayout(Block block) => _layoutCache.putIfAbsent(block.id, () => _buildSeats(block));

  static List<Seat> _buildSeats(Block block) {
    const pitchX = 26.0; // horizontal spacing
    const pitchY = 30.0; // row spacing
    final rows = block.rows;
    final base = block.tier == 0 ? 14 : 16;
    final maxSeats = base + rows - 1;
    final width = maxSeats * pitchX;
    final seats = <Seat>[];
    for (var r = 0; r < rows; r++) {
      final n = base + r;
      final rowWidth = n * pitchX;
      for (var i = 0; i < n; i++) {
        final x = (width - rowWidth) / 2 + i * pitchX + pitchX / 2 + 40;
        final dx = (x - 40 - width / 2) / (width / 2); // -1..1
        final y = 90 + r * pitchY + dx * dx * 26; // curve
        seats.add(Seat(id: '${block.id}-$r-$i', row: r, number: i + 1, position: Offset(x, y)));
      }
    }
    return seats;
  }

  static Size seatCanvasSize(Block block) {
    final base = block.tier == 0 ? 14 : 16;
    final maxSeats = base + block.rows - 1;
    return Size(maxSeats * 26.0 + 80, 90 + block.rows * 30.0 + 60);
  }
}

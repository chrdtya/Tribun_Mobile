import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../data/models.dart';
import '../data/stadium.dart';

/// App-wide state: bookings + seat availability. No backend — everything is
/// generated deterministically so the same seats are always "sold".
class AppState extends ChangeNotifier {
  final List<Booking> bookings = [];
  final Map<String, Set<String>> _bookedSeats = {};
  final Map<String, Set<String>> _soldCache = {};

  String _key(Concert c, Block b) => '${c.id}|${b.id}';

  /// Seats already taken in a block (simulated sales + own bookings).
  Set<String> takenSeats(Concert concert, Block block) {
    final key = _key(concert, block);
    final sold = _soldCache.putIfAbsent(key, () {
      final rand = math.Random(key.hashCode);
      // front rows & central blocks sell faster
      final seats = Stadium.seatLayout(block);
      final out = <String>{};
      for (final s in seats) {
        final rowFactor = 1 - s.row / block.rows; // 1 front → 0 back
        final p = 0.25 + rowFactor * 0.45;
        if (rand.nextDouble() < p) out.add(s.id);
      }
      return out;
    });
    return {...sold, ...?_bookedSeats[key]};
  }

  /// 0..1 share of seats still available.
  double availability(Concert concert, Block block) {
    final total = Stadium.seatLayout(block).length;
    return 1 - takenSeats(concert, block).length / total;
  }

  double standAvailability(Concert concert, Stand stand) {
    final blocks = Stadium.blocksOf(stand.id);
    if (blocks.isEmpty) return 0;
    return blocks.map((b) => availability(concert, b)).reduce((a, b) => a + b) / blocks.length;
  }

  Booking confirm({required Selection selection, required String holder, required String email, required String payment}) {
    final code = 'TRB-${(DateTime.now().millisecondsSinceEpoch % 1000000).toString().padLeft(6, '0')}';
    final booking = Booking(code: code, selection: selection, holder: holder, email: email, payment: payment, createdAt: DateTime.now());
    bookings.insert(0, booking);
    final block = selection.block;
    if (block != null) {
      _bookedSeats.putIfAbsent(_key(selection.concert, block), () => <String>{}).addAll(selection.seats.map((s) => s.id));
    }
    notifyListeners();
    return booking;
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState super.notifier, required super.child});

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found');
    return scope!.notifier!;
  }
}

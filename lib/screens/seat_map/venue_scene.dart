import 'package:flutter/widgets.dart';

import '../../data/models.dart';
import 'camera.dart';
import 'stadium_layout.dart';
import 'stadium_painter.dart';

/// A seat flying from the map to the bottom button.
class Flyer {
  Flyer(this.from, this.startedAt, this.color);

  final Offset from;
  final double startedAt;
  final Color color;
}

/// Everything that changes every frame lives here (not in widget state),
/// so painters repaint at 60 fps without rebuilding the widget tree.
class VenueScene extends ChangeNotifier {
  VenueScene(this.concert);

  final Concert concert;

  double time = 0;
  VenueCamera camera = VenueCamera.overview;
  MapMode mode = MapMode.stand;
  String? stand;
  String? block;
  String? floor;
  Map<String, double> availability = const {};

  /// 0 → 1 while the perspective seat layer fades in
  double seatsVisible = 0;

  /// 0 → 1 drives the row-by-row wave when seats appear
  double seatsIntro = 0;

  /// pan/zoom of the seat layer
  double seatZoom = 1.8;
  Offset seatPan = Offset.zero;

  final Map<String, double> selectedAt = {};
  final List<Flyer> flyers = [];

  /// set by the painter each frame, reused for hit-testing
  StadiumLayout? layout;

  void tick() => notifyListeners();
}

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/stadium.dart';
import '../../state/app_state.dart';
import '../../ui/concert_theme.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/glass.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/rolling_price.dart';
import '../checkout_screen.dart';
import 'camera.dart';
import 'mini_map.dart';
import 'seat_layer.dart';
import 'seat_projection.dart';
import 'stadium_painter.dart';
import 'venue_scene.dart';
import 'view_preview.dart';

enum _Stage { overview, stand, blocks, seats }

/// Steps 1–3 in ONE canvas: stadium → stand → block → seats.
/// The camera flies between them; nothing is a page change.
class SeatMapScreen extends StatefulWidget {
  const SeatMapScreen({super.key, required this.concert});

  final Concert concert;

  @override
  State<SeatMapScreen> createState() => _SeatMapScreenState();
}

class _SeatMapScreenState extends State<SeatMapScreen> with TickerProviderStateMixin {
  static const _maxSeats = 6;
  static const _panelReserve = 236.0;

  late final VenueScene _scene = VenueScene(widget.concert);
  late final ConcertTheme _theme = ConcertTheme(widget.concert);
  late final Ticker _ticker;
  late final AnimationController _bump = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  _Stage _stage = _Stage.overview;
  final List<Seat> _selected = [];
  Size _size = Size.zero;
  EdgeInsets _safe = EdgeInsets.zero;

  // camera flight
  VenueCamera? _camFrom;
  VenueCamera? _camTo;
  double _camStart = 0;
  double _camDur = 0.9;
  VoidCallback? _onArrive;

  // seat layer
  double _seatsTarget = 0;
  double? _introStart;
  Offset? _panTarget;

  // gestures
  Offset? _downPos;
  VenueCamera _gestureCam = VenueCamera.overview;
  double _gestureZoom = 1;
  bool _dragSelecting = false;
  bool _dragAdds = true;
  final Set<String> _dragTouched = {};
  Seat? _loupeSeat;
  Offset? _loupePos;
  Seat? _previewSeat;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _bump.dispose();
    _scene.dispose();
    super.dispose();
  }

  // ── frame loop ──────────────────────────────────────────────────────────
  void _onTick(Duration elapsed) {
    final t = elapsed.inMicroseconds / 1e6;
    _scene.time = t;

    final to = _camTo;
    final from = _camFrom;
    if (to != null && from != null) {
      final p = ((t - _camStart) / _camDur).clamp(0.0, 1.0);
      _scene.camera = VenueCamera.lerp(from, to, Curves.easeInOutCubic.transform(p));
      if (p >= 1) {
        _camTo = null;
        final cb = _onArrive;
        _onArrive = null;
        cb?.call();
      }
    }

    final dv = _seatsTarget - _scene.seatsVisible;
    _scene.seatsVisible = dv.abs() < 0.002 ? _seatsTarget : _scene.seatsVisible + dv * 0.16;
    final introStart = _introStart;
    if (introStart != null) _scene.seatsIntro = ((t - introStart) / 1.5).clamp(0.0, 1.0);

    final pan = _panTarget;
    if (pan != null) {
      _scene.seatPan = Offset.lerp(_scene.seatPan, pan, 0.14)!;
      if ((_scene.seatPan - pan).distance < 0.5) _panTarget = null;
    }

    _scene.flyers.removeWhere((f) => t - f.startedAt > 0.6);
    _scene.tick();
  }

  void _flyTo(VenueCamera target, {double duration = 0.95, VoidCallback? onArrive}) {
    _camFrom = _scene.camera;
    _camTo = target;
    _camStart = _scene.time;
    _camDur = duration;
    _onArrive = onArrive;
  }

  // ── geometry helpers ────────────────────────────────────────────────────
  Rect get _seatRegion => Rect.fromLTRB(0, _size.height * 0.27, _size.width, _size.height - _panelReserve - _safe.bottom);

  Offset get _flyTarget => Offset(_size.width / 2, _size.height - _safe.bottom - 40);

  Block? get _block => _scene.block == null ? null : Stadium.blocks.firstWhere((b) => b.id == _scene.block);

  SeatProjection? _projection() {
    final b = _block;
    if (b == null) return null;
    return SeatProjection(region: _seatRegion, block: b, zoom: _scene.seatZoom, pan: _scene.seatPan);
  }

  Set<String> _taken() {
    final b = _block;
    if (b == null) return const {};
    return AppScope.of(context).takenSeats(widget.concert, b);
  }

  // ── navigation between stages ───────────────────────────────────────────
  void _selectStand(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      _stage = _Stage.stand;
      _scene
        ..stand = id
        ..floor = null
        ..block = null
        ..mode = MapMode.stand;
    });
    _flyTo(VenueCamera.forStand(Stadium.stand(id), _scene.camera));
  }

  void _selectFloor(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      _stage = _Stage.stand;
      _scene
        ..floor = id
        ..stand = null
        ..block = null
        ..mode = MapMode.stand;
    });
    _flyTo(VenueCamera.forFloor(Stadium.floor(id), _scene.camera));
  }

  void _toOverview() {
    setState(() {
      _stage = _Stage.overview;
      _scene
        ..stand = null
        ..floor = null
        ..block = null
        ..mode = MapMode.stand;
    });
    _flyTo(VenueCamera.overview, duration: 1.1);
  }

  void _showBlocks() {
    HapticFeedback.lightImpact();
    setState(() {
      _stage = _Stage.blocks;
      _scene.mode = MapMode.block;
    });
  }

  void _selectBlock(String id) {
    HapticFeedback.selectionClick();
    setState(() => _scene.block = id);
  }

  void _enterSeats({bool autoBest = false}) {
    final b = _block;
    if (b == null) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _stage = _Stage.seats;
      _scene.mode = MapMode.block;
      _selected.clear();
      _scene.selectedAt.clear();
      _scene.seatsIntro = 0;
      _scene.seatPan = Offset.zero;
      _scene.seatZoom = SeatProjection.comfortableZoom(_seatRegion, b);
    });
    _flyTo(VenueCamera.forBlock(b, _scene.camera), duration: 1.25, onArrive: () {
      _seatsTarget = 1;
      _introStart = _scene.time;
      HapticFeedback.lightImpact();
      if (autoBest) Future<void>.delayed(const Duration(milliseconds: 1100), _bestAvailable);
    });
  }

  void _exitSeats() {
    final standId = _scene.stand;
    setState(() {
      _stage = _Stage.blocks;
      _selected.clear();
      _scene.selectedAt.clear();
      _seatsTarget = 0;
      _introStart = null;
      _scene.seatsIntro = 0;
    });
    if (standId != null) _flyTo(VenueCamera.forStand(Stadium.stand(standId), _scene.camera));
  }

  void _back() {
    switch (_stage) {
      case _Stage.seats:
        _exitSeats();
      case _Stage.blocks:
        setState(() {
          _stage = _Stage.stand;
          _scene
            ..mode = MapMode.stand
            ..block = null;
        });
      case _Stage.stand:
        _toOverview();
      case _Stage.overview:
        Navigator.of(context).pop();
    }
  }

  // ── seat selection ──────────────────────────────────────────────────────
  bool _isSelected(Seat s) => _selected.any((x) => x.id == s.id);

  void _addSeat(Seat seat, Offset screenPos) {
    if (_isSelected(seat)) return;
    if (_selected.length >= _maxSeats) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Maximum 6 seats per order'), behavior: SnackBarBehavior.floating));
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _selected.add(seat));
    _scene.selectedAt[seat.id] = _scene.time;
    _scene.flyers.add(Flyer(screenPos, _scene.time, _theme.accent));
    Future<void>.delayed(const Duration(milliseconds: 540), () {
      if (mounted) _bump.forward(from: 0);
    });
  }

  void _removeSeat(Seat seat) {
    HapticFeedback.selectionClick();
    setState(() => _selected.removeWhere((x) => x.id == seat.id));
    _scene.selectedAt.remove(seat.id);
  }

  void _toggleSeatAt(Offset pos) {
    final proj = _projection();
    if (proj == null) return;
    final i = proj.hit(pos);
    if (i == null) return;
    final seat = proj.seats[i];
    if (_taken().contains(seat.id)) {
      HapticFeedback.heavyImpact();
      return;
    }
    if (_isSelected(seat)) {
      _removeSeat(seat);
    } else {
      _addSeat(seat, proj.centers[i]);
    }
  }

  /// Contiguous seats closest to the front-centre.
  List<Seat> _findBest(Block block, int n) {
    final taken = _taken();
    final byRow = <int, List<Seat>>{};
    for (final s in Stadium.seatLayout(block)) {
      byRow.putIfAbsent(s.row, () => []).add(s);
    }
    for (var r = 0; r < block.rows; r++) {
      final row = byRow[r] ?? const <Seat>[];
      List<Seat>? best;
      var bestScore = double.infinity;
      for (var i = 0; i + n <= row.length; i++) {
        final window = row.sublist(i, i + n);
        if (window.any((s) => taken.contains(s.id))) continue;
        final mid = (i + n / 2) - row.length / 2;
        final score = mid.abs();
        if (score < bestScore) {
          bestScore = score;
          best = window;
        }
      }
      if (best != null) return best;
    }
    return const [];
  }

  Future<void> _bestAvailable() async {
    final b = _block;
    if (b == null || !mounted) return;
    final n = _selected.isEmpty ? 2 : _selected.length;
    final pick = _findBest(b, n);
    if (pick.isEmpty) return;
    setState(() => _selected.clear());
    _scene.selectedAt.clear();

    // glide the seat layer so the picked seats are centred
    final proj = _projection();
    if (proj != null) {
      final idx = proj.seats.indexWhere((s) => s.id == pick[pick.length ~/ 2].id);
      if (idx >= 0) {
        final regionCenter = _seatRegion.center;
        _panTarget = _scene.seatPan + Offset(regionCenter.dx - proj.centers[idx].dx, (regionCenter.dy - proj.centers[idx].dy) * 0.5);
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 380));
    for (final seat in pick) {
      if (!mounted) return;
      final p = _projection();
      final i = p?.seats.indexWhere((s) => s.id == seat.id) ?? -1;
      _addSeat(seat, (p != null && i >= 0) ? p.centers[i] : _seatRegion.center);
      await Future<void>.delayed(const Duration(milliseconds: 160));
    }
  }

  /// From a stand: fly into its best block and auto-pick seats.
  void _bestInStand() {
    final standId = _scene.stand;
    if (standId == null) return;
    final stand = Stadium.stand(standId);
    final state = AppScope.of(context);
    final centreAngle = Stadium.standAngle(stand);
    Block? best;
    var bestScore = -double.infinity;
    for (final b in Stadium.blocksOf(standId)) {
      final avail = state.availability(widget.concert, b);
      if (avail < 0.05) continue;
      var d = (Stadium.sectorAngle(b.sector) - centreAngle).abs();
      if (d > 3.14159) d = 6.28318 - d;
      final score = avail - d * 0.35;
      if (score > bestScore) {
        bestScore = score;
        best = b;
      }
    }
    if (best == null) return;
    setState(() {
      _stage = _Stage.blocks;
      _scene
        ..mode = MapMode.block
        ..block = best!.id;
    });
    _enterSeats(autoBest: true);
  }

  // ── gestures ────────────────────────────────────────────────────────────
  void _onTapUp(TapUpDetails d) {
    final pos = d.localPosition;
    if (_stage == _Stage.seats) {
      _toggleSeatAt(pos);
      return;
    }
    final layout = _scene.layout;
    if (layout == null) return;
    if (_stage == _Stage.blocks && _scene.stand != null) {
      final hit = layout.hitBlock(pos, _scene.stand!);
      if (hit != null) {
        _selectBlock(hit);
        return;
      }
    }
    final hit = layout.hitStandOrFloor(pos);
    if (hit == null) {
      if (_stage != _Stage.overview) _toOverview();
      return;
    }
    if (hit.startsWith('floor:')) {
      _selectFloor(hit.substring(6));
    } else if (hit != _scene.stand || _stage == _Stage.overview) {
      _selectStand(hit);
    }
  }

  void _onScaleStart(ScaleStartDetails d) {
    _gestureCam = _scene.camera;
    _gestureZoom = _scene.seatZoom;
    _panTarget = null;
    if (_stage == _Stage.seats && d.pointerCount == 1) {
      final proj = _projection();
      final start = _downPos ?? d.localFocalPoint;
      final i = proj?.hit(start);
      if (proj != null && i != null && !_taken().contains(proj.seats[i].id)) {
        _dragSelecting = true;
        _dragTouched.clear();
        _dragAdds = !_isSelected(proj.seats[i]);
        _dragOver(start);
      }
    }
  }

  void _dragOver(Offset pos) {
    final proj = _projection();
    if (proj == null) return;
    final i = proj.hit(pos);
    setState(() {
      _loupePos = pos;
      _loupeSeat = i == null ? null : proj.seats[i];
    });
    if (i == null) return;
    final seat = proj.seats[i];
    if (_dragTouched.contains(seat.id) || _taken().contains(seat.id)) return;
    _dragTouched.add(seat.id);
    if (_dragAdds) {
      _addSeat(seat, proj.centers[i]);
    } else if (_isSelected(seat)) {
      _removeSeat(seat);
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (_dragSelecting) {
      _dragOver(d.localFocalPoint);
      return;
    }
    if (_stage == _Stage.seats) {
      if (d.pointerCount >= 2) _scene.seatZoom = (_gestureZoom * d.scale).clamp(1.0, 4.0);
      _scene.seatPan += d.focalPointDelta;
      return;
    }
    final layout = _scene.layout;
    if (layout == null) return;
    _camTo = null; // user takes over the camera
    final delta = layout.screenDeltaToPlan(d.focalPointDelta);
    var focus = _scene.camera.focus - delta;
    if (focus.distance > 110) focus = focus / focus.distance * 110;
    _scene.camera = _scene.camera.copyWith(
      focus: focus,
      zoom: (_gestureCam.zoom * d.scale).clamp(0.8, 4.0),
    );
  }

  void _onScaleEnd(ScaleEndDetails d) {
    if (_dragSelecting || _loupePos != null) {
      setState(() {
        _dragSelecting = false;
        _loupePos = null;
        _loupeSeat = null;
      });
    }
    _downPos = null;
  }

  void _onLongPress(Offset pos) {
    if (_stage != _Stage.seats) return;
    final proj = _projection();
    final i = proj?.hit(pos);
    if (proj == null || i == null) return;
    final seat = proj.seats[i];
    if (seat.id != _previewSeat?.id) {
      HapticFeedback.mediumImpact();
      setState(() => _previewSeat = seat);
    }
  }

  // ── build ───────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    _scene.availability = {for (final b in Stadium.blocks) b.id: state.availability(widget.concert, b)};
    final media = MediaQuery.of(context);
    _safe = media.padding;
    final block = _block;
    final taken = _taken();
    final stand = _scene.stand == null ? null : Stadium.stand(_scene.stand!);
    final catColor = stand == null ? _theme.accent : Stadium.category(stand.categoryId).color;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: LayoutBuilder(builder: (context, constraints) {
        _size = constraints.biggest;
        return Stack(
          children: [
            Positioned.fill(child: AuroraBackground(theme: _theme, intensity: 0.55)),
            Positioned.fill(
              child: Listener(
                onPointerDown: (e) => _downPos = e.localPosition,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: _onTapUp,
                  onScaleStart: _onScaleStart,
                  onScaleUpdate: _onScaleUpdate,
                  onScaleEnd: _onScaleEnd,
                  onLongPressStart: (d) => _onLongPress(d.localPosition),
                  onLongPressMoveUpdate: (d) => _onLongPress(d.localPosition),
                  onLongPressEnd: (_) => setState(() => _previewSeat = null),
                  child: Stack(
                    children: [
                      Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: StadiumPainter(scene: _scene)))),
                      Positioned.fill(
                        child: CustomPaint(
                          painter: SeatLayerPainter(
                            scene: _scene,
                            region: _seatRegion,
                            block: block,
                            taken: taken,
                            selected: _selected.map((s) => s.id).toSet(),
                            color: catColor,
                            flyTarget: _flyTarget,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _topBar(media, block, catColor),
            if (_loupePos != null) ..._loupe(_loupePos!, catColor),
            if (_previewSeat != null && block != null) _preview(block, _previewSeat!),
            Positioned(
              left: 12,
              right: 12,
              bottom: media.padding.bottom + 12,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(anim), child: child),
                ),
                child: _panel(state),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _topBar(MediaQueryData media, Block? block, Color catColor) {
    return Positioned(
      top: media.padding.top + 8,
      left: 16,
      right: 16,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: _back),
          const SizedBox(width: 12),
          Expanded(
            child: Glass(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              radius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _stage == _Stage.seats && block != null ? '${Stadium.stand(block.standId).name} · ${block.label}' : widget.concert.artist,
                    style: T.headline.copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text('${widget.concert.date} · ${widget.concert.time}', style: T.dim.copyWith(fontSize: 12)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _stage == _Stage.seats && block != null
                ? Glass(key: const ValueKey('mini'), padding: const EdgeInsets.all(6), radius: 16, child: MiniMap(block: block, color: catColor))
                : CircleIconButton(key: const ValueKey('reset'), icon: Icons.center_focus_strong_rounded, onTap: _toOverview),
          ),
        ],
      ),
    );
  }

  List<Widget> _loupe(Offset pos, Color color) {
    const size = 112.0;
    const lift = 118.0;
    final above = pos.dy - lift - size / 2 > _safe.top + 60;
    final center = Offset(pos.dx.clamp(size / 2 + 8, _size.width - size / 2 - 8), above ? pos.dy - lift : pos.dy + lift);
    final seat = _loupeSeat;
    final stand = _block == null ? null : Stadium.stand(_block!.standId);
    final price = stand == null ? 0 : Stadium.category(stand.categoryId).price;
    return [
      Positioned(
        left: center.dx - size / 2,
        top: center.dy - size / 2,
        child: IgnorePointer(
          child: RawMagnifier(
            size: const Size(size, size),
            magnificationScale: 2.2,
            focalPointOffset: Offset(pos.dx - center.dx, pos.dy - center.dy),
            decoration: MagnifierDecoration(
              shape: CircleBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.9), width: 2)),
              shadows: [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 24)],
            ),
          ),
        ),
      ),
      if (seat != null)
        Positioned(
          left: center.dx - 90,
          width: 180,
          top: center.dy + (above ? size / 2 + 8 : -size / 2 - 38),
          child: IgnorePointer(
            child: Center(
              child: Glass(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                radius: 12,
                opacity: 0.85,
                child: Text('Row ${seat.rowLetter} · Seat ${seat.number} · ${rupiah(price)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ),
    ];
  }

  Widget _preview(Block block, Seat seat) {
    return Positioned(
      left: 16,
      right: 16,
      top: _safe.top + 70,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.9, end: 1),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          builder: (context, s, child) => Transform.scale(scale: s, child: child),
          child: Glass(
            opacity: 0.85,
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, c) => ViewPreview(block: block, seat: seat, palette: widget.concert.palette, size: Size(c.maxWidth, c.maxWidth * 0.52)),
                ),
                const SizedBox(height: 8),
                Text('View from Row ${seat.rowLetter}, Seat ${seat.number}', style: T.headline.copyWith(fontSize: 15)),
                Text('${block.label} · illustrative', style: T.dim.copyWith(fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── bottom panel ────────────────────────────────────────────────────────
  Widget _panel(AppState state) {
    if (_stage == _Stage.seats && _block != null) return _seatsPanel();
    if (_stage == _Stage.blocks && _scene.stand != null) return _blocksPanel(state);
    if (_stage == _Stage.stand && _scene.floor != null) return _floorPanel();
    if (_stage == _Stage.stand && _scene.stand != null) return _standPanel(state);
    return _legendPanel();
  }

  Widget _legendPanel() {
    return Glass(
      key: const ValueKey('legend'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const StepHeader(step: 1, title: 'Choose a stand', subtitle: 'Tap a stand or the floor · drag & pinch to explore'),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in Stadium.categories)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CategoryDot(color: c.color, size: 9),
                      const SizedBox(width: 7),
                      Text(c.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 6),
                      Text(_short(c.price), style: T.dim.copyWith(fontSize: 12)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _floorPanel() {
    final zone = Stadium.floor(_scene.floor!);
    final cat = Stadium.category(zone.categoryId);
    return Glass(
      key: ValueKey('floor-${zone.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const StepHeader(step: 1, title: 'Standing zone'),
          const SizedBox(height: 14),
          _zoneRow(cat.color, zone.name, 'Standing · free position', cat.price),
          const SizedBox(height: 14),
          PrimaryButton(label: 'Choose quantity', color: _theme.accent, foreground: _theme.onAccent, onPressed: () => _openFloor(zone)),
        ],
      ),
    );
  }

  Widget _standPanel(AppState state) {
    final stand = Stadium.stand(_scene.stand!);
    final cat = Stadium.category(stand.categoryId);
    final avail = state.standAvailability(widget.concert, stand);
    return Glass(
      key: ValueKey('stand-${stand.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const StepHeader(step: 1, title: 'Choose a stand'),
          const SizedBox(height: 14),
          _zoneRow(cat.color, stand.name, '${cat.name} · ${(avail * 100).round()}% available', cat.price),
          const SizedBox(height: 14),
          Row(
            children: [
              _GhostButton(icon: Icons.auto_awesome_rounded, label: 'Best seats', onTap: _bestInStand),
              const SizedBox(width: 10),
              Expanded(child: PrimaryButton(label: 'See blocks', color: _theme.accent, foreground: _theme.onAccent, onPressed: _showBlocks)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _blocksPanel(AppState state) {
    final stand = Stadium.stand(_scene.stand!);
    final cat = Stadium.category(stand.categoryId);
    final block = _block;
    final avail = block == null ? 0.0 : state.availability(widget.concert, block);
    return Glass(
      key: ValueKey('blocks-${stand.id}-${block?.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          StepHeader(step: 2, title: 'Choose a block', subtitle: block == null ? 'Tap a numbered block in ${stand.name}' : null),
          if (block != null) ...[
            const SizedBox(height: 14),
            _zoneRow(cat.color, '${stand.name} · ${block.label}', '${(avail * 100).round()}% seats left · ${block.rows} rows', cat.price),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Enter block',
              color: _theme.accent,
              foreground: _theme.onAccent,
              onPressed: avail > 0.02 ? () => _enterSeats() : null,
            ),
          ],
        ],
      ),
    );
  }

  Widget _seatsPanel() {
    final block = _block!;
    final stand = Stadium.stand(block.standId);
    final cat = Stadium.category(stand.categoryId);
    final total = cat.price * _selected.length;
    return Glass(
      key: const ValueKey('seats'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          StepHeader(
            step: 3,
            title: 'Choose your seats',
            subtitle: _selected.isEmpty ? 'Tap or drag across seats · hold to preview the view' : 'Seat ${_selected.map((s) => s.label).join(', ')}',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _legend(cat.color, 'Free'),
              const SizedBox(width: 12),
              _legend(Colors.white, 'Yours'),
              const SizedBox(width: 12),
              _legend(const Color(0xFF2B303B), 'Taken'),
              const Spacer(),
              _GhostButton(icon: Icons.auto_awesome_rounded, label: 'Best available', compact: true, onTap: _bestAvailable),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: _bump,
            builder: (context, child) {
              final v = _bump.value;
              final s = 1 + 0.06 * (v < 0.5 ? v * 2 : (1 - v) * 2);
              return Transform.scale(scale: s, child: child);
            },
            child: PrimaryButton(
              label: _selected.isEmpty ? 'Select seats' : '${_selected.length} ticket${_selected.length > 1 ? 's' : ''}',
              color: _theme.accent,
              foreground: _theme.onAccent,
              trailingWidget: _selected.isEmpty
                  ? null
                  : RollingPrice(value: total, style: TextStyle(color: _theme.onAccent, fontSize: 15, fontWeight: FontWeight.w700)),
              onPressed: _selected.isEmpty
                  ? null
                  : () {
                      final sorted = [..._selected]..sort((a, b) => a.row != b.row ? a.row.compareTo(b.row) : a.number.compareTo(b.number));
                      final selection = Selection(concert: widget.concert, category: cat, zoneName: stand.name, block: block, seats: sorted);
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => CheckoutScreen(selection: selection))).then((_) {
                        if (mounted) setState(() {}); // refresh availability after booking
                      });
                    },
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 5),
        Text(label, style: T.dim.copyWith(fontSize: 12)),
      ],
    );
  }

  String _short(int price) {
    final m = price / 1000000;
    return m >= 1 ? '${m.toStringAsFixed(m == m.roundToDouble() ? 0 : 2)} jt' : '${price ~/ 1000} rb';
  }

  Widget _zoneRow(Color color, String title, String subtitle, int price) {
    return Row(
      children: [
        CategoryDot(color: color, size: 14),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: T.headline),
              const SizedBox(height: 2),
              Text(subtitle, style: T.dim),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(rupiah(price), style: T.headline.copyWith(fontSize: 15)),
            Text('per ticket', style: T.dim.copyWith(fontSize: 11)),
          ],
        ),
      ],
    );
  }

  void _openFloor(FloorZone zone) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _FloorSheet(concert: widget.concert, zone: zone, theme: _theme),
    );
  }
}

class _GhostButton extends StatelessWidget {
  const _GhostButton({required this.icon, required this.label, required this.onTap, this.compact = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: compact ? 34 : 56,
        padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(compact ? 12 : 18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: compact ? 15 : 18, color: Colors.white),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: compact ? 12 : 14, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

/// Quantity picker for standing zones.
class _FloorSheet extends StatefulWidget {
  const _FloorSheet({required this.concert, required this.zone, required this.theme});

  final Concert concert;
  final FloorZone zone;
  final ConcertTheme theme;

  @override
  State<_FloorSheet> createState() => _FloorSheetState();
}

class _FloorSheetState extends State<_FloorSheet> {
  int _qty = 2;

  @override
  Widget build(BuildContext context) {
    final cat = Stadium.category(widget.zone.categoryId);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Glass(
          opacity: 0.9,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                CategoryDot(color: cat.color, size: 14),
                const SizedBox(width: 10),
                Text(widget.zone.name, style: T.title),
              ]),
              const SizedBox(height: 6),
              Text('Standing area · first come, first served', style: T.dim),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Text('Tickets', style: T.headline),
                  const Spacer(),
                  _qtyButton(Icons.remove_rounded, _qty > 1 ? () => setState(() => _qty--) : null),
                  SizedBox(width: 48, child: Text('$_qty', textAlign: TextAlign.center, style: T.title)),
                  _qtyButton(Icons.add_rounded, _qty < 6 ? () => setState(() => _qty++) : null),
                ],
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: 'Continue',
                color: widget.theme.accent,
                foreground: widget.theme.onAccent,
                trailingWidget: RollingPrice(
                  value: cat.price * _qty,
                  style: TextStyle(color: widget.theme.onAccent, fontSize: 15, fontWeight: FontWeight.w700),
                ),
                onPressed: () {
                  final selection = Selection(concert: widget.concert, category: cat, zoneName: widget.zone.name, quantity: _qty);
                  final nav = Navigator.of(context);
                  nav.pop();
                  nav.push(MaterialPageRoute(builder: (_) => CheckoutScreen(selection: selection)));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback? onTap) {
    return Pressable(
      onTap: onTap,
      scale: 0.85,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: onTap == null ? 0.04 : 0.1), shape: BoxShape.circle),
        child: Icon(icon, color: onTap == null ? AppColors.textDim : Colors.white),
      ),
    );
  }
}

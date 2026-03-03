import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:turf/turf.dart' as turf;

// ─────────────────────────────────────────────────────────────────────────────
// PlotDrawingScreen
// ─────────────────────────────────────────────────────────────────────────────
class PlotDrawingScreen extends StatefulWidget {
  final double latitude;
  final double longitude;

  const PlotDrawingScreen({
    super.key,
    required this.latitude,
    required this.longitude,
  });

  @override
  State<PlotDrawingScreen> createState() => _PlotDrawingScreenState();
}

class _PlotDrawingScreenState extends State<PlotDrawingScreen> {
  // ── Mapbox controllers ──────────────────────────────────────────────────────
  MapboxMap? _mapController;
  PolygonAnnotationManager? _polygonManager;
  PointAnnotationManager? _pointManager;
  PointAnnotationManager? _centerMarkerManager;

  // Annotations we own so we can delete/recreate them
  PolygonAnnotation? _polygonAnnotation;
  final List<PointAnnotation> _vertexAnnotations = [];

  // ── Polygon state ───────────────────────────────────────────────────────────
  /// Each entry: [longitude, latitude]
  final List<List<double>> _vertices = [];

  // ── Area / dimension state ──────────────────────────────────────────────────
  // Turf-calculated (always updated from drawn polygon, never used for return if user entered manually)
  double _areaSqM = 0;
  double _areaSqFt = 0;
  double _bboxLengthFt = 0;
  double _bboxWidthFt = 0;

  // User-entered overrides via edge dimension overlay
  bool _hasManualDimensions = false;
  double _manualLengthFt = 0;
  double _manualWidthFt = 0;
  double _manualAreaSqFt = 0;

  // Getters: return manual when set, turf-bbox otherwise
  double get _displayAreaSqFt =>
      _hasManualDimensions ? _manualAreaSqFt : _areaSqFt;
  double get _displayLengthFt =>
      _hasManualDimensions ? _manualLengthFt : _bboxLengthFt;
  double get _displayWidthFt =>
      _hasManualDimensions ? _manualWidthFt : _bboxWidthFt;

  // ── Drag state ──────────────────────────────────────────────────────────────
  int? _draggingIndex;

  // ── Edge label overlays (screen-space) ─────────────────────────────────────
  final List<_EdgeLabel> _edgeLabels = [];

  // ── Edge dimension input overlay ───────────────────────────────────────────
  bool _showEdgeInput = false;
  int? _selectedEdgeIndex;
  Offset _edgeInputPosition = Offset.zero;
  final TextEditingController _lengthCtrl = TextEditingController();
  final TextEditingController _widthCtrl = TextEditingController();

  // ── Map is ready ────────────────────────────────────────────────────────────
  bool _mapReady = false;

  // ─────────────────────────────────────────────────────────────────────────
  @override
  void dispose() {
    _lengthCtrl.dispose();
    _widthCtrl.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // MAP CREATED
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _onMapCreated(MapboxMap controller) async {
    _mapController = controller;

    await controller.setCamera(
      CameraOptions(
        center: Point(
          coordinates: Position(widget.longitude, widget.latitude),
        ),
        zoom: 18,
      ),
    );

    _polygonManager =
        await controller.annotations.createPolygonAnnotationManager();
    _pointManager =
        await controller.annotations.createPointAnnotationManager();
    _centerMarkerManager =
        await controller.annotations.createPointAnnotationManager();

    // Fixed marker at confirmed plot location
    await _centerMarkerManager!.create(
      PointAnnotationOptions(
        geometry:
            Point(coordinates: Position(widget.longitude, widget.latitude)),
        textField: '📍',
        textSize: 24,
      ),
    );

    setState(() => _mapReady = true);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // MAP TAP → add vertex
  // ─────────────────────────────────────────────────────────────────────────
  void _onMapTap(MapContentGestureContext ctx) {
    if (!_mapReady) return;

    // If edge input overlay is showing, dismiss it first
    if (_showEdgeInput) {
      setState(() {
        _showEdgeInput = false;
        _selectedEdgeIndex = null;
      });
      return;
    }

    final lng = ctx.point.coordinates.lng.toDouble();
    final lat = ctx.point.coordinates.lat.toDouble();

    setState(() {
      _vertices.add([lng, lat]);
    });

    _rebuildAnnotations();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // LONG PRESS → start drag on nearest vertex
  // ─────────────────────────────────────────────────────────────────────────
  void _onMapLongPress(MapContentGestureContext ctx) {
    if (!_mapReady || _vertices.isEmpty) return;

    final lng = ctx.point.coordinates.lng.toDouble();
    final lat = ctx.point.coordinates.lat.toDouble();

    // Find nearest vertex (in geographic distance)
    int nearest = 0;
    double minDist = double.infinity;
    for (int i = 0; i < _vertices.length; i++) {
      final d = _haversineMeters(lat, lng, _vertices[i][1], _vertices[i][0]);
      if (d < minDist) {
        minDist = d;
        nearest = i;
      }
    }

    // Only start drag if within ~15 m
    if (minDist < 15) {
      setState(() => _draggingIndex = nearest);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SCROLL / PAN → if dragging, move vertex
  // ─────────────────────────────────────────────────────────────────────────
  void _onMapScroll(MapContentGestureContext ctx) {
    if (_draggingIndex == null || !_mapReady) return;

    final lng = ctx.point.coordinates.lng.toDouble();
    final lat = ctx.point.coordinates.lat.toDouble();

    setState(() {
      _vertices[_draggingIndex!] = [lng, lat];
    });

    _rebuildAnnotations();
  }

  void _onMapScrollEnd() {
    if (_draggingIndex != null) {
      setState(() => _draggingIndex = null);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // REBUILD all annotations + recalculate
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _rebuildAnnotations() async {
    if (!_mapReady) return;

    // ── Delete old polygon ────────────────────────────────────────────────
    if (_polygonAnnotation != null) {
      await _polygonManager!.delete(_polygonAnnotation!);
      _polygonAnnotation = null;
    }

    // ── Delete old vertex markers ─────────────────────────────────────────
    for (final ann in _vertexAnnotations) {
      await _pointManager!.delete(ann);
    }
    _vertexAnnotations.clear();

    if (_vertices.isEmpty) {
      _recalculate();
      return;
    }

    // ── Add vertex markers ────────────────────────────────────────────────
    for (int i = 0; i < _vertices.length; i++) {
      final ann = await _pointManager!.create(
        PointAnnotationOptions(
          geometry: Point(
              coordinates: Position(_vertices[i][0], _vertices[i][1])),
          textField: '${i + 1}',
          textSize: 14,
          textColor: Colors.white.value,
          iconImage: 'assets/vertex_dot.png', // fallback to text if missing
          iconSize: 1.2,
        ),
      );
      _vertexAnnotations.add(ann);
    }

    // ── Draw polygon fill (needs ≥ 3 vertices) ────────────────────────────
    if (_vertices.length >= 3) {
      final ring = [..._vertices, _vertices.first]; // close ring
      final positions = ring
          .map((v) => Position(v[0], v[1]))
          .toList();

      _polygonAnnotation = await _polygonManager!.create(
        PolygonAnnotationOptions(
          geometry: Polygon(
            coordinates: [positions],
          ),
          fillColor: Colors.indigo.withOpacity(0.25).value,
          fillOutlineColor: Colors.indigo.value,
        ),
      );
    }

    // ── Recalculate area / dimensions ─────────────────────────────────────
    _recalculate();

    // ── Update edge label overlays ────────────────────────────────────────
    await _updateEdgeLabels();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // RECALCULATE area & dimensions
  // ─────────────────────────────────────────────────────────────────────────
  void _recalculate() {
    if (_vertices.length < 3) {
      setState(() {
        _areaSqM = 0;
        _areaSqFt = 0;
        _bboxLengthFt = 0;
        _bboxWidthFt = 0;
        _edgeLabels.clear();
        // Reset manual dimensions when polygon is cleared below 3 points
        _hasManualDimensions = false;
        _manualLengthFt = 0;
        _manualWidthFt = 0;
        _manualAreaSqFt = 0;
      });
      return;
    }

    final ring = [..._vertices, _vertices.first];
    final turfPositions = ring.map((v) => turf.Position(v[0], v[1])).toList();
    final turfPolygon = turf.Feature<turf.Polygon>(
      geometry: turf.Polygon(coordinates: [turfPositions]),
    );

    final double areaSqM =
    (turf.area(turfPolygon) ?? 0).toDouble();

    // Bounding box for default length/width (only used when no manual override)
    final bbox = turf.bbox(turfPolygon);
    // bbox: [minLng, minLat, maxLng, maxLat]
    final widthM = _haversineMeters(
  (bbox[1] as num).toDouble(),
  (bbox[0] as num).toDouble(),
  (bbox[1] as num).toDouble(),
  (bbox[2] as num).toDouble(),
);

final heightM = _haversineMeters(
  (bbox[1] as num).toDouble(),
  (bbox[0] as num).toDouble(),
  (bbox[3] as num).toDouble(),
  (bbox[0] as num).toDouble(),
);
    final longerM = math.max(widthM, heightM);
    final shorterM = math.min(widthM, heightM);

    const mToFt = 3.28084;
    const sqMToSqFt = 10.7639;

    setState(() {
      _areaSqM = areaSqM;
      _areaSqFt = areaSqM * sqMToSqFt;
      _bboxLengthFt = longerM * mToFt;
      _bboxWidthFt = shorterM * mToFt;
      // NOTE: _hasManualDimensions / _manualLengthFt / _manualWidthFt are
      // intentionally NOT touched here — user overrides survive polygon edits.
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // EDGE LABELS (screen-space overlays)
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _updateEdgeLabels() async {
    if (_mapController == null || _vertices.length < 2) {
      setState(() => _edgeLabels.clear());
      return;
    }

    final List<_EdgeLabel> labels = [];

    for (int i = 0; i < _vertices.length; i++) {
      final a = _vertices[i];
      final b = _vertices[(i + 1) % _vertices.length];
      if (i == _vertices.length - 1 && _vertices.length < 3) continue;

      final distM = _haversineMeters(a[1], a[0], b[1], b[0]);
      const mToFt = 3.28084;
      final distFt = distM * mToFt;

      // Midpoint in geo
      final midLng = (a[0] + b[0]) / 2;
      final midLat = (a[1] + b[1]) / 2;

      // Project to screen pixels
      final screenCoord = await _mapController!.pixelForCoordinate(
        Point(coordinates: Position(midLng, midLat)),
      );

      labels.add(_EdgeLabel(
        edgeIndex: i,
        screenX: screenCoord.x,
        screenY: screenCoord.y,
        distanceFt: distFt,
      ));
    }

    setState(() {
      _edgeLabels.clear();
      _edgeLabels.addAll(labels);
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // EDGE TAP → show dimension input overlay
  // ─────────────────────────────────────────────────────────────────────────
  void _onEdgeLabelTap(_EdgeLabel label) {
    setState(() {
      _selectedEdgeIndex = label.edgeIndex;
      _showEdgeInput = true;
      _edgeInputPosition = Offset(label.screenX, label.screenY);
      // Pre-populate with existing manual values so user can edit them
      if (_hasManualDimensions) {
        _lengthCtrl.text = _manualLengthFt.toStringAsFixed(2);
        _widthCtrl.text = _manualWidthFt.toStringAsFixed(2);
      } else {
        _lengthCtrl.clear();
        _widthCtrl.clear();
      }
    });
  }

  void _saveEdgeDimensions() {
    final lStr = _lengthCtrl.text.trim();
    final wStr = _widthCtrl.text.trim();
    final l = double.tryParse(lStr);
    final w = double.tryParse(wStr);

    if (l == null && w == null) {
      // Case 3: nothing entered → clear any previous manual override,
      // fall back to turf-calculated values
      setState(() {
        _hasManualDimensions = false;
        _manualLengthFt = 0;
        _manualWidthFt = 0;
        _manualAreaSqFt = 0;
        _showEdgeInput = false;
        _selectedEdgeIndex = null;
      });
      return;
    }

    double newLengthFt;
    double newWidthFt;
    double newAreaSqFt;

    if (l != null && w != null) {
      // Case 1: both entered → area = length × width
      newLengthFt = l;
      newWidthFt = w;
      newAreaSqFt = l * w;
    } else if (l != null) {
      // Case 2: only length → assume square
      newLengthFt = l;
      newWidthFt = l;
      newAreaSqFt = l * l;
    } else {
      // only width entered → assume square
      newLengthFt = w!;
      newWidthFt = w;
      newAreaSqFt = w * w;
    }

    setState(() {
      _hasManualDimensions = true;
      _manualLengthFt = newLengthFt;
      _manualWidthFt = newWidthFt;
      _manualAreaSqFt = newAreaSqFt;
      _showEdgeInput = false;
      _selectedEdgeIndex = null;
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // UNDO / CLEAR
  // ─────────────────────────────────────────────────────────────────────────
  void _undo() {
    if (_vertices.isEmpty) return;
    setState(() => _vertices.removeLast());
    _rebuildAnnotations();
  }

  void _clear() {
    setState(() {
      _vertices.clear();
      _showEdgeInput = false;
      _selectedEdgeIndex = null;
      _hasManualDimensions = false;
      _manualLengthFt = 0;
      _manualWidthFt = 0;
      _manualAreaSqFt = 0;
    });
    _rebuildAnnotations();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CONTINUE
  // ─────────────────────────────────────────────────────────────────────────
  void _onContinue() {
    if (_vertices.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draw at least 3 vertices to define your plot.')),
      );
      return;
    }

    // Use manual user-entered values when available, otherwise fall back to
    // turf-computed area and bbox-derived length/width.
    Navigator.pop(context, {
      'areaSqFt': _displayAreaSqFt,
      'lengthFt': _displayLengthFt,
      'widthFt': _displayWidthFt,
      'latitude': widget.latitude,
      'longitude': widget.longitude,
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // HAVERSINE DISTANCE (metres)
  // ─────────────────────────────────────────────────────────────────────────
  double _haversineMeters(
      double lat1, double lng1, double lat2, double lng2) {
    const r = 6371000.0;
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  double _toRad(double deg) => deg * math.pi / 180;

  // ─────────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Draw Plot Boundary'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            tooltip: 'Clear All',
            onPressed: _clear,
          ),
        ],
      ),
      body: Stack(
        children: [
          // ── MAP ──────────────────────────────────────────────────────────
          MapWidget(
            styleUri: 'mapbox://styles/mapbox/standard-satellite',
            onMapCreated: _onMapCreated,
            onTapListener: _onMapTap,
            onLongTapListener: _onMapLongPress,
            onScrollListener: _onMapScroll,
          ),

          // ── EDGE DISTANCE LABELS ────────────────────────────────────────
          ..._edgeLabels.map((label) => Positioned(
                left: label.screenX - 36,
                top: label.screenY - 14,
                child: GestureDetector(
                  onTap: () => _onEdgeLabelTap(label),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: _selectedEdgeIndex == label.edgeIndex
                          ? Colors.orange.shade700
                          : Colors.indigo.shade700,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        )
                      ],
                    ),
                    child: Text(
                      '${label.distanceFt.toStringAsFixed(1)} ft',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              )),

          // ── EDGE DIMENSION INPUT OVERLAY ────────────────────────────────
          if (_showEdgeInput) _buildEdgeInputOverlay(),

          // ── AREA INFO CARD ───────────────────────────────────────────────
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: _buildAreaCard(),
          ),

          // ── INSTRUCTION HINT ─────────────────────────────────────────────
          if (_vertices.isEmpty)
            Positioned(
              bottom: 100,
              left: 20,
              right: 20,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Tap on the map to add vertices and draw your plot boundary.\n'
                  'Long-press a vertex to drag it. Tap an edge label to set dimensions.',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ),
            ),

          // ── BOTTOM BUTTONS ───────────────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildBottomBar(),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // AREA CARD
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildAreaCard() {
    return Card(
      color: Colors.white.withOpacity(0.92),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Plot Area',
                    style: TextStyle(fontSize: 12, color: Colors.grey)),
                Text(
                  '${_displayAreaSqFt.toStringAsFixed(1)} sq.ft',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo),
                ),
                Text(
                  '${_areaSqM.toStringAsFixed(1)} sq.m (drawn)',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                if (_hasManualDimensions)
                  const Text(
                    '✏ Manual override active',
                    style: TextStyle(fontSize: 10, color: Colors.orange),
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'L: ${_displayLengthFt.toStringAsFixed(1)} ft',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
                Text(
                  'W: ${_displayWidthFt.toStringAsFixed(1)} ft',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
                Text('${_vertices.length} vertices',
                    style:
                        const TextStyle(fontSize: 11, color: Colors.black45)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // EDGE INPUT OVERLAY
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildEdgeInputOverlay() {
    // Clamp position so overlay stays on screen
    final screenSize = MediaQuery.of(context).size;
    double left = (_edgeInputPosition.dx - 110).clamp(8.0, screenSize.width - 228.0);
    double top = (_edgeInputPosition.dy - 80).clamp(80.0, screenSize.height - 240.0);

    return Positioned(
      left: left,
      top: top,
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 220,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Set Dimensions',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.indigo)),
                  GestureDetector(
                    onTap: () => setState(() {
                      _showEdgeInput = false;
                      _selectedEdgeIndex = null;
                    }),
                    child: const Icon(Icons.close, size: 18, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _lengthCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Length (ft)',
                  border: OutlineInputBorder(),
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _widthCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Width (ft)',
                  border: OutlineInputBorder(),
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Leave blank to auto-calculate from polygon.',
                style: TextStyle(fontSize: 10, color: Colors.black45),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() {
                        _showEdgeInput = false;
                        _selectedEdgeIndex = null;
                      }),
                      style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8)),
                      child: const Text('Cancel',
                          style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saveEdgeDimensions,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      child: const Text('Save',
                          style: TextStyle(
                              fontSize: 13, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BOTTOM BUTTON BAR
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          )
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _vertices.isNotEmpty ? _undo : null,
              icon: const Icon(Icons.undo, size: 18),
              label: const Text('Undo'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _vertices.isNotEmpty ? _clear : null,
              icon: const Icon(Icons.clear, size: 18),
              label: const Text('Clear'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade400,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _vertices.length >= 3 ? _onContinue : null,
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: const Text('Continue'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EDGE LABEL DATA CLASS
// ─────────────────────────────────────────────────────────────────────────────
class _EdgeLabel {
  final int edgeIndex;
  final double screenX;
  final double screenY;
  final double distanceFt;

  const _EdgeLabel({
    required this.edgeIndex,
    required this.screenX,
    required this.screenY,
    required this.distanceFt,
  });
}
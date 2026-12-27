import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import 'package:bubt_go/models/bus_model.dart';

/// true  = fetch real road geometry from Google Directions API (needs billing).
/// false = use the hand-placed waypoints in `_busRoutePaths` (no API key needed).
const bool _kUseGoogleDirections = false;

/// Only required when `_kUseGoogleDirections` is true. Pass via
/// `--dart-define=GOOGLE_MAPS_API_KEY=your_key` or wire in your app config.
const String _kGoogleMapsApiKey =
    String.fromEnvironment('GOOGLE_MAPS_API_KEY');

class LiveMapScreen extends StatefulWidget {
  const LiveMapScreen({super.key, required this.bus});
  final BusModel bus;

  @override
  State<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends State<LiveMapScreen> {
  GoogleMapController? _mapController;
  late final DatabaseReference _busRef;
  StreamSubscription<DatabaseEvent>? _busSub;

  // Named stops per bus — controls markers and ETA/next-stop logic.
  final Map<String, List<Map<String, dynamic>>> _busRoutes = {
    'bus_01': [
      {'name': 'BUBT Campus', 'coords': const LatLng(23.811778516027776, 90.356756314537)},
      {'name': 'Rainkhola', 'coords': const LatLng(23.805859307429877, 90.35170477794006)},
      {'name': 'Mirpur 1', 'coords': const LatLng(23.79555208863434, 90.35357159542701)},
      {'name': 'Shyamoli', 'coords': const LatLng(23.77499410800059, 90.36520165366858)},
      {'name': 'Asadgate', 'coords': const LatLng(23.76074397537676, 90.37273555536925)},
    ],
    'bus_02': [
      {'name': 'BUBT Campus', 'coords': const LatLng(23.81185015982761, 90.35702095316282)},
      {'name': 'Proshika Mor', 'coords': const LatLng(23.8092364978543, 90.36123508985342)},
      {'name': 'Mirpur 10', 'coords': const LatLng(23.807253700383203, 90.3686379866898)},
      {'name': 'Kazipara', 'coords': const LatLng(23.79715274233004, 90.37289733503744)},
      {'name': 'Shewrapara', 'coords': const LatLng(23.790948460420903, 90.37559027289198)},
      {'name': 'Agargaon', 'coords': const LatLng(23.776968106817, 90.38071865644248)},
    ],
    'bus_03': [
      {'name': 'BUBT Campus', 'coords': const LatLng(23.811987578003034, 90.35667763012556)},
      {'name': 'Duaripara', 'coords': const LatLng(23.824069952934504, 90.35706386787582)},
      {'name': 'Mirpur 12', 'coords': const LatLng(23.827995746614032, 90.36395178057951)},
      {'name': 'Kalshi Mor', 'coords': const LatLng(23.82304922727409, 90.37753448709644)},
      {'name': 'ECB', 'coords': const LatLng(23.822676267803583, 90.3933058761431)},
    ],
    'bus_04': [
      {'name': 'BUBT Campus', 'coords': const LatLng(23.81185015982761, 90.35702095316282)},
      {'name': 'Proshika Mor', 'coords': const LatLng(23.8092364978543, 90.36123508985342)},
      {'name': 'Mirpur 11', 'coords': const LatLng(23.815539099231003, 90.3664135577101)},
      {'name': 'Mirpur 10', 'coords': const LatLng(23.80725474058834, 90.36865588441792)},
      {'name': 'Mirpur 14', 'coords': const LatLng(23.798587008150673, 90.38719531314312)},
    ],
    'bus_05': [
      {'name': 'BUBT Campus', 'coords': const LatLng(23.81161839926576, 90.35672613996107)},
      {'name': 'Rainkhola', 'coords': const LatLng(23.80588597755248, 90.351747959932)},
      {'name': 'Mirpur 1', 'coords': const LatLng(23.798223794952484, 90.35337802182632)},
      {'name': 'Gabtoli', 'coords': const LatLng(23.782869746660978, 90.33805724384578)},
      {'name': 'Aminbazar', 'coords': const LatLng(23.7864433572196, 90.3291308523769)},
      {'name': 'Savar', 'coords': const LatLng(23.847572210395494, 90.2572047353184)},
      {'name': 'Nabinagar', 'coords': const LatLng(23.913105489153118, 90.26038047082393)},
    ],
  };

  // Hand-placed road-following waypoints per bus, used when
  // `_kUseGoogleDirections` is false. These render as the polyline; the
  // named stops above control the markers.
  final Map<String, List<LatLng>> _busRoutePaths = {
    'bus_01': [
      LatLng(23.811778516027776, 90.356756314537),
      LatLng(23.81143803827699, 90.35685421516077),
      LatLng(23.80820744276964, 90.35787077236506),
      LatLng(23.807382910261314, 90.35551847501536),
      LatLng(23.806168187667225, 90.3519430904675),
      LatLng(23.80607984376382, 90.35159708554264),
      LatLng(23.80548352082641, 90.35171778496745),
      LatLng(23.8045976203903, 90.35210938749721),
      LatLng(23.803498212002907, 90.35286308819501),
      LatLng(23.800801186380642, 90.35475203401185),
      LatLng(23.80015330289607, 90.3551597297878),
      LatLng(23.800045321992176, 90.35553523905492),
      LatLng(23.799799910543825, 90.35546013720102),
      LatLng(23.799701745834675, 90.35513827211294),
      LatLng(23.79894587508963, 90.35393664245075),
      LatLng(23.798661195357273, 90.35347530249116),
      LatLng(23.798199816535202, 90.35333582761965),
      LatLng(23.796737136608584, 90.35334655647101),
      LatLng(23.79551004345185, 90.35342165833016),
      LatLng(23.788422126690975, 90.35393664246229),
      LatLng(23.78541798992341, 90.3540332019967),
      LatLng(23.78392571317674, 90.35322853929658),
      LatLng(23.781863986861588, 90.3519625366327),
      LatLng(23.780607299546975, 90.35363623507062),
      LatLng(23.779211826729576, 90.35640536263453),
      LatLng(23.778406746384054, 90.36018191295123),
      LatLng(23.776904570979863, 90.36274610475239),
      LatLng(23.775137283573578, 90.36519227936938),
      LatLng(23.7735172490207, 90.3668659777848),
      LatLng(23.771897194287938, 90.3677242846675),
      LatLng(23.76994328324595, 90.36842165902085),
      LatLng(23.768038437190548, 90.36921559289242),
      LatLng(23.763571936509436, 90.37097602622102),
      LatLng(23.76074397537676, 90.37273555536925),
    ],
    'bus_02': [
      LatLng(23.81185015982761, 90.35702095316282),
      LatLng(23.80808093145518, 90.35779342927412),
      LatLng(23.809422997034492, 90.36105269936422),
      LatLng(23.8092364978543, 90.36123508985342),
      LatLng(23.80763652009525, 90.36169642975322),
      LatLng(23.8050843675122, 90.36341304349924),
      LatLng(23.80613468251786, 90.36518330146328),
      LatLng(23.807253700383203, 90.3686379866898),
      LatLng(23.7982522044413, 90.37240380855748),
      LatLng(23.79715274233004, 90.37289733503744),
      LatLng(23.790948460420903, 90.37559027289198),
      LatLng(23.779265543410926, 90.37994618031347),
      LatLng(23.776968106817, 90.38071865644248),
    ],
    'bus_03': [
      LatLng(23.811987578003034, 90.35667763012556),
      LatLng(23.816159118136994, 90.35596952657632),
      LatLng(23.8210273812316, 90.3567849181328),
      LatLng(23.824069952934504, 90.35706386787582),
      LatLng(23.82440365005406, 90.36429510346943),
      LatLng(23.827995746614032, 90.36395178057951),
      LatLng(23.82020293026263, 90.36502466421823),
      LatLng(23.822303307183347, 90.37751302951045),
      LatLng(23.82304922727409, 90.37753448709644),
      LatLng(23.823245521317062, 90.3798090003856),
      LatLng(23.82071330534736, 90.38455114586976),
      LatLng(23.819947741962775, 90.38914308779316),
      LatLng(23.821910715998662, 90.39201841579076),
      LatLng(23.822676267803583, 90.3933058761431),
    ],
    'bus_04': [
      LatLng(23.81185015982761, 90.35702095316282),
      LatLng(23.80808093145518, 90.35779342927412),
      LatLng(23.809422997034492, 90.36105269936422),
      LatLng(23.8092364978543, 90.36123508985342),
      LatLng(23.811495141868225, 90.36077018988806),
      LatLng(23.813055810225748, 90.36148902191812),
      LatLng(23.814920735273187, 90.36260482086166),
      LatLng(23.815745219895053, 90.36613460796708),
      LatLng(23.815539099231003, 90.3664135577101),
      LatLng(23.812074260019354, 90.36720749155663),
      LatLng(23.80725474058834, 90.36865588441792),
      LatLng(23.806204434593212, 90.37453528656474),
      LatLng(23.801551575133452, 90.38042541755787),
      LatLng(23.798587008150673, 90.38719531314312),
    ],
    'bus_05': [
      LatLng(23.81161839926576, 90.35672613996107),
      LatLng(23.808163271269567, 90.35771319289788),
      LatLng(23.80588597755248, 90.351747959932),
      LatLng(23.800114037034305, 90.35565325633412),
      LatLng(23.796103395008448, 90.34900065662832),
      LatLng(23.798223794952484, 90.35337802182632),
      LatLng(23.7950824490807, 90.34908648753091),
      LatLng(23.782869746660978, 90.34706946631223),
      LatLng(23.782869746660978, 90.33805724384578),
      LatLng(23.7864433572196, 90.3291308523769),
      LatLng(23.78993833176836, 90.32363768820689),
      LatLng(23.793119069707977, 90.29853221185935),
      LatLng(23.79355101575099, 90.2704226613337),
      LatLng(23.79716359921027, 90.263470375431),
      LatLng(23.812162599641624, 90.25651808972322),
      LatLng(23.83069300298276, 90.2587496877412),
      LatLng(23.84474607766446, 90.25651808979714),
      LatLng(23.847572210395494, 90.2572047353184),
      LatLng(23.85926860505686, 90.26286956073933),
      LatLng(23.870963943300442, 90.27248259804865),
      LatLng(23.894508398992016, 90.27119513769632),
      LatLng(23.903924981672816, 90.26819106362818),
      LatLng(23.913105489153118, 90.26038047082393),
    ],
  };

  // Cached per bus id so route geometry survives screen re-entry within a session.
  static final Map<String, List<LatLng>> _routeGeometryCache = {};

  List<LatLng>? _roadRoutePoints;
  bool _isLoadingRoute = true;
  String? _routeError;

  LatLng? _liveBusPos;
  double _busHeading = 0;
  DateTime? _lastUpdated;
  int _currentStopIndex = 0;
  bool _busDataReceived = false;

  BitmapDescriptor? _busIcon;
  BitmapDescriptor? _stopIcon;
  BitmapDescriptor? _currentStopIcon;
  BitmapDescriptor? _destinationIcon;

  bool _followBus = false;
  bool _programmaticCameraMove = false;

  List<Map<String, dynamic>> get _routeData =>
      _busRoutes[widget.bus.id] ?? _busRoutes['bus_01']!;

  List<LatLng> get _stopCoordinates =>
      _routeData.map((s) => s['coords'] as LatLng).toList();

  @override
  void initState() {
    super.initState();
    _busRef =
        FirebaseDatabase.instance.ref().child('buses').child(widget.bus.id);

    if (widget.bus.latitude != null && widget.bus.longitude != null) {
      _liveBusPos = LatLng(widget.bus.latitude!, widget.bus.longitude!);
    }

    _generateMarkerIcons();
    _loadRoute();
    _listenToBusUpdates();
  }

  @override
  void dispose() {
    _busSub?.cancel();
    super.dispose();
  }

  // =========================================================================
  // ROUTE GEOMETRY
  // =========================================================================

  Future<void> _loadRoute() async {
    if (!_kUseGoogleDirections) {
      _loadManualRoute();
      return;
    }

    final cacheKey = widget.bus.id;
    final cached = _routeGeometryCache[cacheKey];
    if (cached != null) {
      setState(() {
        _roadRoutePoints = cached;
        _isLoadingRoute = false;
      });
      _fitCameraToRoute();
      return;
    }

    try {
      final points = await _fetchRoadRoute(_stopCoordinates);
      _routeGeometryCache[cacheKey] = points;
      if (!mounted) return;
      setState(() {
        _roadRoutePoints = points;
        _isLoadingRoute = false;
        _routeError = null;
      });
      _fitCameraToRoute();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _routeError = 'Unable to load road route.';
        _isLoadingRoute = false;
        _roadRoutePoints = [];
      });
      _fitCameraToStopsOnly();
    }
  }

  void _loadManualRoute() {
    final manualPath = _busRoutePaths[widget.bus.id];
    final resolvedPath = manualPath ?? _stopCoordinates;

    setState(() {
      _roadRoutePoints = resolvedPath;
      _isLoadingRoute = false;
      _routeError = manualPath == null
          ? 'No manual route path set for this bus yet — showing straight line between stops.'
          : null;
    });
    _fitCameraToRoute();
  }

  /// Fetches road geometry via Directions API, chunking requests to stay
  /// under Google's 25-waypoint limit and stitching segments back together.
  Future<List<LatLng>> _fetchRoadRoute(List<LatLng> stops) async {
    if (_kGoogleMapsApiKey.isEmpty) {
      throw Exception(
          'Missing GOOGLE_MAPS_API_KEY — Directions API cannot be called.');
    }
    if (stops.length < 2) return stops;

    const int maxWaypointsPerRequest = 23;
    final List<LatLng> fullRoute = [];

    int start = 0;
    while (start < stops.length - 1) {
      final int end =
          math.min(start + maxWaypointsPerRequest + 1, stops.length - 1);
      final segment = stops.sublist(start, end + 1);
      final segmentPoints = await _fetchDirectionsSegment(segment);

      if (fullRoute.isNotEmpty && segmentPoints.isNotEmpty) {
        fullRoute.addAll(segmentPoints.skip(1));
      } else {
        fullRoute.addAll(segmentPoints);
      }
      start = end;
    }
    return fullRoute;
  }

  Future<List<LatLng>> _fetchDirectionsSegment(List<LatLng> segment) async {
    final origin = segment.first;
    final destination = segment.last;
    final waypoints = segment.sublist(1, segment.length - 1);

    final params = <String, String>{
      'origin': '${origin.latitude},${origin.longitude}',
      'destination': '${destination.latitude},${destination.longitude}',
      'mode': 'driving',
      'key': _kGoogleMapsApiKey,
      if (waypoints.isNotEmpty)
        'waypoints':
            'optimize:false|${waypoints.map((w) => '${w.latitude},${w.longitude}').join('|')}',
    };

    final uri =
        Uri.https('maps.googleapis.com', '/maps/api/directions/json', params);
    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Directions request failed (${response.statusCode})');
    }

    final data = json.decode(response.body) as Map<String, dynamic>;
    if (data['status'] != 'OK') {
      throw Exception(
          'Directions API error: ${data['status']} ${data['error_message'] ?? ''}');
    }

    final routes = data['routes'] as List;
    if (routes.isEmpty) throw Exception('No route returned');

    final overview = routes.first['overview_polyline']['points'] as String;
    return _decodePolyline(overview);
  }

  /// Standard Google encoded-polyline decoder.
  List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      lat += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      lng += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }

  // =========================================================================
  // LIVE BUS GPS
  // =========================================================================

  void _listenToBusUpdates() {
    _busSub = _busRef.onValue.listen((event) {
      final value = event.snapshot.value;
      if (value is! Map) return;
      final data = Map<dynamic, dynamic>.from(value);

      final lat = _parseCoordinate(data['latitude']);
      final lng = _parseCoordinate(data['longitude']);

      if (lat == null || lng == null) return;
      if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return;

      final newPos = LatLng(lat, lng);
      final heading = _parseCoordinate(data['heading']) ??
          (_liveBusPos != null ? _computeHeading(_liveBusPos!, newPos) : 0.0);

      if (!mounted) return;
      setState(() {
        _liveBusPos = newPos;
        _busHeading = heading;
        _lastUpdated = DateTime.now();
        _currentStopIndex = _computeNearestStopIndex(newPos);
        _busDataReceived = true;
      });

      if (_followBus) {
        _programmaticCameraMove = true;
        _mapController?.animateCamera(CameraUpdate.newLatLng(newPos));
      }
    });
  }

  double? _parseCoordinate(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.isNaN ? null : raw.toDouble();
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return null;
      return double.tryParse(trimmed);
    }
    return null;
  }

  double _computeHeading(LatLng from, LatLng to) {
    final lat1 = from.latitude * math.pi / 180;
    final lat2 = to.latitude * math.pi / 180;
    final dLng = (to.longitude - from.longitude) * math.pi / 180;
    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  int _computeNearestStopIndex(LatLng pos) {
    final stops = _stopCoordinates;
    double best = double.infinity;
    int bestIndex = 0;
    for (int i = 0; i < stops.length; i++) {
      final d = _distanceMeters(pos, stops[i]);
      if (d < best) {
        best = d;
        bestIndex = i;
      }
    }
    return bestIndex;
  }

  double _distanceMeters(LatLng a, LatLng b) {
    const r = 6371000.0;
    final dLat = (b.latitude - a.latitude) * math.pi / 180;
    final dLng = (b.longitude - a.longitude) * math.pi / 180;
    final la1 = a.latitude * math.pi / 180;
    final la2 = b.latitude * math.pi / 180;
    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(la1) * math.cos(la2) * math.sin(dLng / 2) * math.sin(dLng / 2);
    return 2 * r * math.asin(math.sqrt(h));
  }

  String _etaText() {
    if (_liveBusPos == null) return '--';
    final nextIndex = math.min(_currentStopIndex + 1, _stopCoordinates.length - 1);
    if (nextIndex == _currentStopIndex) return 'Arrived';
    final distance = _distanceMeters(_liveBusPos!, _stopCoordinates[nextIndex]);
    const avgSpeedMetersPerMin = 400.0; // ~24 km/h average city driving
    final minutes = (distance / avgSpeedMetersPerMin).ceil().clamp(1, 90);
    return '~$minutes min';
  }

  String _lastUpdatedText() {
    if (_lastUpdated == null) return _busDataReceived ? 'Updated just now' : 'Waiting for GPS...';
    final diff = DateTime.now().difference(_lastUpdated!);
    if (diff.inSeconds < 10) return 'Updated just now';
    if (diff.inMinutes < 1) return 'Updated ${diff.inSeconds}s ago';
    return 'Updated ${diff.inMinutes} min ago';
  }

  // =========================================================================
  // CUSTOM MARKER ICONS
  // =========================================================================

  Future<void> _generateMarkerIcons() async {
    final results = await Future.wait([
      _drawBusIcon(),
      _drawPinIcon(color: const Color(0xFF1E3A8A), headRadius: 25, emoji: '🚏', emojiSize: 26),
      _drawPinIcon(
        color: const Color(0xFF00E5FF),
        headRadius: 27,
        haloRing: true,
        emoji: '🚏',
        emojiSize: 26,
      ),
      _drawPinIcon(color: const Color(0xFF16A34A), headRadius: 26, emoji: '🏫', emojiSize: 24),
    ]);

    if (!mounted) return;
    setState(() {
      _busIcon = results[0];
      _stopIcon = results[1];
      _currentStopIcon = results[2];
      _destinationIcon = results[3];
    });
  }

  /// Circular badge (not a pin) so it rotates cleanly with heading.
  Future<BitmapDescriptor> _drawBusIcon() async {
    const double size = 160;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, size, size));

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(const Offset(size / 2, size / 2 + 5), size / 2 - 10, shadowPaint);

    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2 - 10,
      Paint()..color = const Color(0xFF0B3D91),
    );
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2 - 10,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );

    final tp = TextPainter(
      text: const TextSpan(text: '🚌', style: TextStyle(fontSize: 66)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((size - tp.width) / 2, (size - tp.height) / 2));

    final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  /// Teardrop map pin. Tail tip is the true geographic point — always used
  /// with `anchor: Offset(0.5, 1.0)`.
  Future<BitmapDescriptor> _drawPinIcon({
    required Color color,
    double headRadius = 16,
    bool haloRing = false,
    String? emoji,
    double emojiSize = 16,
  }) async {
    final double tailLength = headRadius * 1.5;
    final double padding = haloRing ? headRadius * 0.5 : 6;
    final double width = headRadius * 2 + padding * 2;
    final double height = headRadius * 2 + tailLength + padding;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width, height));

    final Offset headCenter = Offset(width / 2, padding + headRadius);
    final Offset tip = Offset(width / 2, height - 2);
    final double tangentDy = headCenter.dy + headRadius * 0.55;
    final Offset leftTangent = Offset(headCenter.dx - headRadius * 0.82, tangentDy);
    final Offset rightTangent = Offset(headCenter.dx + headRadius * 0.82, tangentDy);

    if (haloRing) {
      canvas.drawCircle(headCenter, headRadius + 7, Paint()..color = color.withValues(alpha: 0.25));
    }

    canvas.drawOval(
      Rect.fromCenter(center: Offset(width / 2, height - 3), width: headRadius * 0.9, height: headRadius * 0.3),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    final pinPaint = Paint()..color = color;
    final tailPath = Path()
      ..moveTo(leftTangent.dx, leftTangent.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(rightTangent.dx, rightTangent.dy)
      ..close();
    canvas.drawPath(tailPath, pinPaint);
    canvas.drawCircle(headCenter, headRadius, pinPaint);

    canvas.drawCircle(
      headCenter,
      headRadius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    if (emoji != null) {
      final tp = TextPainter(
        text: TextSpan(text: emoji, style: TextStyle(fontSize: emojiSize)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(headCenter.dx - tp.width / 2, headCenter.dy - tp.height / 2));
    } else {
      canvas.drawCircle(headCenter, headRadius * 0.4, Paint()..color = Colors.white);
    }

    final image = await recorder.endRecording().toImage(width.toInt(), height.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  // =========================================================================
  // POLYLINES — glow, casing, main line, dashed centerline
  // =========================================================================

  Set<Polyline> _getPolylines() {
    if (_roadRoutePoints == null || _roadRoutePoints!.isEmpty) return {};
    return {
      Polyline(
        polylineId: const PolylineId('route_glow'),
        points: _roadRoutePoints!,
        width: 16,
        color: const Color(0xFF2F6BFF).withValues(alpha: 0.30),
        jointType: JointType.round,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        zIndex: 0,
      ),
      Polyline(
        polylineId: const PolylineId('route_casing'),
        points: _roadRoutePoints!,
        width: 10,
        color: Colors.white,
        jointType: JointType.round,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        zIndex: 1,
      ),
      Polyline(
        polylineId: const PolylineId('route_main'),
        points: _roadRoutePoints!,
        width: 7,
        color: const Color(0xFF1547E0),
        jointType: JointType.round,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        zIndex: 2,
      ),
      Polyline(
        polylineId: const PolylineId('route_centerline'),
        points: _roadRoutePoints!,
        width: 2,
        color: Colors.white.withValues(alpha: 0.95),
        patterns: [PatternItem.dash(18), PatternItem.gap(14)],
        jointType: JointType.round,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        zIndex: 3,
      ),
    };
  }

  // =========================================================================
  // MARKERS
  // =========================================================================

  Set<Marker> _buildMarkers() {
    final Set<Marker> markers = {};
    final routeData = _routeData;

    for (int i = 0; i < routeData.length; i++) {
      final bool isDestination = i == routeData.length - 1;
      final bool isCurrent = i == _currentStopIndex && !isDestination;
      final stopInfo = routeData[i];

      BitmapDescriptor? icon = _stopIcon;
      if (isDestination) {
        icon = _destinationIcon;
      } else if (isCurrent) {
        icon = _currentStopIcon;
      }

      markers.add(
        Marker(
          markerId: MarkerId('stop_$i'),
          position: stopInfo['coords'] as LatLng,
          anchor: const Offset(0.5, 1.0),
          zIndex: isDestination ? 3 : 2,
          icon: icon ??
              BitmapDescriptor.defaultMarkerWithHue(
                isDestination ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueAzure,
              ),
          infoWindow: InfoWindow(
            title: stopInfo['name'] as String,
            snippet: isDestination ? 'Destination Campus' : 'Bus Stop',
          ),
        ),
      );
    }

    if (_liveBusPos != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('live_bus'),
          position: _liveBusPos!,
          anchor: const Offset(0.5, 0.5),
          rotation: _busHeading,
          flat: true,
          zIndex: 5,
          icon: _busIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
          infoWindow: InfoWindow(
            title: widget.bus.name,
            snippet: 'Live Bus Location',
          ),
        ),
      );
    }

    return markers;
  }

  // =========================================================================
  // CAMERA
  // =========================================================================

  void _fitCameraToRoute() {
    if (_roadRoutePoints == null || _roadRoutePoints!.isEmpty) {
      _fitCameraToStopsOnly();
      return;
    }
    _programmaticCameraMove = true;
    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(_boundsFromLatLngList(_roadRoutePoints!), 65.0),
    );
  }

  void _fitCameraToStopsOnly() {
    _programmaticCameraMove = true;
    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(_boundsFromLatLngList(_stopCoordinates), 65.0),
    );
  }

  LatLngBounds _boundsFromLatLngList(List<LatLng> list) {
    double? minLat, maxLat, minLng, maxLng;
    for (final latLng in list) {
      minLat = (minLat == null) ? latLng.latitude : math.min(minLat, latLng.latitude);
      maxLat = (maxLat == null) ? latLng.latitude : math.max(maxLat, latLng.latitude);
      minLng = (minLng == null) ? latLng.longitude : math.min(minLng, latLng.longitude);
      maxLng = (maxLng == null) ? latLng.longitude : math.max(maxLng, latLng.longitude);
    }
    return LatLngBounds(
      southwest: LatLng(minLat ?? 0, minLng ?? 0),
      northeast: LatLng(maxLat ?? 0, maxLng ?? 0),
    );
  }

  void _toggleFollowBus() {
    setState(() => _followBus = !_followBus);
    if (_followBus && _liveBusPos != null) {
      _programmaticCameraMove = true;
      _mapController?.animateCamera(CameraUpdate.newLatLng(_liveBusPos!));
    }
  }

  // =========================================================================
  // BUILD
  // =========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090D16),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _liveBusPos ?? _stopCoordinates.first,
              zoom: 14.5,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            polylines: _getPolylines(),
            markers: _buildMarkers(),
            onCameraMoveStarted: () {
              if (_programmaticCameraMove) {
                _programmaticCameraMove = false;
              } else if (_followBus) {
                setState(() => _followBus = false);
              }
            },
            onMapCreated: (GoogleMapController controller) {
              _mapController = controller;
              if (!_isLoadingRoute) _fitCameraToRoute();
            },
          ),

          if (_isLoadingRoute)
            const Positioned(
              top: 90,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Color(0xFF00E5FF)),
                ),
              ),
            ),

          if (_routeError != null)
            Positioned(
              top: 90,
              left: 24,
              right: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.amberAccent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _routeError!,
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: _circleButton(const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18)),
            ),
          ),

          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 16,
            child: GestureDetector(
              onTap: _toggleFollowBus,
              child: _circleButton(
                Icon(
                  Icons.navigation_rounded,
                  color: _followBus ? const Color(0xFF00E5FF) : Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),

          Positioned(
            bottom: 20,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _busDataReceived ? '🟢 LIVE' : '⚪ CONNECTING',
                        style: TextStyle(
                          color: _busDataReceived ? Colors.greenAccent : Colors.white38,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        _lastUpdatedText(),
                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.bus.name,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text('Towards Campus', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const Divider(color: Colors.white12, height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Next Stop', style: TextStyle(color: Colors.white54, fontSize: 11)),
                          const SizedBox(height: 2),
                          Text(
                            _routeData[math.min(_currentStopIndex + 1, _routeData.length - 1)]['name'] as String,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        ],
                      ),
                      Text(
                        _etaText(),
                        style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleButton(Widget child) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.85),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: child,
    );
  }
}
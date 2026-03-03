import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:awasbharat_setu/l10n/app_localizations.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:location/location.dart';
import 'package:flutter/widgets.dart';
import 'dart:math' as math;
import 'plot_drawing_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'cost_calculator.dart';

// ─────────────────────────────────────────────
// CONSTANTS
// ─────────────────────────────────────────────
const _kMapboxToken =
    '';
const _kBackendBase = 'http://192.168.1.38:8080';

// ─────────────────────────────────────────────
// DATA MODELS (outside any class)
// ─────────────────────────────────────────────
class LocationInfo {
  final String address;
  final String city;
  final String state;
  final String country;

  const LocationInfo({
    required this.address,
    required this.city,
    required this.state,
    required this.country,
  });
}

// ─────────────────────────────────────────────
// GLOBAL HELPER FUNCTIONS (outside any class)
// ─────────────────────────────────────────────

/// Reverse-geocodes [lat]/[lng] using the Mapbox Geocoding API.
/// Returns a [LocationInfo] on success, or null on failure.
Future<LocationInfo?> fetchAddress(double lat, double lng) async {
  final url = Uri.parse(
    'https://api.mapbox.com/geocoding/v5/mapbox.places/$lng,$lat.json'
    '?access_token=$_kMapboxToken',
  );

  try {
    final response = await http.get(url);
    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final features = data['features'] as List?;
      if (features != null && features.isNotEmpty) {
        final feature = features[0] as Map<String, dynamic>;
        String address = feature['place_name'] as String? ?? 'Unknown';
        String city = 'Unknown';
        String state = 'Unknown';
        String country = 'Unknown';

        final context = feature['context'] as List?;
        if (context != null) {
          for (final ctx in context) {
            final id = ctx['id'] as String? ?? '';
            final text = ctx['text'] as String? ?? '';
            if (id.startsWith('place')) city = text;
            if (id.startsWith('region')) state = text;
            if (id.startsWith('country')) country = text;
          }
        }
        return LocationInfo(
          address: address,
          city: city,
          state: state,
          country: country,
        );
      }
    }
  } catch (e) {
    debugPrint('fetchAddress error: $e');
  }
  return null;
}

/// Queries the Mapbox Tilequery API to detect the nearest road class
/// and maps it to NH / SH / LOCAL.
Future<String> fetchNearbyRoadType(double lat, double lng) async {
  final url = Uri.parse(
    'https://api.mapbox.com/v4/mapbox.mapbox-streets-v8/tilequery/$lng,$lat.json'
    '?layers=road&limit=1&radius=50&access_token=$_kMapboxToken',
  );

  try {
    final response = await http.get(url);
    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final features = data['features'] as List?;
      if (features != null && features.isNotEmpty) {
        final props = (features[0] as Map<String, dynamic>)['properties']
            as Map<String, dynamic>?;
        final roadClass = props?['class'] as String? ?? 'local';
        if (roadClass.contains('motorway')) return 'NH';
        if (roadClass.contains('primary') || roadClass.contains('secondary')) {
          return 'SH';
        }
      }
    }
  } catch (e) {
    debugPrint('fetchNearbyRoadType error: $e');
  }
  return 'LOCAL';
}

// ─────────────────────────────────────────────
// API SERVICE (outside any class)
// ─────────────────────────────────────────────
class ApiService {
  static Future<List<dynamic>> getSetbacks({
    required String state,
    required String buildingType,
    required double plotArea,
    required String roadType,
    required int floors,
  }) async {
    final url = Uri.parse(
      '$_kBackendBase/api/setbacks/filter'
      '?state=$state&buildingType=$buildingType&plotArea=$plotArea&floors=$floors&roadType=$roadType',
    );

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        return json.decode(response.body) as List<dynamic>;
      } else {
        debugPrint('Backend error: ${response.body}');
      }
    } catch (e) {
      debugPrint('getSetbacks error: $e');
    }
    return [];
  }
}

// ─────────────────────────────────────────────
// SESSION
// ─────────────────────────────────────────────
class UserSession {
  static bool isLoggedIn = false;
  static String userName = '';
}

// ─────────────────────────────────────────────
// ENTRY POINT
// ─────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MapboxOptions.setAccessToken(_kMapboxToken);
  runApp(const MyApp());
}

// ─────────────────────────────────────────────
// APP ROOT
// ─────────────────────────────────────────────
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Locale _locale = const Locale('en');

  void setLocale(Locale locale) => setState(() => _locale = locale);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: _locale,
      debugShowCheckedModeBanner: false,
      title: 'Awas Bharat Setu',
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('ml'),
        Locale('ta'),
        Locale('hi'),
        Locale('te'),
      ],
      theme: ThemeData(
        textTheme: GoogleFonts.poppinsTextTheme(),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: SplashScreen(onLanguageChanged: setLocale),
    );
  }
}

// ─────────────────────────────────────────────
// SPLASH SCREEN
// ─────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  final Function(Locale) onLanguageChanged;
  const SplashScreen({super.key, required this.onLanguageChanged});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Locale _selectedLocale = const Locale('en');

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/logo.png', width: 200, height: 200),
            const SizedBox(height: 20),
            const Text(
              'Awas Bharat Setu',
              style: TextStyle(
                fontSize: 30,
                color: Colors.indigo,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(loc.selectLanguage, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButton<Locale>(
                    isExpanded: true,
                    value: _selectedLocale,
                    items: const [
                      DropdownMenuItem(value: Locale('en'), child: Text('English')),
                      DropdownMenuItem(value: Locale('hi'), child: Text('Hindi')),
                      DropdownMenuItem(value: Locale('ta'), child: Text('Tamil')),
                      DropdownMenuItem(value: Locale('te'), child: Text('Telugu')),
                      DropdownMenuItem(value: Locale('ml'), child: Text('Malayalam')),
                    ],
                    onChanged: (Locale? newLocale) {
                      if (newLocale != null) {
                        setState(() => _selectedLocale = newLocale);
                        widget.onLanguageChanged(newLocale);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        HomeScreen(onLanguageChanged: widget.onLanguageChanged),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
                textStyle: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              child: Text(loc.continueButton),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// HOME SCREEN
// ─────────────────────────────────────────────
class HomeScreen extends StatelessWidget {
  final Function(Locale) onLanguageChanged;
  const HomeScreen({super.key, required this.onLanguageChanged});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          loc.welcomeTitle,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(loc.description, style: const TextStyle(fontSize: 15)),
            const SizedBox(height: 25),
            SizedBox(
              height: 130,
              child: _featureCard(
                icon: Icons.currency_rupee,
                title: 'Cost Estimation',
                description:
                    'Enter your project details and get region-based construction cost insights.',
              ),
            ),
            const SizedBox(height: 5),
            SizedBox(
              height: 130,
              child: _featureCard(
                icon: Icons.architecture,
                title: 'Material Advisory',
                description:
                    'Get AI-backed recommendations based on climate and priorities.',
              ),
            ),
            const SizedBox(height: 5),
            SizedBox(
              height: 130,
              child: _featureCard(
                icon: Icons.checklist,
                title: 'Self-Build Guidance',
                description:
                    'Step-by-step execution checklist to avoid costly mistakes.',
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1A237E), Color(0xFF3949AB)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const InputScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Start Project',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _featureCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Card(
      color: Colors.pinkAccent[100],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, size: 32, color: Colors.white),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  const SizedBox(height: 5),
                  Text(description,
                      style:
                          const TextStyle(fontSize: 14, color: Colors.white)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// INPUT SCREEN
// ─────────────────────────────────────────────
class InputScreen extends StatefulWidget {
  const InputScreen({super.key});

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  // ── Form ──────────────────────────────────
  final _formKey = GlobalKey<FormState>();
  final TextEditingController areaController = TextEditingController();
  String stdLiving = 'Basic';

  // ── Map ───────────────────────────────────
  MapboxMap? _mapController;
  PointAnnotationManager? _annotationManager;
  PointAnnotation? _buildMarker;

  // ── Location ──────────────────────────────
  final Location _locationPlugin = Location();
  LocationData? _userPosition;
  bool _isLoadingLocation = true;
  String? _locationError;

  // ── Selection state ───────────────────────
  Point? _selectedPosition;
  LocationInfo? _selectedLocationInfo;
  String? _detectedRoadType;
  List<dynamic> _setbacks = [];
  bool _locationConfirmed = false;
  bool _isFetchingDetails = false;

  // ─────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _requestLocationPermission();
  }

  @override
  void dispose() {
    areaController.dispose();
    super.dispose();
  }

  // ── Location permission ───────────────────
  Future<void> _requestLocationPermission() async {
    try {
      bool serviceEnabled = await _locationPlugin.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _locationPlugin.requestService();
        if (!serviceEnabled) {
          setState(() {
            _locationError = 'Location service disabled';
            _isLoadingLocation = false;
          });
          return;
        }
      }

      PermissionStatus permissionGranted =
          await _locationPlugin.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await _locationPlugin.requestPermission();
        if (permissionGranted != PermissionStatus.granted) {
          setState(() {
            _locationError = 'Location permission denied';
            _isLoadingLocation = false;
          });
          return;
        }
      }

      final pos = await _locationPlugin.getLocation();
      setState(() {
        _userPosition = pos;
        _isLoadingLocation = false;
      });
    } catch (e) {
      setState(() {
        _locationError = 'Error: $e';
        _isLoadingLocation = false;
      });
    }
  }

  // ── Add user marker ───────────────────────
  Future<void> _addUserMarker() async {
    if (_userPosition == null || _annotationManager == null) return;

    await _annotationManager!.create(
      PointAnnotationOptions(
        geometry: Point(
          coordinates: Position(
            _userPosition!.longitude!,
            _userPosition!.latitude!,
          ),
        ),
        iconImage: 'assets/location.png',
        iconSize: 1.5,
      ),
    );
  }

  // ── Handle map tap ────────────────────────
  Future<void> _handleMapTap(Point tappedPoint) async {
    if (_annotationManager == null) return;

    // Remove previous marker
    if (_buildMarker != null) {
      await _annotationManager!.delete(_buildMarker!);
      _buildMarker = null;
    }

    // Place new marker
    _buildMarker = await _annotationManager!.create(
      PointAnnotationOptions(
        geometry: tappedPoint,
        textField: '★',
        textSize: 25.0,
        textColor: Colors.red.value,
      ),
    );

    setState(() {
      _selectedPosition = tappedPoint;
      _selectedLocationInfo = null;
      _detectedRoadType = null;
      _setbacks = [];
      _locationConfirmed = false;
      _isFetchingDetails = true;
    });

    final double lat = tappedPoint.coordinates.lat.toDouble();
    final double lng = tappedPoint.coordinates.lng.toDouble();

    // Fetch address and road type in parallel
    final results = await Future.wait([
      fetchAddress(lat, lng),
      fetchNearbyRoadType(lat, lng),
    ]);

    final locationInfo = results[0] as LocationInfo?;
    final roadType = results[1] as String;

    // Fetch setbacks using detected state and user-entered plot area
    final double plotAreaFt =
        double.tryParse(areaController.text) ?? 0.0;
    // backend stores / expects area in square metres (dataset uses m²):
    // 1 m² ≈ 10.7639 ft²
    final double plotArea = plotAreaFt / 10.7639;
    debugPrint('plotArea input: $plotAreaFt sq.ft → converted: ${plotArea.toStringAsFixed(2)} sq.m for backend');
    final String state =
        locationInfo?.state ?? 'Unknown';
    const String buildingType = 'Residential';

    List<dynamic> setbacks = [];
    if (state != 'Unknown' && plotArea > 0) {
      setbacks = await ApiService.getSetbacks(
        state: state,
        buildingType: buildingType,
        plotArea: plotArea,
        roadType: roadType,
        floors: 1,
      );
    }

    if (!mounted) return;
    setState(() {
      _selectedLocationInfo = locationInfo;
      _detectedRoadType = roadType;
      _setbacks = setbacks;
      _isFetchingDetails = false;
    });

    debugPrint('Address: ${locationInfo?.address}');
    debugPrint('State: ${locationInfo?.state}');
    debugPrint('Road type: $roadType');
    debugPrint('Setbacks count: ${setbacks.length}');
  }

  // ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final double lat = _userPosition?.latitude ?? 10.85;
    final double lng = _userPosition?.longitude ?? 76.27;

    return Scaffold(
      appBar: AppBar(title: const Text('Project Details')),
      body: _isLoadingLocation
          ? const Center(child: CircularProgressIndicator())
          : _locationError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _locationError!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Area Input ──────────────────────────
                        TextFormField(
                          controller: areaController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Area (sq.ft)',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Enter area';
                            }
                            if (double.tryParse(value) == null) {
                              return 'Enter valid number';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 15),

                        // ── Standard of Living ──────────────────
                        DropdownButtonFormField<String>(
                          value: stdLiving,
                          decoration: const InputDecoration(
                            labelText: 'Standard of Living',
                            border: OutlineInputBorder(),
                          ),
                          items: ['Basic', 'Economy', 'Standard', 'Premium', 'Luxury']
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => stdLiving = val!),
                        ),

                        const SizedBox(height: 20),

                        // ── Map instruction ─────────────────────
                        const Text(
                          'Mark the location of your desired home by tapping on map!',
                          style: TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 8),

                        // ── Map widget ──────────────────────────
                        Container(
                          height: 300,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: MapWidget(
                              key: ValueKey('map_$lat$lng'),
                              styleUri:
                                  'mapbox://styles/mapbox/standard-satellite',
                              onMapCreated: (controller) async {
                                _mapController = controller;
                                await controller.setCamera(
                                  CameraOptions(
                                    center: Point(
                                        coordinates: Position(lng, lat)),
                                    zoom: 18,
                                  ),
                                );
                                _annotationManager = await controller
                                    .annotations
                                    .createPointAnnotationManager();
                                await _addUserMarker();
                              },
                              onTapListener:
                                  (MapContentGestureContext ctx) {
                                _handleMapTap(ctx.point);
                              },
                            ),
                          ),
                        ),

                        const SizedBox(height: 15),

                        // ── Location details card ───────────────
                        if (_selectedPosition != null) ...[
                          Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  // Coordinates
                                  Row(
                                    children: [
                                      const Icon(Icons.location_pin,
                                          color: Colors.indigo, size: 18),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Lat: ${_selectedPosition!.coordinates.lat.toStringAsFixed(6)}, '
                                          'Lng: ${_selectedPosition!.coordinates.lng.toStringAsFixed(6)}',
                                          style: const TextStyle(
                                              fontSize: 13),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 8),

                                  // Address / loading
                                  if (_isFetchingDetails)
                                    const Row(
                                      children: [
                                        SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        ),
                                        SizedBox(width: 8),
                                        Text('Fetching address…',
                                            style: TextStyle(
                                                fontSize: 13,
                                                color: Colors.grey)),
                                      ],
                                    )
                                  else if (_selectedLocationInfo !=
                                      null) ...[
                                    Text(
                                      _selectedLocationInfo!.address,
                                      style:
                                          const TextStyle(fontSize: 13),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        _infoChip(
                                            'City',
                                            _selectedLocationInfo!
                                                .city),
                                        const SizedBox(width: 6),
                                        _infoChip(
                                            'State',
                                            _selectedLocationInfo!
                                                .state),
                                        const SizedBox(width: 6),
                                        if (_detectedRoadType != null)
                                          _infoChip('Road',
                                              _detectedRoadType!),
                                      ],
                                    ),
                                  ] else
                                    const Text(
                                        'Address not found.',
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey)),

                                  // Setbacks info (if any)
                                  if (!_isFetchingDetails &&
                                      _setbacks.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    const Divider(),
                                    Text(
                                      'Applicable Setbacks (${_setbacks.length} rule${_setbacks.length > 1 ? 's' : ''})',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13),
                                    ),
                                    ..._setbacks.take(3).map((s) => Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Front: ${s['minFrontSetback'] ?? '-'}m | '
                                            'Rear: ${s['minRearSetback'] ?? '-'}m | '
                                            'S1: ${s['minSide1Setback'] ?? '-'}m | '
                                            'S2: ${s['minSide2Setback'] ?? '-'}m',
                                            style: const TextStyle(fontSize: 12),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Proof: Based on ${s['state'] ?? '-'} Building Rules ${s['proof'] ?? '-'}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.indigo,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )),
                                  ],

                                  const SizedBox(height: 10),

                                  // Confirm button
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: _isFetchingDetails
                                          ? null
                                          : () {
                                              setState(() =>
                                                  _locationConfirmed =
                                                      true);
                                              ScaffoldMessenger.of(
                                                      context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                      'Location Confirmed ✓'),
                                                ),
                                              );
                                            },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            _locationConfirmed
                                                ? Colors.green
                                                : Colors.indigo,
                                      ),
                                      icon: Icon(
                                        _locationConfirmed
                                            ? Icons.check_circle
                                            : Icons.location_on,
                                        color: Colors.white,
                                      ),
                                      label: Text(
                                        _locationConfirmed
                                            ? 'Location Confirmed'
                                            : 'Confirm Location',
                                        style: const TextStyle(
                                            color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 25),

                        // ── Draw Plot Layout button ─────────────
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () async {
                              if (!_formKey.currentState!.validate()) {
                                return;
                              }
                              if (!_locationConfirmed) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Please confirm build location')),
                                );
                                return;
                              }

                              final plotData =
                                  await Navigator.push<Map<String, dynamic>>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlotDrawingScreen(
                                    latitude: _selectedPosition!
                                        .coordinates.lat
                                        .toDouble(),
                                    longitude: _selectedPosition!
                                        .coordinates.lng
                                        .toDouble(),
                                  ),
                                ),
                              );

                              if (plotData != null && mounted) {
                                final calculatedArea =
                                    (plotData['areaSqFt'] as double?) ?? 0.0;
                                final drawnLengthFt =
                                    (plotData['lengthFt'] as double?) ?? 0.0;
                                final drawnWidthFt =
                                    (plotData['widthFt'] as double?) ?? 0.0;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => TwoDLayoutScreen(
                                      area: calculatedArea,
                                      stdLiving: stdLiving,
                                      state: _selectedLocationInfo?.state ?? '',
                                      plotArea: calculatedArea,
                                      roadType: _detectedRoadType ?? 'LOCAL',
                                      initialSetbacks: _setbacks,
                                      plotLengthFt: drawnLengthFt,
                                      plotWidthFt: drawnWidthFt,
                                    ),
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.indigo,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 15),
                            ),
                            child: const Text(
                              'Draw Plot Layout',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _infoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.indigo.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.indigo.shade200),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(fontSize: 11, color: Colors.indigo.shade800),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// 2D LAYOUT SCREEN
// ─────────────────────────────────────────────
class TwoDLayoutScreen extends StatefulWidget {
  final double area;
  final String stdLiving;
  final String state;
  final double plotArea;
  final String roadType;
  final List<dynamic> initialSetbacks;
  final double plotLengthFt;
  final double plotWidthFt;

  const TwoDLayoutScreen({
    super.key,
    required this.area,
    required this.stdLiving,
    required this.state,
    required this.plotArea,
    required this.roadType,
    required this.initialSetbacks,
    required this.plotLengthFt,
    required this.plotWidthFt,
  });

  @override
  State<TwoDLayoutScreen> createState() => _TwoDLayoutScreenState();
}

class _TwoDLayoutScreenState extends State<TwoDLayoutScreen> {
  final _formKey = GlobalKey<FormState>();

  int floors = 1;
  double builtUpArea = 0;
  String builtUpAreaRange = '';
  int attachedBedrooms = 1;
  int nonAttachedBedrooms = 1;
  String designStyle = 'Kerala Style';

  List<String> areaRanges = []; // dynamic ranges (strings)
  List<dynamic> setbacks = [];

  // helper to compute road width multiplier from roadType
  double getRoadWidthMultiplier(String roadType) {
    switch (roadType.toUpperCase()) {
      case 'NH':
        return 1.5;
      case 'SH':
        return 1.2;
      default:
        return 1.0;
    }
  }

  // compute built-up given current floors and setbacks
  void _recalculateBuiltUp() {
    debugPrint('');
    debugPrint('═══════════════════════════════════════════════════════════════');
    debugPrint('BUILT-UP AREA CALCULATION');
    debugPrint('═══════════════════════════════════════════════════════════════');
    
    // Use actual drawn plot dimensions from PlotDrawingScreen
    final plotLength = widget.plotLengthFt;
    final plotWidth  = widget.plotWidthFt;
    debugPrint('📐 Input Parameters:');
    debugPrint('  • Plot Area: ${widget.plotArea} sq.ft');
    debugPrint('  • Plot Length (drawn): ${plotLength.toStringAsFixed(2)} ft');
    debugPrint('  • Plot Width (drawn): ${plotWidth.toStringAsFixed(2)} ft');
    debugPrint('  • Floors: $floors');
    debugPrint('  • State: ${widget.state}');
    debugPrint('  • Road Type: ${widget.roadType}');
    
    final double buildingHeight = floors * 3.0;
    final double roadMultiplier = getRoadWidthMultiplier(widget.roadType);
    debugPrint('');
    debugPrint('🏗️ Calculated Parameters:');
    debugPrint('  • Building Height: $buildingHeight m (floors × 3m)');
    debugPrint('  • Road Width Multiplier: $roadMultiplier (${widget.roadType})');

    // filter the list for height + road width rules
    debugPrint('');
    debugPrint('📋 Available Setback Rules: ${setbacks.length}');
    final List<dynamic> applicable = setbacks.where((s) {
      final minH = (s['minHeight'] as num?)?.toDouble() ?? 0;
      final maxH = (s['maxHeight'] as num?)?.toDouble() ?? double.infinity;
      if (buildingHeight < minH || buildingHeight > maxH) return false;

      final minRoad = (s['minRoadWidth'] as num?)?.toDouble() ?? 0;
      final maxRoad = (s['maxRoadWidth'] as num?)?.toDouble() ?? double.infinity;
      final effectiveRoad = ((s['maxRoadWidth'] as num?)?.toDouble() ?? 0) * roadMultiplier;
      if (!(minRoad <= effectiveRoad && effectiveRoad <= maxRoad)) return false;

      return true;
    }).toList();

    debugPrint('  • Applicable Rules: ${applicable.length}');
    
    if (applicable.isEmpty) {
      builtUpArea = 0;
      debugPrint('');
      debugPrint('⚠️ WARNING: No applicable setback rules found!');
    } else {
     final rule = applicable.first;

      const meterToFeet = 3.28084;

      final front = ((rule['minFrontSetback'] as num?)?.toDouble() ?? 0) * meterToFeet;
      final rear  = ((rule['minRearSetback'] as num?)?.toDouble() ?? 0) * meterToFeet;
      final side1 = ((rule['minSide1Setback'] as num?)?.toDouble() ?? 0) * meterToFeet;
      final side2 = ((rule['minSide2Setback'] as num?)?.toDouble() ?? 0) * meterToFeet;
      debugPrint('');
      debugPrint('🎯 Applied Setback Rule:');
      debugPrint('  • Front Setback: $front ft');
      debugPrint('  • Rear Setback: $rear ft');
      debugPrint('  • Side 1 Setback: $side1 ft');
      debugPrint('  • Side 2 Setback: $side2 ft');

      final effLength = (plotLength - (front + rear)).clamp(0, double.infinity) as double;
      final effWidth = (plotWidth - (side1 + side2)).clamp(0, double.infinity) as double;
      final unitArea = effLength * effWidth;
      
      debugPrint('');
      debugPrint('📏 Unit Floor Area Calculation:');
      debugPrint('  • Plot Length: ${plotLength.toStringAsFixed(2)} ft');
      debugPrint('  • Plot Width: ${plotWidth.toStringAsFixed(2)} ft');
      debugPrint('  • Effective Length (after front+rear setbacks): ${effLength.toStringAsFixed(2)} ft');
      debugPrint('  • Effective Width (after side setbacks): ${effWidth.toStringAsFixed(2)} ft');
      debugPrint('  • Unit Floor Area: ${unitArea.toStringAsFixed(2)} sq.ft (length × width)');
      
      builtUpArea = unitArea * floors;
      debugPrint('');
      debugPrint('✅ TOTAL BUILT-UP AREA: ${builtUpArea.toStringAsFixed(2)} sq.ft');
      debugPrint('   (Unit Area × Floors = ${unitArea.toStringAsFixed(2)} × $floors)');
    }

    // build ranges
    areaRanges = [];
    const minArea = 300.0;
    const step = 250.0;
    debugPrint('');
    debugPrint('📊 Built-Up Area Ranges (step size: $step sq.ft):');
    if (builtUpArea >= minArea) {
      double start = minArea;
      while (start < builtUpArea) {
        double end = start + step;
        if (end > builtUpArea) end = builtUpArea;
        areaRanges.add('${start.toInt()} - ${end.toInt()}');
        start = end;
      }
      // show larger ranges first
      areaRanges = areaRanges.reversed.toList();
      debugPrint('  Ranges Generated (descending):');
      for (final range in areaRanges) {
        debugPrint('    • $range sq.ft');
      }
    } else {
      debugPrint('  ❌ Built-up area < $minArea sq.ft. No ranges generated.');
    }

    // select first option if available
    if (areaRanges.isNotEmpty) {
      builtUpAreaRange = areaRanges.first;
      // compute numeric midpoint for area value
      final parts = builtUpAreaRange.split('-');
      if (parts.length == 2) {
        final a = double.tryParse(parts[0].trim()) ?? 0;
        final b = double.tryParse(parts[1].trim()) ?? 0;
        builtUpArea = (a + b) / 2;
      }
      debugPrint('');
      debugPrint('🎯 Default Selection: $builtUpAreaRange sq.ft (midpoint = ${builtUpArea.toStringAsFixed(2)} sq.ft)');
    } else {
      builtUpAreaRange = '';
      debugPrint('');
      debugPrint('🎯 No Range Selected (no valid ranges available)');
    }
    debugPrint('═══════════════════════════════════════════════════════════════');
    debugPrint('');
  }

  @override
  void initState() {
    super.initState();
    setbacks = widget.initialSetbacks;
    _recalculateBuiltUp();
  }

  Widget _counterWidget(
      String title, int value, Function(int) onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title),
        Row(
          children: [
            IconButton(
              onPressed: () {
                if (value > 0) onChanged(value - 1);
              },
              icon: const Icon(Icons.remove),
            ),
            Text(value.toString()),
            IconButton(
              onPressed: () => onChanged(value + 1),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('2D Layout Details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Number of Floors'),
              Row(
                children: [1, 2, 3].map((floor) {
                  return Row(
                    children: [
                      Radio<int>(
                        value: floor,
                        groupValue: floors,
                        onChanged: (value) {
                          setState(() {
                            floors = value!;
                            _recalculateBuiltUp();
                          });
                        },
                      ),
                      Text('$floor'),
                    ],
                  );
                }).toList(),
              ),

              const SizedBox(height: 15),

              DropdownButtonFormField<String>(
                value: builtUpAreaRange.isNotEmpty ? builtUpAreaRange : null,
                decoration: const InputDecoration(
                  labelText: 'Built-up Area (sq.ft)',
                  border: OutlineInputBorder(),
                ),
                items: areaRanges
                    .map((r) => DropdownMenuItem<String>(
                        value: r, child: Text('$r sq.ft')))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    builtUpAreaRange = value!;
                    final parts = value.split('-');
                    if (parts.length == 2) {
                      final a = double.tryParse(parts[0].trim()) ?? 0;
                      final b = double.tryParse(parts[1].trim()) ?? 0;
                      builtUpArea = (a + b) / 2;
                    }
                  });
                },
                validator: (val) {
                  if (builtUpArea < 300) {
                    return 'Built-up area must be at least 300';
                  }
                  if (areaRanges.isEmpty) {
                    return 'No valid built-up area calculated';
                  }
                  return null;
                },
              ),
              if (builtUpArea < 300)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Calculated built-up area is less than 300 sq.ft',
                    style: TextStyle(color: Colors.red),
                  ),
                ),

              const SizedBox(height: 20),

              _counterWidget('Attached Bedrooms', attachedBedrooms,
                  (val) => setState(() => attachedBedrooms = val)),

              _counterWidget(
                  'Non-Attached Bedrooms',
                  nonAttachedBedrooms,
                  (val) =>
                      setState(() => nonAttachedBedrooms = val)),

              const SizedBox(height: 20),

              DropdownButtonFormField<String>(
                value: designStyle,
                decoration: const InputDecoration(
                  labelText: 'Design Style',
                  border: OutlineInputBorder(),
                ),
                items: ['Kerala Style', 'Contemporary', 'Colonial']
                    .map((item) =>
                        DropdownMenuItem(value: item, child: Text(item)))
                    .toList(),
                onChanged: (value) =>
                    setState(() => designStyle = value!),
              ),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (builtUpArea < 300 || areaRanges.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Please adjust floors or inputs to get at least 300 sq.ft'),
                        ),
                      );
                      return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MaterialInputScreen(
                          area: builtUpArea,
                          stdLiving: widget.stdLiving,
                          floors: floors,
                          attachedBedrooms: attachedBedrooms,
                          nonAttachedBedrooms: nonAttachedBedrooms,
                          designStyle: designStyle,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: const Text(
                    'Next',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// MATERIAL INPUT SCREEN
// ─────────────────────────────────────────────
class MaterialInputScreen extends StatefulWidget {
  final double area;
  final String stdLiving;
  final int floors;
  final int attachedBedrooms;
  final int nonAttachedBedrooms;
  final String designStyle;

  const MaterialInputScreen({
    super.key,
    required this.area,
    required this.stdLiving,
    required this.floors,
    required this.attachedBedrooms,
    required this.nonAttachedBedrooms,
    required this.designStyle,
  });

  @override
  State<MaterialInputScreen> createState() =>
      _MaterialInputScreenState();
}

class _MaterialInputScreenState extends State<MaterialInputScreen> {
  String wallMaterial = 'Laterite stone';
  String roofStyle = 'Flat';
  String roofMaterial = 'Concrete';
  String floorMaterial = 'Marble';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Material Details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              value: wallMaterial,
              decoration: const InputDecoration(
                labelText: 'Wall Material',
                border: OutlineInputBorder(),
              ),
              items: [
                'Laterite stone',
                'Laterite blocks',
                'Burnt clay bricks'
              ]
                  .map((e) =>
                      DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (val) =>
                  setState(() => wallMaterial = val!),
            ),

            const SizedBox(height: 15),

            DropdownButtonFormField<String>(
              value: roofStyle,
              decoration: const InputDecoration(
                labelText: 'Roof Style',
                border: OutlineInputBorder(),
              ),
              items: ['Flat', 'Sloped', 'Combined']
                  .map((e) =>
                      DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (val) => setState(() => roofStyle = val!),
            ),

            const SizedBox(height: 15),

            DropdownButtonFormField<String>(
              value: roofMaterial,
              decoration: const InputDecoration(
                labelText: 'Roof Material',
                border: OutlineInputBorder(),
              ),
              items: ['Concrete', 'Clay Tiles', 'GI Sheet']
                  .map((e) =>
                      DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (val) =>
                  setState(() => roofMaterial = val!),
            ),

            const SizedBox(height: 15),

            DropdownButtonFormField<String>(
              value: floorMaterial,
              decoration: const InputDecoration(
                labelText: 'Floor Material',
                border: OutlineInputBorder(),
              ),
              items: [
                'Ceramic Tiles',
                'Cement',
                'Mosaic Tiles',
                'Marble'
              ]
                  .map((e) =>
                      DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (val) =>
                  setState(() => floorMaterial = val!),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ResultScreen(
                        area: widget.area,
                        stdLiving: widget.stdLiving,
                        floors: widget.floors,
                        attachedBedrooms: widget.attachedBedrooms,
                        nonAttachedBedrooms: widget.nonAttachedBedrooms,
                        designStyle: widget.designStyle,
                        wallMaterial: wallMaterial,
                        roofMaterial: roofMaterial,
                        floorMaterial: floorMaterial,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: const Text(
                  'Get Result',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// RESULT SCREEN
// ─────────────────────────────────────────────
class ResultScreen extends StatelessWidget {
  final double area;
  final String stdLiving;
  final int floors;
  final int attachedBedrooms;
  final int nonAttachedBedrooms;
  final String designStyle;
  final String wallMaterial;
  final String roofMaterial;
  final String floorMaterial;

  const ResultScreen({
    super.key,
    required this.area,
    required this.stdLiving,
    required this.floors,
    required this.attachedBedrooms,
    required this.nonAttachedBedrooms,
    required this.designStyle,
    required this.wallMaterial,
    required this.roofMaterial,
    required this.floorMaterial,
  });

  @override
  Widget build(BuildContext context) {
    final costCalculator = CostCalculator(
      area: area,
      stdLiving: stdLiving,
      floors: floors,
      attachedBedrooms: attachedBedrooms,
      nonAttachedBedrooms: nonAttachedBedrooms,
      designStyle: designStyle,
      wallMaterial: wallMaterial,
      roofMaterial: roofMaterial,
      floorMaterial: floorMaterial,
    );

    final costBreakdown = costCalculator.calculateDetailedCost();
    final totalCost = costBreakdown['totalCost']!;

    return Scaffold(
      appBar: AppBar(title: const Text('Estimated Result')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset('assets/plan.jpeg', width: 400),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Project Summary',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow('Built-up Area',
                        '${area.toStringAsFixed(0)} sq.ft'),
                    _buildInfoRow('Standard of Living', stdLiving),
                    _buildInfoRow('Floors', '$floors'),
                    _buildInfoRow(
                        'Attached Bedrooms', '$attachedBedrooms'),
                    _buildInfoRow('Non-Attached Bedrooms',
                        '$nonAttachedBedrooms'),
                    _buildInfoRow('Design Style', designStyle),
                    const Divider(height: 20),
                    _buildInfoRow('Wall Material', wallMaterial),
                    _buildInfoRow('Roof Material', roofMaterial),
                    _buildInfoRow('Floor Material', floorMaterial),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cost Breakdown',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo),
                    ),
                    const SizedBox(height: 12),
                    _buildCostRow('Base Construction Cost',
                        costBreakdown['baseCost']!),
                    _buildCostRow('Material Adjustments',
                        costBreakdown['materialAdjustment']!),
                    _buildCostRow('Bathroom Adjustment',
                        costBreakdown['bathroomAdjustment']!),
                    _buildCostRow('Design Style Adjustment',
                        costBreakdown['designAdjustment']!),
                    _buildCostRow('Floor Adjustment',
                        costBreakdown['floorAdjustment']!),
                    const Divider(height: 20, thickness: 2),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Estimated Cost:',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '₹${_formatIndianCurrency(totalCost.toInt())}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            Card(
              elevation: 4,
              color: Colors.indigo.shade50,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Final Estimated Cost:',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '₹${_formatIndianCurrency(totalCost.toInt())}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // AI Advisory
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  childrenPadding: const EdgeInsets.all(16),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.indigo.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.lightbulb,
                        color: Colors.indigo, size: 28),
                  ),
                  title: const Text(
                    'AI Construction Advisory',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo),
                  ),
                  subtitle: const Text(
                    'Smart tips to understand and optimize your construction',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.info_outline,
                                  color: Colors.blue.shade700,
                                  size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Why Your Cost Is This Much',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade900),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            costCalculator.generateCostExplanation(),
                            style: const TextStyle(
                                fontSize: 14, height: 1.5),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.savings_outlined,
                                  color: Colors.green.shade700,
                                  size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'How You Can Reduce Cost',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade900),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            costCalculator.generateCostReductionTips(),
                            style: const TextStyle(
                                fontSize: 14, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 14, color: Colors.black87)),
          Text(value,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black)),
        ],
      ),
    );
  }

  Widget _buildCostRow(String label, double value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 14, color: Colors.black87)),
          Text(
            '₹${_formatIndianCurrency(value.toInt())}',
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black),
          ),
        ],
      ),
    );
  }

  String _formatIndianCurrency(int amount) {
    if (amount < 1000) return amount.toString();
    final numStr = amount.toString();
    final lastThree = numStr.substring(numStr.length - 3);
    var otherNumbers = numStr.substring(0, numStr.length - 3);
    final suffix = otherNumbers.isNotEmpty ? ',$lastThree' : lastThree;
    final result = otherNumbers.replaceAllMapped(
      RegExp(r'(\d)(?=(\d\d)+$)'),
      (m) => '${m[1]},',
    );
    return result + suffix;
  }
}
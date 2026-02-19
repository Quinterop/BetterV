import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_osm_plugin/flutter_osm_plugin.dart';
import 'package:flutter_compass/flutter_compass.dart';

import 'package:velib_dogshit/stations_api.dart';
import 'package:velib_dogshit/station.dart';
import 'package:velib_dogshit/widgets/station_pin.dart';
import 'package:velib_dogshit/widgets/station_popup.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  // final MapOptions mapOptions = MapOptions(
  //   center: LatLng(48.8566, 2.3522),
  //   zoom: 12,
  //   minZoom: 10,
  //   maxZoom: 18,
  // );

  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with OSMMixinObserver {
  late final MapController _mapController;
  final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>();
  int _elecLevel = 0;
  int _btnPressed = 0;
  bool _isCentered = false;
  bool _canRotate = true;
  bool _lockNorth = false;
  List<Station> _allStations = [];
  Timer? _viewportDebounce;
  final Map<String, Station> _stationByCode = {};
  final Set<String> _visibleStationCodes = {};
  static const double _viewportMarginMeters = 200.0;
  static const double _basePinSize = 120.0;
  static const double _baseLabelFontSize = 40.0;

  @override
  void initState() {
    super.initState();
    _mapController = MapController.customLayer(
      customTile: CustomTile(
        sourceName: "carto-dark",
        tileExtension: ".png",
        minZoomLevel: 2,
        maxZoomLevel: 19,
        urlsServers: [
          TileURLs(
            url: "https://{s}.basemaps.cartocdn.com/dark_all/",
            subdomains: ["a", "b", "c", "d"],
          ),
        ],
        tileSize: 256,
      ),
      initMapWithUserPosition: UserTrackingOption(
        enableTracking: true,
        unFollowUser: true,
      ),
      // useExternalTracking: false,
    );
    _mapController.addObserver(this);
  }

  @override
  void dispose() {
    _viewportDebounce?.cancel();
    _mapController.removeObserver(this);
    _mapController.dispose();
    super.dispose();
  }

  double _distanceMeters({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    const earthRadius = 6371000.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  double _degToRad(double deg) => deg * (math.pi / 180.0);

  Station? _findNearestStation(GeoPoint point, {double maxDistance = 120}) {
    final Iterable<Station> candidates = _visibleStationCodes.isEmpty
        ? _allStations
        : _visibleStationCodes
              .map((code) => _stationByCode[code])
              .whereType<Station>();

    Station? closest;
    var closestDistance = double.infinity;
    for (final station in candidates) {
      final distance = _distanceMeters(
        lat1: point.latitude,
        lon1: point.longitude,
        lat2: station.lat,
        lon2: station.lon,
      );
      if (distance < closestDistance) {
        closestDistance = distance;
        closest = station;
      }
    }

    if (closest == null || closestDistance > maxDistance) {
      return null;
    }
    return closest;
  }

  void _handleStationTap(GeoPoint point) {
    debugPrint(
      "tap geo=${point.latitude},${point.longitude} visible=${_visibleStationCodes.length}",
    );
    final station = _findNearestStation(point);
    if (station == null) {
      debugPrint("tap no station match");
      return;
    }
    final navContext = _rootNavigatorKey.currentContext;
    if (navContext == null) {
      return;
    }

    showStationPopup(navContext, station: station);
  }

  List<Station> _filterStations(
    List<Station> stationList, {
    GeoPoint? drawCenter,
    int? drawRange,
    BoundingBox? bounds,
  }) {
    var filtered = stationList;
    if (bounds != null) {
      filtered = filtered
          .where(
            (station) => bounds.inBoundingBox(
              GeoPoint(latitude: station.lat, longitude: station.lon),
            ),
          )
          .toList();
    }
    if (drawCenter != null && drawRange != null) {
      filtered = filtered
          .where(
            (station) =>
                _distanceMeters(
                  lat1: drawCenter.latitude,
                  lon1: drawCenter.longitude,
                  lat2: station.lat,
                  lon2: station.lon,
                ) <=
                drawRange.toDouble(),
          )
          .toList();
    }
    return filtered;
  }

  Future<void> _addPins(List<Station> stationList) async {
    for (final station in stationList) {
      final xValue =
          station.nbBike +
          station.nbEbike +
          station.nbBikeOverflow +
          station.nbEBikeOverflow -
          (station.nbBikeBlockedToCollect +
              station.nbBikeBlockedToFixInStation);
      final yValue =
          station.nbDock +
          station.nbEDock +
          station.nbBikeOverflow +
          station.nbEBikeOverflow;
      await _mapController.addMarker(
        GeoPoint(latitude: station.lat, longitude: station.lon),
        markerIcon: MarkerIcon(
          iconWidget: GestureDetector(
            onTap: () => showStationPopup(context, station: station),
            child: PinWidget(
              selectedIndex: !station.working ? 3 : _btnPressed,
              size: _basePinSize,
              x: xValue,
              y: yValue,
              labelFontSize: _baseLabelFontSize,
              labels: [
                (station.nbEbike + station.nbEBikeOverflow).toString(),
                (station.nbBike + station.nbBikeOverflow).toString(),
                (station.nbFreeDock +
                        station.nbFreeEDock +
                        station.maxBikeOverflow)
                    .toString(),
                "💀",
              ],
              borderBackgroundColor: (station.maxBikeOverflow == 0)
                  ? Colors.white
                  : Colors.orange,
            ),
          ),
        ),
      );
    }
  }

  Future<void> _switchPins() async {
    final List<Station> visibleStations = _stationByCode.entries
        .where((entry) => _visibleStationCodes.contains(entry.key))
        .map((entry) => entry.value)
        .toList();

    debugPrint("switchPins visible=${visibleStations.length}");
    final points = visibleStations
        .map(
          (station) => GeoPoint(latitude: station.lat, longitude: station.lon),
        )
        .toList();
    if (points.isNotEmpty) {
      await _mapController.removeMarkers(points);
    }
    await _addPins(visibleStations);
  }

  Future<void> _refreshPins({BoundingBox? bounds}) async {
    final zoom = await _mapController.getZoom();
    if (zoom <= 12.5) {
      final points = _visibleStationCodes
          .map((code) => _stationByCode[code])
          .where((station) => station != null)
          .map(
            (station) =>
                GeoPoint(latitude: station!.lat, longitude: station.lon),
          )
          .toList();
      if (points.isNotEmpty) {
        await _mapController.removeMarkers(points);
      }
      _visibleStationCodes.clear();
      return;
    }
    if (_allStations.isEmpty) {
      return;
    }
    final expandedBounds = bounds == null
        ? null
        : _expandBoundsMeters(bounds, _viewportMarginMeters);
    final filtered = _filterStations(_allStations, bounds: expandedBounds);
    final nextCodes = filtered
        .where((station) => station.code.isNotEmpty)
        .map((station) => station.code)
        .toSet();
    final toRemove = _visibleStationCodes.difference(nextCodes);
    final toAdd = nextCodes.difference(_visibleStationCodes);

    if (toRemove.isNotEmpty) {
      final points = toRemove
          .map((code) => _stationByCode[code])
          .where((station) => station != null)
          .map(
            (station) =>
                GeoPoint(latitude: station!.lat, longitude: station.lon),
          )
          .toList();
      if (points.isNotEmpty) {
        await _mapController.removeMarkers(points);
      }
    }

    if (toAdd.isNotEmpty) {
      final stationsToAdd = filtered
          .where((station) => station.code.isNotEmpty)
          .where((station) => toAdd.contains(station.code))
          .toList();
      if (stationsToAdd.isNotEmpty) {
        await _addPins(stationsToAdd);
      }
    }

    _visibleStationCodes
      ..clear()
      ..addAll(nextCodes);
  }

  BoundingBox _expandBoundsMeters(BoundingBox bounds, double marginMeters) {
    final centerLat = (bounds.north + bounds.south) / 2;
    final latMeters = 111320.0;
    final dLat = marginMeters / latMeters;
    final dLon = marginMeters / (latMeters * math.cos(_degToRad(centerLat)));
    return BoundingBox(
      north: (bounds.north + dLat).clamp(-86.0, 86.0),
      east: (bounds.east + dLon).clamp(-180.0, 180.0),
      south: (bounds.south - dLat).clamp(-86.0, 86.0),
      west: (bounds.west - dLon).clamp(-180.0, 180.0),
    );
  }

  Future<void> _populateMap() async {
    try {
      final List<Station> stationList = await StationsApi.fetchStations();
      debugPrint("Loaded ${stationList.length} stations");
      final bounds = await _mapController.bounds;

      _allStations = stationList;
      _stationByCode
        ..clear()
        ..addEntries(
          stationList
              .where((station) => station.code.isNotEmpty)
              .map((station) => MapEntry(station.code, station)),
        );
      await _refreshPins(bounds: bounds);
    } catch (e, st) {
      debugPrint("populateMap error: $e");
      debugPrint(st.toString());
    }
  }

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _rootNavigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        body: StreamBuilder<CompassEvent>(
          stream: FlutterCompass.events,
          builder: (context, snapshot) {
            final heading = snapshot.data?.heading;
            if (heading == null) return const SizedBox.shrink();
            return Stack(
              children: [
                OSMFlutter(
                  controller: _mapController,
                  osmOption: OSMOption(
                    zoomOption: ZoomOption(initZoom: 15),
                    enableRotationByGesture: true,
                    userLocationMarker: UserLocationMaker(
                      personMarker: MarkerIcon(
                        iconWidget: const Icon(
                          Icons.my_location,
                          color: Colors.blueAccent,
                          size: 36,
                        ),
                      ),
                      directionArrowMarker: MarkerIcon(
                        iconWidget: Icon(Icons.navigation, size: 35),
                      ),
                    ),
                  ),
                ),
                Visibility(
                  visible: _isCentered,
                  child: Transform.rotate(
                    angle: heading * math.pi / 180,
                    child: const Center(
                      child: Icon(
                        Icons.north_rounded,
                        color: Colors.orange,
                        size: 28,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: FloatingActionButton.small(
                    backgroundColor: Colors.black54,
                    onPressed: () async {
                      setState(() {
                        _isCentered = true;
                      });
                      try {
                        await _mapController.currentLocation();
                        await _mapController.setZoom(zoomLevel: 16);
                      } catch (_) {}
                      Future.delayed(const Duration(milliseconds: 100), () {
                        if (!mounted) {
                          return;
                        }
                        setState(() {
                          _isCentered = true;
                        });
                      });
                    },
                    child: const Icon(Icons.my_location_outlined),
                  ),
                ),
                Positioned(
                  bottom: 10,
                  left: 60,
                  child: FloatingActionButton.small(
                    backgroundColor: Colors.black54,
                    onPressed: () async {
                      try {
                        await Future.wait([_populateMap()]);
                      } catch (e, st) {
                        debugPrint("populateMap button error: $e");
                        debugPrint(st.toString());
                      }
                    },
                    child: const Icon(Icons.autorenew_outlined),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Transform.rotate(
                    angle: heading * math.pi / 180,
                    child: IconButton(
                      onPressed: () {
                        setState(() {
                          _canRotate = !_canRotate;
                          _lockNorth = !_lockNorth;
                        });
                        if (_lockNorth) {
                          _mapController.rotateMapCamera(0);
                        }
                      },
                      icon: Icon(
                        Icons.north_rounded,
                        color: Colors.orange,
                        size: 28,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        padding: const EdgeInsets.all(10), // controls diameter
                        shape: CircleBorder(
                          side: BorderSide(
                            color: _lockNorth ? Colors.red : Colors.black,
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    // mainAxisSize: MainAxisSize.min, // hug content, don’t fill
                    // crossAxisAlignment: CrossAxisAlignment.end, // line up to the anchor side
                    children: [
                      IconButton(
                        onPressed: () {
                          setState(() {
                            if (_btnPressed == 0) {
                              _elecLevel = (_elecLevel + 1) % 3;
                            }
                            _btnPressed = 0;
                          });
                          _switchPins();
                        },
                        icon: const Icon(Icons.electric_bolt_sharp, size: 18),
                        style: IconButton.styleFrom(
                          backgroundColor: _btnPressed == 0
                              ? Colors.white54
                              : Colors.black54,
                          padding: const EdgeInsets.all(
                            10,
                          ), // controls diameter
                          shape: CircleBorder(
                            side: BorderSide(
                              color: _elecLevel == 1
                                  ? Colors.red
                                  : _elecLevel == 2
                                  ? Colors.orange
                                  : Colors.green,
                              width: 1,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _btnPressed = 1;
                          });
                          _switchPins();
                        },
                        icon: const Icon(Icons.pedal_bike_sharp, size: 18),
                        style: IconButton.styleFrom(
                          backgroundColor: _btnPressed == 1
                              ? Colors.white54
                              : Colors.black54,
                          padding: const EdgeInsets.all(
                            10,
                          ), // controls diameter
                          shape: const CircleBorder(),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _btnPressed = 2;
                          });
                          _switchPins();
                        },
                        icon: const Icon(Icons.local_parking_sharp, size: 18),
                        style: IconButton.styleFrom(
                          backgroundColor: _btnPressed == 2
                              ? Colors.white54
                              : Colors.black54,
                          padding: const EdgeInsets.all(
                            10,
                          ), // controls diameter
                          shape: const CircleBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Future<void> mapIsReady(bool isReady) async {
    // Method implementation
  }

  @override
  void onMarkerClicked(GeoPoint point) {
    super.onMarkerClicked(point);
    debugPrint("onMarkerClicked");
    _handleStationTap(point);
  }

  @override
  void onSingleTap(GeoPoint position) {
    super.onSingleTap(position);
    debugPrint("onSingleTap");
    _handleStationTap(position);
  }

  @override
  void onRegionChanged(Region region) {
    super.onRegionChanged(region); // required by @mustCallSuper
    _viewportDebounce?.cancel();
    _viewportDebounce = Timer(const Duration(milliseconds: 250), () async {
      await _refreshPins(bounds: region.boundingBox);
    });
    _isCentered = false;
  }
}

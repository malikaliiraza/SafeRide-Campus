import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/app_theme.dart';
import '../tracking/location_service.dart';
import 'map_view_model.dart';

/// Live map tracking (v0.7.0): the phone's own GPS position on an
/// OpenStreetMap map, with the trail of real fixes collected while this
/// screen is open.
///
/// Honest scope: this map shows *this phone's* GPS because the phone is
/// on the bus. There is no backend tracking other buses — sharing the
/// bus location with parents is still on the roadmap, and the screen
/// says so. Recorded trips store no coordinates, so the path is the
/// live trail of this session's real fixes; it starts empty and is never
/// seeded. When there is no GPS fix the map does not render at all — the
/// screen shows the empty state instead.
class LiveMapScreen extends StatefulWidget {
  const LiveMapScreen({super.key});

  @override
  State<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends State<LiveMapScreen> {
  static const double _initialZoom = 16;
  static const double _minZoom = 3;
  static const double _maxZoom = 18;

  final LocationService _location = const LocationService();
  final MapViewModel _viewModel = MapViewModel();
  final MapController _mapController = MapController();

  StreamSubscription<LiveLocation>? _subscription;
  LocationStatus? _status;
  bool _loading = true;
  bool _mapReady = false;
  double _zoom = _initialZoom;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  Future<void> _begin() async {
    if (mounted) setState(() => _loading = true);
    final status = await _location.ensurePermission();
    if (!mounted) return;
    setState(() {
      _status = status;
      _loading = false;
    });
    if (status != LocationStatus.granted) return;
    final first = await _location.currentPosition();
    if (first != null && mounted) _onFix(first);
    _subscription = _location.positionStream().listen(
      _onFix,
      onError: (_) {},
    );
  }

  void _onFix(LiveLocation fix) {
    if (!mounted) return;
    final point = LatLng(fix.latitude, fix.longitude);
    _viewModel.applyFix(point);
    if (_viewModel.followMe && _mapReady) {
      _mapController.move(point, _zoom);
    }
  }

  void _zoomBy(double delta) {
    if (!_mapReady) return;
    _zoom = (_zoom + delta).clamp(_minZoom, _maxZoom);
    _mapController.move(_mapController.camera.center, _zoom);
  }

  void _centreOnMe() {
    final centre = _viewModel.centre;
    if (centre != null) _mapController.move(centre, _zoom);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _mapController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live map')),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          if (_loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!_viewModel.hasPosition) {
            return _EmptyState(
              status: _status,
              onTryAgain: _begin,
            );
          }
          return _MapBody(
            viewModel: _viewModel,
            mapController: _mapController,
            onMapReady: () => _mapReady = true,
            onZoomIn: () => _zoomBy(1),
            onZoomOut: () => _zoomBy(-1),
            onCentreOnMe: _centreOnMe,
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.status, required this.onTryAgain});

  final LocationStatus? status;
  final VoidCallback onTryAgain;

  String get _detail {
    return switch (status) {
      LocationStatus.denied ||
      LocationStatus.deniedForever =>
        'Location permission is off for this app.',
      LocationStatus.serviceDisabled => 'Location services are off.',
      _ => 'No GPS fix yet.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppTheme.spacing),
      children: [
        const SizedBox(height: 48),
        const Icon(Icons.location_off, size: 64, color: AppTheme.alertAmber),
        const SizedBox(height: 16),
        const Text(
          'Location unavailable — turn on location to see your bus on the map',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          _detail,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: onTryAgain,
          icon: const Icon(Icons.refresh),
          label: const Text('Try again'),
        ),
        const SizedBox(height: 24),
        const Text(
          'This map shows this phone\u2019s GPS because the phone is on '
          'the bus. There is no backend tracking other buses — that is '
          'on the roadmap.',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _MapBody extends StatelessWidget {
  const _MapBody({
    required this.viewModel,
    required this.mapController,
    required this.onMapReady,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onCentreOnMe,
  });

  final MapViewModel viewModel;
  final MapController mapController;
  final VoidCallback onMapReady;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onCentreOnMe;

  @override
  Widget build(BuildContext context) {
    final centre = viewModel.centre!;
    final trail = viewModel.pathPoints;
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: mapController,
                options: MapOptions(
                  initialCenter: centre,
                  initialZoom: 16,
                  minZoom: 3,
                  maxZoom: 18,
                  onMapReady: onMapReady,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName:
                        'com.malikaliiraza.saferide_campus',
                  ),
                  if (trail.length > 1)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: trail,
                          color: AppTheme.primaryTeal,
                          strokeWidth: 4,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      for (final point in trail)
                        Marker(
                          point: point,
                          width: 10,
                          height: 10,
                          child: Container(
                            decoration: const BoxDecoration(
                              color: AppTheme.primaryTeal,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      Marker(
                        point: centre,
                        width: 180,
                        height: 64,
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryTeal,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'You — on the bus',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.directions_bus,
                              color: AppTheme.primaryTeal,
                              size: 32,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Positioned(
                right: 12,
                top: 12,
                child: Column(
                  children: [
                    _MapControlButton(
                      icon: Icons.add,
                      tooltip: 'Zoom in',
                      onPressed: onZoomIn,
                    ),
                    const SizedBox(height: 8),
                    _MapControlButton(
                      icon: Icons.remove,
                      tooltip: 'Zoom out',
                      onPressed: onZoomOut,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          color: Theme.of(context).cardColor,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacing,
            vertical: 8,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onCentreOnMe,
                      icon: const Icon(Icons.my_location),
                      label: const Text('Centre on me'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text('Follow me'),
                  Switch(
                    value: viewModel.followMe,
                    onChanged: viewModel.setFollowMe,
                  ),
                ],
              ),
              const Text(
                'This map shows this phone\u2019s GPS because the phone is '
                'on the bus. There is no backend tracking other buses — '
                'that is on the roadmap.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                trail.isEmpty
                    ? 'Waiting for the first GPS fix…'
                    : '${trail.length} GPS fix${trail.length == 1 ? '' : 'es'} on this trip\u2019s trail.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).cardColor,
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        icon: Icon(icon),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }
}

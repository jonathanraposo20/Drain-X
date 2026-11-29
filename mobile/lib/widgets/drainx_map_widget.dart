import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/localization/locale_controller.dart';

class DrainXMapMarker {
  final String id;
  final LatLng point;
  final Color color;
  final IconData icon;
  final String? label;

  const DrainXMapMarker({
    required this.id,
    required this.point,
    this.color = const Color(0xFFDC2626),
    this.icon = Icons.location_on,
    this.label,
  });
}

/// Shared OpenStreetMap widget for DRAIN-X mobile screens.
///
/// Uses official OSM raster tiles with a package-specific User-Agent and
/// handles tile/network errors gracefully without blocking parent workflows.
class DrainXMapWidget extends StatefulWidget {
  static const LatLng defaultCenter = LatLng(15.4925, 73.8240);
  static const String osmTileUrlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String userAgentPackageName = 'com.example.drainx_mobile';

  final double height;
  final LatLng initialCenter;
  final double initialZoom;
  final MapController? mapController;
  final ValueChanged<LatLng>? onTap;
  final LatLng? currentLocation;
  final LatLng? selectedLocation;
  final List<DrainXMapMarker> markers;
  final List<CircleMarker> circles;
  final String? selectedMarkerId;
  final ValueChanged<DrainXMapMarker>? onMarkerTap;
  final ValueChanged<LatLngBounds>? onBoundsChanged;
  final bool interactive;

  const DrainXMapWidget({
    super.key,
    this.height = 220,
    this.initialCenter = defaultCenter,
    this.initialZoom = 14.0,
    this.mapController,
    this.onTap,
    this.currentLocation,
    this.selectedLocation,
    this.markers = const [],
    this.circles = const [],
    this.selectedMarkerId,
    this.onMarkerTap,
    this.onBoundsChanged,
    this.interactive = true,
  });

  @override
  State<DrainXMapWidget> createState() => _DrainXMapWidgetState();
}

class _DrainXMapWidgetState extends State<DrainXMapWidget> {
  late final MapController _internalController;
  late final TileLayer _tileLayer;
  int _tileErrorCount = 0;
  bool _isLoadingTiles = true;

  MapController get _controller => widget.mapController ?? _internalController;

  @override
  void initState() {
    super.initState();
    _internalController = MapController();
    _tileLayer = TileLayer(
      urlTemplate: DrainXMapWidget.osmTileUrlTemplate,
      userAgentPackageName: DrainXMapWidget.userAgentPackageName,
      maxZoom: 19,
      tileProvider: NetworkTileProvider(
        cachingProvider: const DisabledMapCachingProvider(),
      ),
      tileBuilder: (context, tileWidget, tile) {
        if (_isLoadingTiles) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _isLoadingTiles) {
              setState(() => _isLoadingTiles = false);
            }
          });
        }
        return tileWidget;
      },
      errorTileCallback: (tile, error, stackTrace) {
        if (!mounted) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() {
              _isLoadingTiles = false;
              _tileErrorCount += 1;
            });
          }
        });
      },
    );
  }

  @override
  void dispose() {
    if (widget.mapController == null) {
      _internalController.dispose();
    }
    super.dispose();
  }

  List<Marker> _buildMarkers() {
    final result = <Marker>[];

    if (widget.currentLocation != null) {
      result.add(
        Marker(
          point: widget.currentLocation!,
          width: 32,
          height: 32,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0284C7).withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF0284C7), width: 2),
            ),
            child: const Center(
              child: Icon(
                Icons.my_location,
                size: 16,
                color: Color(0xFF0284C7),
              ),
            ),
          ),
        ),
      );
    }

    for (final item in widget.markers) {
      final isSelected = widget.selectedMarkerId == item.id;
      result.add(
        Marker(
          point: item.point,
          width: isSelected ? 42 : 34,
          height: isSelected ? 42 : 34,
          child: GestureDetector(
            onTap: widget.onMarkerTap != null
                ? () => widget.onMarkerTap!(item)
                : null,
            child: Tooltip(
              message: item.label ?? item.id,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: item.color,
                    width: isSelected ? 3 : 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  item.icon,
                  size: isSelected ? 22 : 18,
                  color: item.color,
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (widget.selectedLocation != null) {
      result.add(
        Marker(
          point: widget.selectedLocation!,
          width: 40,
          height: 40,
          alignment: Alignment.topCenter,
          child: const Icon(
            Icons.location_pin,
            size: 38,
            color: Color(0xFFDC2626),
          ),
        ),
      );
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final interactionFlags =
        widget.interactive ? InteractiveFlag.all : InteractiveFlag.none;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0),
            border: Border.all(color: const Color(0xFFCBD5E1)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Stack(
            children: [
              FlutterMap(
                mapController: _controller,
                options: MapOptions(
                  initialCenter: widget.initialCenter,
                  initialZoom: widget.initialZoom,
                  interactionOptions: InteractionOptions(
                    flags: interactionFlags,
                  ),
                  onMapReady: widget.onBoundsChanged != null
                      ? () {
                          final bounds = _controller.camera.visibleBounds;
                          widget.onBoundsChanged!(bounds);
                        }
                      : null,
                  onPositionChanged: widget.onBoundsChanged != null
                      ? (camera, hasGesture) {
                          widget.onBoundsChanged!(camera.visibleBounds);
                        }
                      : null,
                  onTap: widget.onTap != null
                      ? (_, point) => widget.onTap!(point)
                      : null,
                ),
                children: [
                  _tileLayer,
                  if (widget.circles.isNotEmpty)
                    CircleLayer(circles: widget.circles),
                  MarkerLayer(markers: _buildMarkers()),
                ],
              ),
              if (_isLoadingTiles)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          context.l10n.mapLoading,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_tileErrorCount > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7).withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off,
                          size: 12,
                          color: Color(0xFFB45309),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          context.l10n.mapTilesUnavailable,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                bottom: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    context.l10n.mapAttribution,
                    style: const TextStyle(fontSize: 9, color: Color(0xFF475569)),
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

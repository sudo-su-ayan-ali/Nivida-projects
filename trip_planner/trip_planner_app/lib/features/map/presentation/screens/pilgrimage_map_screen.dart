import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/map_navigation_helper.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../data/repositories/map_routing_repository.dart';
import '../../domain/models/circuit_route.dart';

/// PilgrimageMapScreen provides interactive offline-ready vector & raster map rendering
/// with sacred circuits, temple markers, ghat pass polylines, and POI inspection.
class PilgrimageMapScreen extends ConsumerStatefulWidget {
  final String? initialCircuit;
  final String? selectedAttractionId;
  final double? targetLat;
  final double? targetLng;
  final String? targetTitle;
  final String? targetCategory;

  const PilgrimageMapScreen({
    super.key,
    this.initialCircuit,
    this.selectedAttractionId,
    this.targetLat,
    this.targetLng,
    this.targetTitle,
    this.targetCategory,
  });

  @override
  ConsumerState<PilgrimageMapScreen> createState() =>
      _PilgrimageMapScreenState();
}

class _PilgrimageMapScreenState extends ConsumerState<PilgrimageMapScreen> {
  late final MapController _mapController;
  late String _selectedCircuit;
  RouteWaypoint? _selectedWaypoint;
  bool _hasCenteredOnTarget = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selectedCircuit = widget.initialCircuit ?? 'all';
    
    if (widget.targetLat != null && widget.targetLng != null) {
      final title = widget.targetTitle ?? 'Destination Target';
      _selectedWaypoint = RouteWaypoint(
        id: 'target_${DateTime.now().millisecondsSinceEpoch}',
        nameEn: title,
        nameHi: title,
        nameGu: title,
        point: LatLng(widget.targetLat!, widget.targetLng!),
        category: widget.targetCategory ?? 'place',
        darshanSummary: 'Navigated via Yatra Mitra in-app map target.',
      );
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _moveToLocation(LatLng target, double zoom) {
    _mapController.move(target, zoom);
  }

  @override
  Widget build(BuildContext context) {
    final routingRepo = ref.watch(mapRoutingRepositoryProvider);
    final waypoints = routingRepo.getPilotWaypoints(circuitFilter: _selectedCircuit);
    final segments = routingRepo.getCircuitRouteSegments(circuitFilter: _selectedCircuit);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Yatra Route & Pilgrimage Map',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: 'Fit Full Corridor',
            icon: const Icon(Icons.crop_free_rounded),
            onPressed: () {
              // Center between Mount Abu and Ambaji
              _moveToLocation(const LatLng(24.4827, 72.7833), 10.2);
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // 1. Interactive Flutter Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.targetLat != null && widget.targetLng != null
                  ? LatLng(widget.targetLat!, widget.targetLng!)
                  : widget.initialCircuit == 'ambaji'
                      ? const LatLng(24.3330, 72.8525)
                      : const LatLng(24.5926, 72.7156),
              initialZoom: widget.targetLat != null ? 14.5 : 11.5,
              minZoom: 8.0,
              maxZoom: 18.0,
              onMapReady: () {
                if (!_hasCenteredOnTarget && widget.targetLat != null && widget.targetLng != null) {
                  _hasCenteredOnTarget = true;
                  _moveToLocation(LatLng(widget.targetLat!, widget.targetLng!), 14.5);
                }
              },
              onTap: (tapPosition, point) {
                if (_selectedWaypoint != null) {
                  setState(() => _selectedWaypoint = null);
                }
              },
            ),
            children: [
              // High-resolution ESRI Aerial Satellite tile layer
              TileLayer(
                urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                userAgentPackageName: 'io.supabase.bharatyatra',
              ),

              // Pilgrimage Route Polylines
              PolylineLayer(
                polylines: segments.map((seg) {
                  final isGhat = seg.roadType == 'ghat_mountain';
                  return Polyline(
                    points: seg.coordinates,
                    strokeWidth: isGhat ? 5.0 : 4.0,
                    color: isGhat
                        ? AppColors.saffronPrimary
                        : AppColors.peacockTeal,
                  );
                }).toList(),
              ),

              // Waypoint Markers
              MarkerLayer(
                markers: [
                  ...waypoints.map((w) {
                    final isSelected = _selectedWaypoint?.id == w.id;
                    return Marker(
                      point: w.point,
                      width: isSelected ? 48 : 40,
                      height: isSelected ? 48 : 40,
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _selectedWaypoint = w);
                        },
                        child: Semantics(
                          label: '${w.nameEn}, ${w.category}. Tap for pilgrimage details.',
                          button: true,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.saffronPrimary
                                  : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.saffronPrimary,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Icon(
                              _getIconForCategory(w.category),
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.saffronPrimary,
                              size: isSelected ? 24 : 20,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  if (widget.targetLat != null && widget.targetLng != null && _selectedWaypoint != null && _selectedWaypoint!.id.startsWith('target_'))
                    Marker(
                      point: LatLng(widget.targetLat!, widget.targetLng!),
                      width: 52,
                      height: 52,
                      child: GestureDetector(
                        onTap: () {
                          // Keep selected
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.saffronPrimary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.saffronPrimary.withValues(alpha: 0.5),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Icon(
                            _getIconForCategory(widget.targetCategory ?? 'place'),
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // 2. Offline Connectivity Banner
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: OfflineBanner(
              message: 'Offline Mode: Displaying cached pilgrimage routes & waypoints.',
            ),
          ),

          // 3. Top Circuit Filter Pills
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildCircuitChip('all', 'All Routes', Icons.alt_route),
                  const SizedBox(width: 8),
                  _buildCircuitChip('mount_abu', 'Mount Abu Circuit', Icons.terrain),
                  const SizedBox(width: 8),
                  _buildCircuitChip('ambaji', 'Ambaji Circuit', Icons.temple_hindu),
                ],
              ),
            ),
          ),

          // 4. Quick Location Quick Jump FABs
          Positioned(
            right: 16,
            bottom: _selectedWaypoint != null ? 220 : 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: 'fab_mount_abu',
                  tooltip: 'Jump to Mount Abu',
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.saffronPrimary,
                  child: const Icon(Icons.terrain),
                  onPressed: () {
                    setState(() => _selectedCircuit = 'mount_abu');
                    _moveToLocation(const LatLng(24.5926, 72.7156), 12.0);
                  },
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'fab_ambaji',
                  tooltip: 'Jump to Ambaji',
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.peacockTeal,
                  child: const Icon(Icons.temple_hindu),
                  onPressed: () {
                    setState(() => _selectedCircuit = 'ambaji');
                    _moveToLocation(const LatLng(24.3330, 72.8525), 13.0);
                  },
                ),
              ],
            ),
          ),

          // 5. Selected Waypoint Detail Card (Bottom Sheet)
          if (_selectedWaypoint != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 20,
              child: _buildWaypointDetailCard(_selectedWaypoint!),
            ),
        ],
      ),
    );
  }

  Widget _buildCircuitChip(String code, String label, IconData icon) {
    final isSelected = _selectedCircuit == code;
    return FilterChip(
      selected: isSelected,
      showCheckmark: false,
      avatar: Icon(
        icon,
        size: 16,
        color: isSelected ? Colors.white : AppColors.saffronPrimary,
      ),
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : AppColors.darkSlate,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          fontSize: 13,
        ),
      ),
      backgroundColor: Colors.white,
      selectedColor: AppColors.saffronPrimary,
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.saffronPrimary : AppColors.stoneBorder,
        ),
      ),
      onSelected: (_) {
        setState(() {
          _selectedCircuit = code;
          if (code == 'mount_abu') {
            _moveToLocation(const LatLng(24.5926, 72.7156), 11.8);
          } else if (code == 'ambaji') {
            _moveToLocation(const LatLng(24.3330, 72.8525), 12.5);
          } else {
            _moveToLocation(const LatLng(24.4827, 72.7833), 10.2);
          }
        });
      },
    );
  }

  Widget _buildWaypointDetailCard(RouteWaypoint waypoint) {
    final theme = Theme.of(context);

    return Semantics(
      label: 'Waypoint detail for ${waypoint.nameEn}',
      child: Card(
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.templeStoneSurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _getIconForCategory(waypoint.category),
                      color: AppColors.saffronPrimary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          waypoint.nameEn,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkSlate,
                          ),
                        ),
                        if (waypoint.nameHi.isNotEmpty)
                          Text(
                            waypoint.nameHi,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.subtleGrey,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => setState(() => _selectedWaypoint = null),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (waypoint.darshanSummary != null)
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded,
                        size: 15, color: AppColors.satvikGreen),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        waypoint.darshanSummary!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.darkSlate,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (waypoint.stepCount > 0)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(Icons.stairs_outlined, size: 14),
                      label: Text(
                        '${waypoint.stepCount} Steps',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  if (waypoint.ropewayAvailable)
                    const Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(Icons.cable_rounded,
                          size: 14, color: AppColors.peacockTeal),
                      label: Text(
                        'Ropeway Available',
                        style: TextStyle(
                            fontSize: 11,
                            color: AppColors.peacockTeal,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.peacockTeal,
                        side: const BorderSide(color: AppColors.peacockTeal),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        MapNavigationHelper.launchGoogleMaps(
                          context,
                          latitude: waypoint.latitude,
                          longitude: waypoint.longitude,
                          destinationLabel: waypoint.name,
                        );
                      },
                      icon: const Icon(Icons.directions_rounded, size: 18),
                      label: const Text('Google Maps'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.saffronPrimary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        // Try to navigate to attraction detail if present in discovery
                        context.push('/attraction/${waypoint.id}');
                      },
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Darshan Guide'),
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

  IconData _getIconForCategory(String category) {
    switch (category) {
      case 'temple':
        return Icons.temple_hindu;
      case 'nature':
        return Icons.water_drop_outlined;
      case 'viewpoint':
        return Icons.wb_twilight;
      case 'transit':
        return Icons.directions_bus;
      case 'hotel':
        return Icons.hotel_rounded;
      case 'dhaba':
      case 'restaurant':
        return Icons.restaurant_rounded;
      default:
        return Icons.place;
    }
  }
}

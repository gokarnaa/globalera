import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

enum MapLayerStyle {
  standard(
    'Map',
    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  ),
  satellite(
    'Satellite',
    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
  ),
  hybrid(
    'Hybrid',
    'https://mt1.google.com/vt/lyrs=y&x={x}&y={y}&z={z}',
  ),
  terrain(
    'Terrain',
    'https://tile.opentopomap.org/{z}/{x}/{y}.png',
  );

  final String label;
  final String urlTemplate;
  const MapLayerStyle(this.label, this.urlTemplate);
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  MapLayerStyle _layer = MapLayerStyle.standard;
  LatLng _pinned = const LatLng(27.7215, 85.3765); // Jorpati, Kathmandu
  String _pinLabel = 'Global Era Technical School (Jorpati)';
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchPlace() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() => _searching = true);
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(q)}&format=json&limit=1',
      );
      final res = await http.get(
        uri,
        headers: {'User-Agent': 'GlobalEraERP-Flutter/1.0'},
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List;
        if (list.isNotEmpty) {
          final first = list.first as Map<String, dynamic>;
          final lat = double.tryParse(first['lat'].toString());
          final lon = double.tryParse(first['lon'].toString());
          if (lat != null && lon != null) {
            final target = LatLng(lat, lon);
            setState(() {
              _pinned = target;
              _pinLabel = (first['display_name'] ?? q).toString();
            });
            _mapController.move(target, 15.5);
          }
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No matching place found.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Search error: $e')));
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus & OJT Map'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _pinned,
              initialZoom: 15,
              onTap: (_, point) {
                setState(() {
                  _pinned = point;
                  _pinLabel =
                      'Pinned: ${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate: _layer.urlTemplate,
                userAgentPackageName: 'com.globalera.tvet_erp',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _pinned,
                    width: 44,
                    height: 44,
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: Colors.red,
                      size: 40,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Column(
              children: [
                Material(
                  elevation: 3,
                  borderRadius: BorderRadius.circular(14),
                  child: TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _searchPlace(),
                    decoration: InputDecoration(
                      hintText: 'Search place (e.g. Jorpati, Kathmandu)...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : IconButton(
                              icon: const Icon(Icons.arrow_forward_rounded),
                              onPressed: _searchPlace,
                            ),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<MapLayerStyle>(
                    segments: MapLayerStyle.values
                        .map((s) => ButtonSegment(
                              value: s,
                              label: Text(s.label),
                            ))
                        .toList(),
                    selected: {_layer},
                    showSelectedIcon: false,
                    onSelectionChanged: (sel) =>
                        setState(() => _layer = sel.first),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.pin_drop_rounded, color: Colors.red),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _pinLabel,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

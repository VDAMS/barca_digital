import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RouteService {
  // Using OSRM public demo server
  static const String _baseUrl =
      'https://router.project-osrm.org/route/v1/driving';

  Future<Map<String, dynamic>> getRoute(List<LatLng> points) async {
    if (points.length < 2) {
      return {
        'geometry': <LatLng>[],
        'distance': 0.0,
        'duration': 0.0,
      };
    }

    // Format coordinates: lon,lat;lon,lat
    final coordinates =
        points.map((p) => '${p.longitude},${p.latitude}').join(';');

    final url =
        Uri.parse('$_baseUrl/$coordinates?overview=full&geometries=geojson');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['code'] == 'Ok' && (data['routes'] as List).isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry']['coordinates'] as List;

          // Convert GeoJSON [lon, lat] to LatLng(lat, lon)
          final routePoints = geometry.map((coord) {
            return LatLng(
              (coord[1] as num).toDouble(),
              (coord[0] as num).toDouble(),
            );
          }).toList();

          return {
            'geometry': routePoints,
            'distance': (route['distance'] as num).toDouble(), // in meters
            'duration': (route['duration'] as num).toDouble(), // in seconds
          };
        }
      }
      throw Exception('Failed to load route: ${response.statusCode}');
    } catch (e) {
      debugPrint('Error fetching route: $e');
      // Fallback to straight lines if API fails
      return {
        'geometry': points,
        'distance': 0.0, // Should calculate linear distance here if needed
        'duration': 0.0,
      };
    }
  }
}

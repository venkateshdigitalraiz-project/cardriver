import 'package:equatable/equatable.dart';

/// Represents a stopover point in a trip booking.
class TripStopoverEntity extends Equatable {
  final String id;
  final String address;
  final double lat;
  final double lng;

  const TripStopoverEntity({
    this.id = '',
    required this.address,
    this.lat = 0.0,
    this.lng = 0.0,
  });

  factory TripStopoverEntity.fromJson(Map<String, dynamic> json) {
    double toD(dynamic v) =>
        v == null ? 0.0 : (double.tryParse(v.toString()) ?? 0.0);

    double lat = 0.0;
    double lng = 0.0;
    final loc = json['location'];
    if (loc is Map && loc['coordinates'] is List) {
      final coords = loc['coordinates'] as List;
      if (coords.length >= 2) {
        lng = toD(coords[0]);
        lat = toD(coords[1]);
      }
    } else {
      lat = toD(json['lat'] ?? json['latitude']);
      lng = toD(json['lng'] ?? json['longitude']);
    }

    return TripStopoverEntity(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      address: (json['address'] ?? '').toString().trim(),
      lat: lat,
      lng: lng,
    );
  }

  @override
  List<Object?> get props => [id, address, lat, lng];
}

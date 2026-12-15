import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../style/app_colors.dart';
import '../utils/place_address_utils.dart';

class LocationPickerMapScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  final String? title;
  final bool? isPickup;

  const LocationPickerMapScreen({
    super.key,
    this.initialLat,
    this.initialLng,
    this.title,
    this.isPickup,
  });

  @override
  State<LocationPickerMapScreen> createState() =>
      _LocationPickerMapScreenState();
}

class _PlaceSuggestion {
  final String placeId;
  final String mainText;
  final String secondaryText;
  final String description;
  final double? lat;
  final double? lng;
  final String city;
  final String state;
  final String pincode;

  const _PlaceSuggestion({
    required this.placeId,
    required this.mainText,
    required this.secondaryText,
    required this.description,
    this.lat,
    this.lng,
    this.city = '',
    this.state = '',
    this.pincode = '',
  });
}

class _LocationPickerMapScreenState extends State<LocationPickerMapScreen> {
  final MapController _mapController = MapController();
  LatLng _pickedLocation = const LatLng(17.3850, 78.4867);
  bool _loading = true;
  bool _resolving = false;
  bool _isProgrammaticMove = false;
  bool _suppressSearchListener = false;
  bool _hasLocationPermission = false;
  PlaceAddressDetails? _resolvedDetails;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  List<_PlaceSuggestion> _suggestions = [];
  bool _isSearching = false;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchQueryChanged);
    _initLocation();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.removeListener(_onSearchQueryChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchQueryChanged() {
    if (_suppressSearchListener) return;
    final query = _searchController.text.trim();
    if (query.length < 2) {
      if (_suggestions.isNotEmpty || _isSearching) {
        setState(() {
          _suggestions = [];
          _isSearching = false;
        });
      }
      return;
    }

    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _fetchPlaceSuggestions(query);
    });
  }

  Future<void> _initLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      _hasLocationPermission =
          (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse);

      if (widget.initialLat != null && widget.initialLng != null) {
        _pickedLocation = LatLng(widget.initialLat!, widget.initialLng!);
        await _reverseGeocode(_pickedLocation);
        if (mounted) setState(() => _loading = false);
        return;
      }

      if (!_hasLocationPermission) {
        if (mounted) setState(() => _loading = false);
        await _reverseGeocode(_pickedLocation);
        return;
      }
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) setState(() => _loading = false);
        await _reverseGeocode(_pickedLocation);
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _pickedLocation = LatLng(position.latitude, position.longitude);
      await _reverseGeocode(_pickedLocation);
    } catch (e) {
      debugPrint('Error getting current location: $e');
      await _reverseGeocode(_pickedLocation);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _extractComponent(List<dynamic> components, List<String> types) {
    for (final type in types) {
      for (final comp in components) {
        if (comp is Map) {
          final List<dynamic> compTypes = comp['types'] ?? [];
          if (compTypes.contains(type)) {
            final val = comp['longText'] ?? comp['long_name'];
            if (val != null && val.toString().trim().isNotEmpty) {
              return val.toString().trim();
            }
          }
        }
      }
    }
    return '';
  }

  Future<void> _fetchPlaceSuggestions(String query) async {
    if (!mounted) return;
    setState(() => _isSearching = true);
    final List<_PlaceSuggestion> results = [];

    // 1. OpenStreetMap Nominatim Search (works without any Google API key)
    try {
      final osmUrl = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?q=${Uri.encodeComponent(query)}'
        '&format=json'
        '&countrycodes=in'
        '&limit=8'
        '&addressdetails=1',
      );
      final osmResp = await http
          .get(osmUrl, headers: {'User-Agent': 'CarDriverApp/1.0'})
          .timeout(const Duration(seconds: 6));

      if (osmResp.statusCode == 200) {
        final List<dynamic> data = json.decode(osmResp.body);
        for (final item in data) {
          if (item is! Map) continue;
          final lat = double.tryParse(item['lat']?.toString() ?? '');
          final lng = double.tryParse(item['lon']?.toString() ?? '');
          if (lat == null || lng == null) continue;

          final rawName = item['name']?.toString().trim() ?? '';
          final displayName = item['display_name']?.toString().trim() ?? '';
          final cleanedDesc = cleanAddressString(displayName);
          final addr = item['address'] is Map
              ? Map<String, dynamic>.from(item['address'] as Map)
              : <String, dynamic>{};

          final city = (addr['city'] ??
                  addr['town'] ??
                  addr['village'] ??
                  addr['suburb'] ??
                  addr['county'] ??
                  '')
              .toString()
              .trim();
          final state = (addr['state'] ?? '').toString().trim();
          final pincode = (addr['postcode'] ?? '').toString().trim();

          final mainText = rawName.isNotEmpty
              ? rawName
              : (cleanedDesc.split(',').first.trim());

          String secText = '';
          if (cleanedDesc.contains(',')) {
            final parts = cleanedDesc
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty && e.toLowerCase() != mainText.toLowerCase())
                .toList();
            secText = parts.take(3).join(', ');
          }

          results.add(
            _PlaceSuggestion(
              placeId: 'osm:${lat}_$lng',
              mainText: mainText.isNotEmpty ? mainText : query,
              secondaryText: secText,
              description: cleanedDesc.isNotEmpty ? cleanedDesc : mainText,
              lat: lat,
              lng: lng,
              city: city,
              state: state,
              pincode: pincode,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Nominatim search error: $e');
    }

    if (mounted) {
      setState(() {
        _suggestions = results;
        _isSearching = false;
      });
    }
  }

  Future<void> _reverseGeocode(LatLng position) async {
    if (mounted) setState(() => _resolving = true);
    try {
      // 1. OpenStreetMap Nominatim Reverse Geocode (no API key required)
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?lat=${position.latitude}'
        '&lon=${position.longitude}'
        '&format=json'
        '&addressdetails=1',
      );
      final response = await http
          .get(url, headers: {'User-Agent': 'CarDriverApp/1.0'})
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is Map && data['error'] == null) {
          final rawFormatted = data['display_name']?.toString() ?? '';
          final formattedAddress = cleanAddressString(rawFormatted);
          final addr = data['address'] is Map
              ? Map<String, dynamic>.from(data['address'] as Map)
              : <String, dynamic>{};

          final city = (addr['city'] ??
                  addr['town'] ??
                  addr['village'] ??
                  addr['county'] ??
                  '')
              .toString()
              .trim();
          final subLocality = (addr['suburb'] ??
                  addr['neighbourhood'] ??
                  addr['road'] ??
                  addr['quarter'] ??
                  '')
              .toString()
              .trim();
          final state = (addr['state'] ?? '').toString().trim();
          final pincode = (addr['postcode'] ?? '').toString().trim();

          final shortParts = <String>[
            if (subLocality.isNotEmpty) subLocality,
            if (city.isNotEmpty && city.toLowerCase() != subLocality.toLowerCase())
              city,
          ];
          var shortAddress = shortParts.join(', ');
          if (shortAddress.isEmpty) {
            shortAddress = formattedAddress.isNotEmpty
                ? formattedAddress.split(',').take(2).join(', ').trim()
                : 'Selected Pin (${position.latitude.toStringAsFixed(3)}, ${position.longitude.toStringAsFixed(3)})';
          }

          if (mounted) {
            setState(() {
              _resolving = false;
              _resolvedDetails = PlaceAddressDetails(
                formattedAddress: formattedAddress.isNotEmpty
                    ? formattedAddress
                    : shortAddress,
                shortAddress: shortAddress,
                city: city,
                state: state,
                pincode: pincode,
                lat: position.latitude,
                lng: position.longitude,
                googleMapsUrl: PlaceAddressDetails.buildMapsUrl(
                  position.latitude,
                  position.longitude,
                ),
                cityCandidates: [
                  if (subLocality.isNotEmpty) subLocality,
                  if (city.isNotEmpty) city,
                  if (state.isNotEmpty) state,
                ],
              );
            });
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('Nominatim reverse geocode error: $e');
    } finally {
      if (mounted) setState(() => _resolving = false);
    }

    if (_resolvedDetails == null && mounted) {
      setState(() {
        _resolvedDetails = PlaceAddressDetails(
          formattedAddress:
              'Location (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})',
          shortAddress:
              'Selected Pin (${position.latitude.toStringAsFixed(3)}, ${position.longitude.toStringAsFixed(3)})',
          city: '',
          state: '',
          pincode: '',
          lat: position.latitude,
          lng: position.longitude,
          googleMapsUrl: PlaceAddressDetails.buildMapsUrl(
            position.latitude,
            position.longitude,
          ),
        );
      });
    }
  }

  Future<void> _onSearchResultSelected(_PlaceSuggestion suggestion) async {
    _searchFocusNode.unfocus();
    _suppressSearchListener = true;
    _searchController.text = suggestion.description;
    _suppressSearchListener = false;

    setState(() {
      _suggestions = [];
      _resolving = true;
    });

    final effectiveLat = suggestion.lat ?? _pickedLocation.latitude;
    final effectiveLng = suggestion.lng ?? _pickedLocation.longitude;
    final target = LatLng(effectiveLat, effectiveLng);
    _pickedLocation = target;
    _isProgrammaticMove = true;

    final detailsObj = PlaceAddressDetails(
      formattedAddress: suggestion.description.isNotEmpty
          ? suggestion.description
          : suggestion.mainText,
      shortAddress: suggestion.mainText.isNotEmpty
          ? suggestion.mainText
          : suggestion.description,
      city: suggestion.city,
      state: suggestion.state,
      pincode: suggestion.pincode,
      lat: effectiveLat,
      lng: effectiveLng,
      googleMapsUrl: PlaceAddressDetails.buildMapsUrl(
        effectiveLat,
        effectiveLng,
      ),
      cityCandidates: [
        if (suggestion.mainText.isNotEmpty) suggestion.mainText,
        if (suggestion.city.isNotEmpty) suggestion.city,
        if (suggestion.state.isNotEmpty) suggestion.state,
      ],
    );

    if (mounted) {
      setState(() {
        _resolvedDetails = detailsObj;
        _resolving = false;
      });

      if (suggestion.lat != null && suggestion.lng != null) {
        _mapController.move(target, 16.5);
      }
    }
  }

  Future<void> _goToCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final target = LatLng(position.latitude, position.longitude);
      _pickedLocation = target;
      _isProgrammaticMove = true;
      _mapController.move(target, 16.5);
      await _reverseGeocode(target);
    } catch (e) {
      debugPrint('Error moving to current location: $e');
    }
  }

  void _onMapEvent(MapEvent event) {
    if (event is MapEventMoveEnd) {
      if (_isProgrammaticMove) {
        _isProgrammaticMove = false;
        return;
      }
      _reverseGeocode(_pickedLocation);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final String screenTitle =
        widget.title ??
        (widget.isPickup == true ? 'Pickup Location' : 'Drop Location');

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          screenTitle,
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _pickedLocation,
                    initialZoom: 16,
                    onPositionChanged: (position, hasGesture) {
                      if (position.center != null) {
                        _pickedLocation = position.center!;
                      }
                      if (hasGesture) {
                        _isProgrammaticMove = false;
                      }
                    },
                    onMapEvent: _onMapEvent,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.cardriver',
                    ),
                  ],
                ),
                const IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 40),
                      child: Icon(
                        Icons.location_on,
                        size: 44,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.white,
                            hintText: widget.isPickup == true
                                ? 'Search for pickup location (e.g. Ameerpet)'
                                : widget.isPickup == false
                                ? 'Search for drop location (e.g. Hitec City)'
                                : 'Search for a location (e.g. Ameerpet)',
                            hintStyle: GoogleFonts.inter(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: AppColors.textSecondary,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.clear,
                                      color: AppColors.textSecondary,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _suggestions = []);
                                    },
                                  )
                                : (_isSearching
                                      ? const Padding(
                                          padding: EdgeInsets.all(12),
                                          child: SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        )
                                      : null),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (_suggestions.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Container(
                          constraints: const BoxConstraints(maxHeight: 240),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            itemCount: _suggestions.length,
                            separatorBuilder: (_, __) => const Divider(
                              color: AppColors.borderLight,
                              height: 1,
                              thickness: 1,
                            ),
                            itemBuilder: (context, index) {
                              final suggestion = _suggestions[index];
                              return InkWell(
                                onTap: () =>
                                    _onSearchResultSelected(suggestion),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on_outlined,
                                        color: AppColors.primary,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              suggestion.mainText,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.inter(
                                                color: AppColors.textPrimary,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            if (suggestion
                                                .secondaryText
                                                .isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                suggestion.secondaryText,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.inter(
                                                  color:
                                                      AppColors.textSecondary,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_hasLocationPermission)
                  Positioned(
                    right: 16,
                    bottom: 165 + bottomPadding,
                    child: FloatingActionButton.small(
                      heroTag: 'location_picker_my_location',
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.primary,
                      elevation: 4,
                      onPressed: _goToCurrentLocation,
                      child: const Icon(Icons.my_location_rounded, size: 20),
                    ),
                  ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24 + bottomPadding,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, blurRadius: 8),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _resolving
                              ? 'Locating...'
                              : (_resolvedDetails?.shortAddress.isNotEmpty ==
                                        true
                                    ? _resolvedDetails!.shortAddress
                                    : (_resolvedDetails?.formattedAddress ??
                                          'Move the map to select a location')),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (!_resolving &&
                            _resolvedDetails != null &&
                            _resolvedDetails!.formattedAddress.isNotEmpty &&
                            _resolvedDetails!.formattedAddress !=
                                _resolvedDetails!.shortAddress) ...[
                          const SizedBox(height: 4),
                          Text(
                            _resolvedDetails!.formattedAddress,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _resolvedDetails == null
                                ? null
                                : () => context.pop(_resolvedDetails),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              'Confirm $screenTitle',
                              style: GoogleFonts.inter(
                                color: Colors.black87,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

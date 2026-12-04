// ignore_for_file: deprecated_member_use, use_build_context_synchronously

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:senmi/main.dart';
import 'package:senmi/senmi_ride_screen/ride_features/customers/customer_history/ride_history_screen.dart';
import 'package:senmi/senmi_ride_screen/ride_features/customers/customer_map_tracking/customer_ride_tracking_screen.dart';
import 'package:senmi/services/package_api_service.dart';
import 'package:senmi/senmi_shared_account/customer_profiles/account_profile_screen.dart';
import 'package:senmi/senmi_shared_account/map/map_picker_screen.dart';
import 'package:senmi/services/driver_api_service.dart';

const Color senmiRidePurple = Color(0xFF581C87);
const Color senmiRideLightPurple = Color(0xFF7C3AED);

class RideHome extends StatefulWidget {
  final LatLng? initialPickupLocation;
  final LatLng? initialDestinationLocation;

  final String initialPickupAddress;
  final String initialDestinationAddress;

  final String initialRideType;

  const RideHome({
    super.key,
    this.initialPickupLocation,
    this.initialDestinationLocation,
    this.initialPickupAddress = "",
    this.initialDestinationAddress = "",
    this.initialRideType = "basic",
  });

  @override
  State<RideHome> createState() => _RideHomeState();
}

class _RideHomeState extends State<RideHome> {
  // ============================================================
  // RIDE STATE
  // ============================================================

  late String selectedRideType;

  LatLng? pickupLocation;
  LatLng? destinationLocation;

  late String pickupAddress;
  late String destinationAddress;

  bool selectingPickup = false;
  bool selectingDestination = false;
  List<dynamic> recentRides = [];
  bool loadingRecentRides = true;

  // ============================================================
  // FARE STATE
  // ============================================================

  @override
  void initState() {
    super.initState();

    selectedRideType = widget.initialRideType == "premium"
        ? "premium"
        : "basic";

    pickupLocation = widget.initialPickupLocation;

    destinationLocation = widget.initialDestinationLocation;

    pickupAddress = widget.initialPickupAddress;

    destinationAddress = widget.initialDestinationAddress;

    _loadRecentRides();
    // ----------------------------------------------------------
    // REBOOK
    // If a previous ride was supplied, calculate the new fare
    // automatically.
    // ----------------------------------------------------------

    if (pickupLocation != null && destinationLocation != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _calculateFare();
        }
      });
    }
  }

  double? estimatedFare;
  double? estimatedDistanceKm;
  int? estimatedDurationMinutes;

  bool calculatingFare = false;
  String fareError = "";

  static const LatLng defaultLagosLocation = LatLng(6.5244, 3.3792);

  // ============================================================
  // GET RIDE FARE QUOTE
  // ============================================================

  Future<Map<String, dynamic>> _getRideFareQuote() async {
    if (pickupLocation == null || destinationLocation == null) {
      throw Exception("Select pickup and destination first.");
    }

    final token = ApiService.token;

    if (token == null || token.isEmpty) {
      throw Exception("Your session has expired. Please log in again.");
    }

    return RideService.getFareQuote(
      pickupLat: pickupLocation!.latitude,
      pickupLng: pickupLocation!.longitude,
      destinationLat: destinationLocation!.latitude,
      destinationLng: destinationLocation!.longitude,
      serviceType: selectedRideType,
    );
  }

  Widget _recentRideCard(Map<String, dynamic> ride, bool isDark) {
    final pickup = ride['pickup_address']?.toString() ?? 'Pickup';
    final destination =
        ride['destination_address']?.toString() ?? 'Destination';
    final status = ride['status']?.toString() ?? 'Unknown';
    final fare = ride['fare']?.toString() ?? '0';

    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF252525) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
      ),
      child: Row(
        children: [
          const Icon(Icons.route, color: senmiRidePurple, size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pickup,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  destination,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₦$fare',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              Text(
                status,
                style: const TextStyle(
                  fontSize: 9,
                  color: senmiRidePurple,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _loadRecentRides() async {
    try {
      final result = await RideService.getRideHistory();

      if (!mounted) return;

      setState(() {
        recentRides = result.take(3).toList();
        loadingRecentRides = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loadingRecentRides = false;
      });

      debugPrint("Recent rides error: $e");
    }
  }
  // ============================================================
  // CALCULATE FARE
  // ============================================================

  Future<void> _calculateFare() async {
    if (!locationsSelected) {
      return;
    }

    if (mounted) {
      setState(() {
        calculatingFare = true;
        fareError = "";
      });
    }

    try {
      final data = await _getRideFareQuote();

      final fareValue = double.tryParse(data["fare"]?.toString() ?? "");

      final distanceValue = double.tryParse(
        data["estimated_distance_km"]?.toString() ?? "",
      );

      final durationValue = int.tryParse(
        data["estimated_duration_minutes"]?.toString() ?? "",
      );

      if (!mounted) return;

      if (fareValue == null) {
        throw Exception("Invalid fare returned by the server.");
      }

      setState(() {
        estimatedFare = fareValue;
        estimatedDistanceKm = distanceValue;
        estimatedDurationMinutes = durationValue;
        fareError = "";
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        estimatedFare = null;
        estimatedDistanceKm = null;
        estimatedDurationMinutes = null;
        fareError = e.toString().replaceFirst("Exception: ", "");
      });
    } finally {
      if (mounted) {
        setState(() {
          calculatingFare = false;
        });
      }
    }
  }

  // ============================================================
  // REQUEST RIDE
  // ============================================================

  Future<void> _requestRide() async {
    if (!locationsSelected ||
        estimatedFare == null ||
        estimatedDistanceKm == null ||
        estimatedDurationMinutes == null) {
      return;
    }

    final token = ApiService.token;

    if (token == null || token.isEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Your session has expired. Please log in again."),
          backgroundColor: Colors.redAccent,
        ),
      );

      return;
    }

    setState(() {
      calculatingFare = true;
    });

    try {
      // ==========================================================
      // CHECK FOR EXISTING ACTIVE RIDE
      // ==========================================================

      final activeRides = await RideService.getActiveRides();

      if (activeRides.isNotEmpty) {
        final activeRide = activeRides.first;

        final activeRideId =
            activeRide["ride_id"]?.toString() ??
            activeRide["id"]?.toString() ??
            "";

        if (activeRideId.isNotEmpty) {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("You already have an active ride. Opening it now."),
              backgroundColor: Colors.deepPurple,
              behavior: SnackBarBehavior.floating,
            ),
          );

          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  RideTrackingScreen(rideId: activeRideId, onRideEnded: () {}),
            ),
          );

          return;
        }

        throw Exception("You already have an active ride.");
      }

      // ==========================================================
      // NO ACTIVE RIDE → CREATE NEW RIDE
      // ==========================================================

      final data = await RideService.createRideRequest(
        pickupAddress: pickupAddress,
        destinationAddress: destinationAddress,
        pickupLat: pickupLocation!.latitude,
        pickupLng: pickupLocation!.longitude,
        destinationLat: destinationLocation!.latitude,
        destinationLng: destinationLocation!.longitude,
        estimatedDistanceKm: estimatedDistanceKm!,
        estimatedDurationMinutes: estimatedDurationMinutes!,
        serviceType: selectedRideType,
        paymentMethod: "cash",
      );

      if (!mounted) return;

      final rideId = data["ride_id"]?.toString() ?? "";

      if (rideId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Ride was created, but no ride ID was returned."),
            backgroundColor: Colors.redAccent,
          ),
        );

        return;
      }

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              RideTrackingScreen(rideId: rideId, onRideEnded: () {}),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      final message = e.toString().replaceFirst("Exception: ", "");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message.isEmpty ? "Unable to request ride." : message),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          calculatingFare = false;
        });
      }
    }
  }
  // ============================================================
  // GET ADDRESS
  // ============================================================

  Future<String> _getAddressFromLatLng(LatLng position) async {
    const googleMapsApiKey = "AIzaSyANfJatY_6y8gzmUrvV2_n2aR9ms7Xe_ZY";

    try {
      final url = Uri.parse(
        "https://maps.googleapis.com/maps/api/geocode/json"
        "?latlng=${position.latitude},${position.longitude}"
        "&key=$googleMapsApiKey"
        "&language=en",
      );

      final response = await http.get(url);

      if (response.statusCode != 200) {
        debugPrint("Google Geocoding HTTP error: ${response.statusCode}");
        return "Unknown location";
      }

      final data = jsonDecode(response.body);

      if (data["status"] != "OK") {
        debugPrint("Google Geocoding status: ${data["status"]}");
        return "Unknown location";
      }

      final results = data["results"] as List;

      if (results.isEmpty) {
        return "Unknown location";
      }

      // ----------------------------------------------------------
      // GET ADDRESS COMPONENTS
      // ----------------------------------------------------------

      String? streetNumber;
      String? street;
      String? neighborhood;
      String? subLocality;
      String? locality;
      String? state;
      String? country;

      final components = results.first["address_components"] as List? ?? [];

      for (final component in components) {
        final types = List<String>.from(component["types"] ?? []);

        final name = component["long_name"]?.toString();

        if (name == null || name.isEmpty) {
          continue;
        }

        // House/building number
        if (types.contains("street_number")) {
          streetNumber = name;
        }
        // Street name
        else if (types.contains("route")) {
          street = name;
        }
        // Neighborhood
        else if (types.contains("neighborhood")) {
          neighborhood = name;
        }
        // Area / district
        else if (types.contains("sublocality") ||
            types.contains("sublocality_level_1")) {
          subLocality = name;
        }
        // City
        else if (types.contains("locality")) {
          locality = name;
        }
        // State
        else if (types.contains("administrative_area_level_1")) {
          state = name;
        }
        // Country
        else if (types.contains("country")) {
          country = name;
        }
      }

      // ----------------------------------------------------------
      // BUILD A CLEAN ADDRESS
      //
      // IMPORTANT:
      // We intentionally DO NOT use:
      //
      // results.first["formatted_address"]
      //
      // because Google may put the Plus Code there.
      // ----------------------------------------------------------

      final parts = <String>[];

      // Example:
      // 15 Admiralty Way
      if (streetNumber != null && street != null) {
        parts.add("$streetNumber $street");
      } else if (street != null) {
        parts.add(street);
      }

      // Example:
      // Lekki Phase 1
      if (subLocality != null && !parts.contains(subLocality)) {
        parts.add(subLocality);
      } else if (neighborhood != null && !parts.contains(neighborhood)) {
        parts.add(neighborhood);
      }

      // Example:
      // Lagos
      if (locality != null && !parts.contains(locality)) {
        parts.add(locality);
      }

      // Example:
      // Lagos State
      if (state != null && !parts.contains(state) && state != locality) {
        parts.add(state);
      }

      // ----------------------------------------------------------
      // COUNTRY
      // ----------------------------------------------------------

      if (country != null && country != "Nigeria" && !parts.contains(country)) {
        parts.add(country);
      }

      // ----------------------------------------------------------
      // RETURN CLEAN ADDRESS
      // ----------------------------------------------------------

      if (parts.isNotEmpty) {
        return parts.join(", ");
      }

      // ----------------------------------------------------------
      // LAST RESORT
      //
      // If Google cannot give us individual components,
      // try another result that has a street address.
      // ----------------------------------------------------------

      for (final result in results) {
        final types = List<String>.from(result["types"] ?? []);

        if (types.contains("street_address") ||
            types.contains("premise") ||
            types.contains("route")) {
          final address = result["formatted_address"]?.toString();

          if (address != null && address.isNotEmpty && !address.contains("+")) {
            return address;
          }
        }
      }

      return "Unknown location";
    } catch (e) {
      debugPrint("Reverse geocoding error: $e");

      return "Unknown location";
    }
  }

  // ============================================================
  // PICK LOCATION
  // ============================================================

  Future<void> _pickLocation({required bool isPickup}) async {
    // Remember whether a destination already existed before editing.
    final hadDestination = destinationLocation != null;

    if (isPickup) {
      setState(() {
        selectingPickup = true;
      });
    } else {
      setState(() {
        selectingDestination = true;
      });
    }

    try {
      final LatLng startingLocation = isPickup
          ? (pickupLocation ?? defaultLagosLocation)
          : (destinationLocation ?? pickupLocation ?? defaultLagosLocation);

      final selected = await Navigator.of(context).push<LatLng>(
        MaterialPageRoute(
          builder: (_) => RideMapPicker(
            initialLocation: startingLocation,
            useCurrentLocation: isPickup,
            selectionType: isPickup ? "Pickup" : "Destination",
          ),
        ),
      );

      // User cancelled map selection.
      if (selected == null) {
        return;
      }

      // Convert selected coordinates into a readable address.
      final address = await _getAddressFromLatLng(selected);

      if (!mounted) return;

      setState(() {
        if (isPickup) {
          pickupLocation = selected;
          pickupAddress = address;
        } else {
          destinationLocation = selected;
          destinationAddress = address;
        }

        // Clear old fare immediately.
        // This prevents showing the old price while the new
        // pickup/destination is being calculated.
        estimatedFare = null;
        estimatedDistanceKm = null;
        estimatedDurationMinutes = null;
        fareError = "";
      });

      // ----------------------------------------------------------
      // FIRST-TIME BOOKING
      //
      // If pickup was just selected and there was no destination
      // before, automatically open destination selection.
      // ----------------------------------------------------------

      if (isPickup && !hadDestination && mounted) {
        await _pickLocation(isPickup: false);
        return;
      }

      // ----------------------------------------------------------
      // EDITING EXISTING PICKUP OR DESTINATION
      //
      // Both locations now exist, so calculate the NEW fare.
      // ----------------------------------------------------------

      if (pickupLocation != null && destinationLocation != null && mounted) {
        await _calculateFare();
      }
    } finally {
      if (mounted) {
        setState(() {
          selectingPickup = false;
          selectingDestination = false;
        });
      }
    }
  }

  // ============================================================
  // CLEAR LOCATION
  // ============================================================

  void _clearPickup() {
    setState(() {
      pickupLocation = null;
      pickupAddress = "";

      destinationLocation = null;
      destinationAddress = "";

      estimatedFare = null;
      estimatedDistanceKm = null;
      estimatedDurationMinutes = null;

      fareError = "";
    });
  }

  void _clearDestination() {
    setState(() {
      destinationLocation = null;
      destinationAddress = "";

      estimatedFare = null;
      estimatedDistanceKm = null;
      estimatedDurationMinutes = null;

      fareError = "";
    });
  }

  // ============================================================
  // RIDE READY
  // ============================================================

  bool get locationsSelected {
    return pickupLocation != null && destinationLocation != null;
  }

  // ============================================================
  // FARE FORMAT
  // ============================================================

  String _formatFare(double? value) {
    if (value == null) {
      return "—";
    }

    return "₦${value.toStringAsFixed(0)}";
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      body: SafeArea(
        child: Column(
          children: [
            // ==================================================
            // TOP BAR
            // ==================================================
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  _TopIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () {
                      Navigator.of(context).pop();
                    },
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Book a Ride",
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Where are you going?",
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark ? Colors.white54 : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),

                  _TopIconButton(
                    icon: Icons.person_outline_rounded,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CustomerProfileScreen(
                            darkModeNotifier: isDarkMode,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // ==================================================
            // CONTENT
            // ==================================================
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ==================================================
                    // LOCATION CARD
                    // ==================================================
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E22) : Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withOpacity(0.07)
                              : Colors.black.withOpacity(0.06),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(
                              isDark ? 0.12 : 0.04,
                            ),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _LocationField(
                            icon: Icons.my_location_rounded,
                            iconColor: Colors.green,
                            title: "Pickup",
                            value: pickupAddress.isEmpty
                                ? "Choose pickup location"
                                : pickupAddress,
                            isDark: isDark,
                            loading: selectingPickup,
                            hasLocation: pickupLocation != null,
                            onTap: () {
                              _pickLocation(isPickup: true);
                            },
                            onClear: pickupLocation != null
                                ? _clearPickup
                                : null,
                          ),

                          Padding(
                            padding: const EdgeInsets.only(left: 24),
                            child: Row(
                              children: [
                                Container(
                                  width: 2,
                                  height: 20,
                                  color: isDark
                                      ? Colors.white12
                                      : Colors.black12,
                                ),
                              ],
                            ),
                          ),

                          _LocationField(
                            icon: Icons.location_on_rounded,
                            iconColor: Colors.redAccent,
                            title: "Destination",
                            value: destinationAddress.isEmpty
                                ? "Where do you want to go?"
                                : destinationAddress,
                            isDark: isDark,
                            loading: selectingDestination,
                            hasLocation: destinationLocation != null,
                            onTap: () {
                              _pickLocation(isPickup: false);
                            },
                            onClear: destinationLocation != null
                                ? _clearDestination
                                : null,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ==================================================
                    // RIDE TYPE
                    // ==================================================
                    Text(
                      "Choose your ride",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      "Pick the option that works for you.",
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: _RideTypeCard(
                            title: "Basic",
                            subtitle: "Everyday ride",
                            icon: Icons.directions_car_outlined,
                            selected: selectedRideType == "basic",
                            isDark: isDark,
                            onTap: () async {
                              if (selectedRideType == "basic") {
                                return;
                              }

                              setState(() {
                                selectedRideType = "basic";
                              });

                              if (locationsSelected) {
                                await _calculateFare();
                              }
                            },
                          ),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: _RideTypeCard(
                            title: "Premium",
                            subtitle: "More comfort",
                            icon: Icons.star_outline_rounded,
                            selected: selectedRideType == "premium",
                            isDark: isDark,
                            onTap: () async {
                              if (selectedRideType == "premium") {
                                return;
                              }

                              setState(() {
                                selectedRideType = "premium";
                              });

                              if (locationsSelected) {
                                await _calculateFare();
                              }
                            },
                          ),
                        ),
                      ],
                    ),

                    // ==================================================
                    // FARE
                    // ==================================================
                    if (locationsSelected) ...[
                      const SizedBox(height: 20),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1E1E22)
                              : const Color(0xFFF8F7FA),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withOpacity(0.07)
                                : Colors.black.withOpacity(0.06),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Estimated fare",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark
                                              ? Colors.white54
                                              : Colors.black54,
                                        ),
                                      ),

                                      const SizedBox(height: 5),

                                      if (fareError.isNotEmpty)
                                        Text(
                                          fareError,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.redAccent,
                                          ),
                                        )
                                      else
                                        Text(
                                          selectedRideType == "premium"
                                              ? "Premium ride"
                                              : "Basic ride",
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: isDark
                                                ? Colors.white
                                                : Colors.black87,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),

                                if (calculatingFare)
                                  const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: senmiRidePurple,
                                    ),
                                  )
                                else
                                  Text(
                                    _formatFare(estimatedFare),
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? Colors.white
                                          : senmiRidePurple,
                                    ),
                                  ),
                              ],
                            ),

                            if (estimatedDistanceKm != null ||
                                estimatedDurationMinutes != null) ...[
                              const SizedBox(height: 15),

                              Divider(
                                height: 1,
                                color: isDark ? Colors.white10 : Colors.black12,
                              ),

                              const SizedBox(height: 13),

                              Row(
                                children: [
                                  if (estimatedDistanceKm != null)
                                    Expanded(
                                      child: _FareInfo(
                                        icon: Icons.route_rounded,
                                        label:
                                            "${estimatedDistanceKm!.toStringAsFixed(2)} km",
                                        isDark: isDark,
                                      ),
                                    ),

                                  if (estimatedDistanceKm != null &&
                                      estimatedDurationMinutes != null)
                                    const SizedBox(width: 10),

                                  if (estimatedDurationMinutes != null)
                                    Expanded(
                                      child: _FareInfo(
                                        icon: Icons.schedule_rounded,
                                        label: "$estimatedDurationMinutes min",
                                        isDark: isDark,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // ==================================================
                      // REQUEST BUTTON
                      // ==================================================
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed:
                              estimatedFare != null &&
                                  estimatedDistanceKm != null &&
                                  estimatedDurationMinutes != null &&
                                  !calculatingFare
                              ? _requestRide
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: senmiRidePurple,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: isDark
                                ? Colors.white10
                                : Colors.black12,
                            disabledForegroundColor: isDark
                                ? Colors.white30
                                : Colors.black38,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(17),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.local_taxi_rounded, size: 21),

                              const SizedBox(width: 8),

                              Text(
                                estimatedFare != null
                                    ? "Request ${selectedRideType == "premium" ? "Premium" : "Basic"} Ride"
                                    : "Calculating fare...",
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 25),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Recent rides",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),

                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const RideHistoryScreen(),
                              ),
                            );
                          },
                          child: const Text(
                            "View all",
                            style: TextStyle(
                              color: senmiRidePurple,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (loadingRecentRides)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(15),
                          child: CircularProgressIndicator(
                            color: senmiRidePurple,
                          ),
                        ),
                      )
                    else if (recentRides.isEmpty)
                      Text(
                        "Your recent rides will appear here.",
                        style: TextStyle(
                          color: isDark ? Colors.white54 : Colors.black54,
                          fontSize: 13,
                        ),
                      )
                    else
                      ...recentRides.whereType<Map>().map((ride) {
                        return _recentRideCard(
                          Map<String, dynamic>.from(ride),
                          isDark,
                        );
                      }),

                    const SizedBox(height: 18),

                    // ==================================================
                    // FOOTER
                    // ==================================================
                    Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 14,
                            color: isDark ? Colors.white38 : Colors.black38,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            "Safe, reliable rides with Senmi",
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.white38 : Colors.black38,
                            ),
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
}

// ============================================================
// RIDE MAP PICKER
//
// This wraps the existing shared MapPickerScreen.
// MapPickerScreen itself is NOT changed.
// ============================================================

class RideMapPicker extends StatelessWidget {
  final LatLng initialLocation;
  final bool useCurrentLocation;
  final String selectionType;

  const RideMapPicker({
    super.key,
    required this.initialLocation,
    required this.useCurrentLocation,
    required this.selectionType,
  });

  @override
  Widget build(BuildContext context) {
    final isPickup = selectionType == "Pickup";

    return Stack(
      children: [
        MapPickerScreen(
          initialLocation: initialLocation,
          useCurrentLocation: useCurrentLocation,
        ),

        Positioned(
          left: 16,
          right: 16,
          bottom: 150,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor.withOpacity(0.96),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isPickup
                      ? Colors.green.withOpacity(0.20)
                      : Colors.redAccent.withOpacity(0.20),
                ),
                boxShadow: const [
                  BoxShadow(
                    blurRadius: 15,
                    offset: Offset(0, 5),
                    color: Colors.black26,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isPickup
                          ? Colors.green.withOpacity(0.10)
                          : Colors.redAccent.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isPickup
                          ? Icons.my_location_rounded
                          : Icons.location_on_rounded,
                      color: isPickup ? Colors.green : Colors.redAccent,
                      size: 21,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPickup ? "Choose Pickup" : "Choose Destination",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).textTheme.bodyLarge?.color,
                          ),
                        ),

                        const SizedBox(height: 3),

                        Text(
                          isPickup
                              ? "Move the pin to picked up."
                              : "Move the pin to where you want to go.",
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.35,
                            color: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.color?.withOpacity(0.60),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isPickup
                          ? Colors.green.withOpacity(0.10)
                          : Colors.redAccent.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isPickup ? "1 of 2" : "2 of 2",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: isPickup ? Colors.green : Colors.redAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// TOP ICON BUTTON
// ============================================================

class _TopIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _TopIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E22) : const Color(0xFFF6F4F8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.07)
                  : Colors.black.withOpacity(0.06),
            ),
          ),
          child: Icon(
            icon,
            size: 21,
            color: isDark ? Colors.white70 : Colors.black87,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// LOCATION FIELD
// ============================================================

class _LocationField extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final bool isDark;
  final bool loading;
  final bool hasLocation;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _LocationField({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.isDark,
    required this.loading,
    required this.hasLocation,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF25252A) : const Color(0xFFF9F8FA),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hasLocation
                  ? senmiRidePurple
                  : isDark
                  ? Colors.white.withOpacity(0.06)
                  : Colors.black.withOpacity(0.05),
              width: hasLocation ? 1.2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 3),

                    if (loading)
                      Row(
                        children: [
                          const SizedBox(
                            width: 13,
                            height: 13,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: senmiRidePurple,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            "Opening map...",
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark ? Colors.white54 : Colors.black54,
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        value,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: hasLocation
                              ? (isDark ? Colors.white : Colors.black87)
                              : (isDark ? Colors.white54 : Colors.black54),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              if (loading)
                const SizedBox.shrink()
              else if (hasLocation)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // EDIT BUTTON
                    TextButton(
                      onPressed: onTap,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        "Edit",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: senmiRidePurple,
                        ),
                      ),
                    ),

                    // CLEAR BUTTON
                    if (onClear != null)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 30,
                          minHeight: 30,
                        ),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                        onPressed: onClear,
                      ),
                  ],
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: isDark ? Colors.white38 : Colors.black38,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// RIDE TYPE CARD
// ============================================================

class _RideTypeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _RideTypeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? senmiRidePurple.withOpacity(0.08)
                : isDark
                ? const Color(0xFF1E1E22)
                : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? senmiRidePurple
                  : isDark
                  ? Colors.white.withOpacity(0.07)
                  : Colors.black.withOpacity(0.06),
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected
                      ? senmiRidePurple
                      : senmiRidePurple.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: selected ? Colors.white : senmiRidePurple,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),

              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: senmiRidePurple,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// FARE INFO
// ============================================================

class _FareInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;

  const _FareInfo({
    required this.icon,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.04)
            : Colors.black.withOpacity(0.025),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: senmiRidePurple),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

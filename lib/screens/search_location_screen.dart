import 'package:flutter/material.dart';
import 'package:csc_picker_plus/csc_picker_plus.dart';
import 'package:osm_nominatim/osm_nominatim.dart';
import 'package:latlong2/latlong.dart';
import '../widgets/custom_toast.dart';

class SearchLocationScreen extends StatefulWidget {
  const SearchLocationScreen({super.key});

  @override
  State<SearchLocationScreen> createState() => _SearchLocationScreenState();
}

class _SearchLocationScreenState extends State<SearchLocationScreen> {
  String? _country;
  String? _state;
  String? _city;
  bool _isLoading = false;

  void _searchLocation() async {
    if (_country == null) {
      CustomToast.show(context, "Please select at least a Country", isError: true);
      return;
    }

    setState(() => _isLoading = true);

    // Construct query
    // API expects format: "street, city, county, state, country"
    // We have Country, State, City.
    // Query format: "City, State, Country"
    final List<String> queryParts = [];
    if (_city != null && _city != "City") queryParts.add(_city!);
    if (_state != null && _state != "State") queryParts.add(_state!);
    queryParts.add(_country!);

    final query = queryParts.join(", ");

    try {
      final nominatim = Nominatim(userAgent: 'GhostGPS/1.0');
      final results = await nominatim.searchByName(query: query, limit: 1, addressDetails: true, extraTags: true, nameDetails: true);

      if (results.isNotEmpty) {
        final first = results.first;
        if (mounted) {
          Navigator.pop(context, LatLng(first.lat, first.lon));
        }
      } else {
        if (mounted) {
          CustomToast.show(context, "Location not found via Nominatim.", isError: true);
        }
      }
    } catch (e) {
      if (mounted) {
        CustomToast.show(context, "Error searching location: $e", isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Search Location"),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        titleTextStyle: const TextStyle(color: Colors.black87, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            CSCPickerPlus(
              layout: Layout.vertical,
              flagState: CountryFlag.ENABLE,
              onCountryChanged: (value) {
                setState(() => _country = value);
              },
              onStateChanged: (value) {
                setState(() => _state = value);
              },
              onCityChanged: (value) {
                setState(() => _city = value);
              },
              // UI Customization
              dropdownDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade300, width: 1),
                boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), spreadRadius: 1, blurRadius: 5, offset: const Offset(0, 3))],
              ),
              disabledDropdownDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.grey.shade100,
                border: Border.all(color: Colors.grey.shade300, width: 1),
              ),
              countrySearchPlaceholder: "Country",
              stateSearchPlaceholder: "State",
              citySearchPlaceholder: "City",
              countryDropdownLabel: "Select Country",
              stateDropdownLabel: "Select State",
              cityDropdownLabel: "Select City",
              selectedItemStyle: const TextStyle(color: Colors.black87, fontSize: 16),
              dropdownHeadingStyle: const TextStyle(color: Colors.black87, fontSize: 18, fontWeight: FontWeight.bold),
              dropdownItemStyle: const TextStyle(color: Colors.black87, fontSize: 16),
              searchBarRadius: 12,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _searchLocation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2962FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                child: _isLoading
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text("Find Location", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

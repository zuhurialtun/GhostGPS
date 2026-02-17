import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';

import 'package:latlong2/latlong.dart';
import '../models/saved_location.dart';
import '../services/storage_service.dart';
import 'favorites_screen.dart';
import 'search_location_screen.dart';
import '../widgets/custom_toast.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  LatLng _currentCenter = const LatLng(39.9334, 32.8597); // Ankara default
  LatLng? _selectedLocation;
  bool _isMocking = false;
  static const platform = MethodChannel('com.ghostgps.fake_gps/mock');

  @override
  void initState() {
    super.initState();
    _selectedLocation = null; // Ensure start button is hidden on init
    // Permissions are now handled in PermissionScreen before this screen is loaded.
    // WidgetsBinding.instance.addPostFrameCallback((_) => _checkPermissions());

    platform.setMethodCallHandler((call) async {
      if (call.method == 'mockStopped') {
        if (mounted) {
          setState(() {
            _isMocking = false;
          });
          CustomToast.show(context, "Mock location stopped.");
        }
      }
    });
  }

  void _handleTap(TapPosition tapPosition, LatLng point) {
    if (_isMocking) {
      platform.invokeMethod('stopMockLocation');
      setState(() {
        _isMocking = false;
      });
      CustomToast.show(context, "Mock location stopped due to new selection.");
    }

    setState(() {
      _selectedLocation = point;
    });
  }

  void _saveFavorite() {
    if (_selectedLocation == null) return;

    final TextEditingController nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Save Location"),
          content: TextField(
            controller: nameController,
            decoration: const InputDecoration(hintText: "Location Name"),
            autofocus: true,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            TextButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  final loc = SavedLocation(
                    id: DateTime.now().toIso8601String(),
                    name: nameController.text,
                    latitude: _selectedLocation!.latitude,
                    longitude: _selectedLocation!.longitude,
                  );
                  StorageService().saveLocation(loc).then((_) {
                    if (context.mounted) {
                      Navigator.pop(context);
                      CustomToast.show(context, "Saved to favorites!");
                    }
                  });
                }
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  void _toggleMockLocation() async {
    if (_selectedLocation == null) return;

    try {
      if (_isMocking) {
        await platform.invokeMethod('stopMockLocation');
        if (mounted) {
          CustomToast.show(context, "Mock location stopped.");
          setState(() {
            _isMocking = false;
          });
        }
      } else {
        await platform.invokeMethod('startMockLocation', {'latitude': _selectedLocation!.latitude, 'longitude': _selectedLocation!.longitude});
        if (mounted) {
          CustomToast.show(context, "Mock location started!");
          setState(() {
            _isMocking = true;
          });
        }
      }
    } on PlatformException catch (e) {
      if (mounted) {
        CustomToast.show(context, "Error: ${e.message}", isError: true);
      }
    }
  }

  @override
  void dispose() {
    if (_isMocking) {
      platform.invokeMethod('stopMockLocation');
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true, // Make map go behind app bar for full screen feel? No, keep it standard for now or simple clean.
      appBar: AppBar(
        title: const Text(
          'GHOST GPS',
          style: TextStyle(letterSpacing: 1.2, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        backgroundColor: Colors.white.withOpacity(0.9),
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(initialCenter: _currentCenter, initialZoom: 13.0, onTap: _handleTap),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
                userAgentPackageName: 'com.ghostgps.fake_gps',
                subdomains: const ['a', 'b', 'c', 'd'],
              ),
              if (_selectedLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selectedLocation!,
                      width: 80,
                      height: 80,
                      child: const Icon(Icons.location_on, color: Color(0xFF2962FF), size: 48), // Accent Blue
                    ),
                  ],
                ),
            ],
          ),

          // Bottom Control Panel
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Left Buttons Container
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Favorites Button (Bottom Left)
                        FloatingActionButton(
                          heroTag: "fav_btn",
                          onPressed: () {
                            Navigator.of(context).push(MaterialPageRoute(builder: (context) => const FavoritesScreen())).then((val) {
                              if (val is SavedLocation) {
                                if (_isMocking) {
                                  platform.invokeMethod('stopMockLocation');
                                  setState(() {
                                    _isMocking = false;
                                  });
                                  CustomToast.show(context, "Mock location stopped due to new selection.");
                                }
                                setState(() {
                                  _selectedLocation = LatLng(val.latitude, val.longitude);
                                  _mapController.move(_selectedLocation!, 15);
                                });
                              }
                            });
                          },
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.pinkAccent,
                          elevation: 4,
                          tooltip: 'Favorites',
                          child: const Icon(Icons.favorite),
                        ),

                        const SizedBox(width: 16),

                        // Search Button (Bottom Left, next to Favorites)
                        FloatingActionButton(
                          heroTag: "search_btn",
                          onPressed: () {
                            Navigator.of(context).push(MaterialPageRoute(builder: (context) => const SearchLocationScreen())).then((val) {
                              if (val is LatLng) {
                                if (_isMocking) {
                                  platform.invokeMethod('stopMockLocation');
                                  setState(() {
                                    _isMocking = false;
                                  });
                                  CustomToast.show(context, "Mock location stopped due to new selection.");
                                }
                                setState(() {
                                  _selectedLocation = val;
                                  _mapController.move(_selectedLocation!, 15);
                                });
                              }
                            });
                          },
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF2962FF),
                          elevation: 4,
                          tooltip: 'Search',
                          child: const Icon(Icons.search),
                        ),
                      ],
                    ),

                    const Spacer(),

                    // Action Buttons (Right Side)
                    if (_selectedLocation != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FloatingActionButton(
                            heroTag: "save_btn",
                            onPressed: _saveFavorite,
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black87,
                            elevation: 4,
                            tooltip: 'Save Location',
                            child: const Icon(Icons.bookmark_add),
                          ),
                          const SizedBox(width: 16),
                          FloatingActionButton.extended(
                            heroTag: "start_btn",
                            onPressed: _toggleMockLocation,
                            icon: Icon(_isMocking ? Icons.stop_circle_outlined : Icons.play_circle_fill),
                            label: Text(_isMocking ? "STOP" : "START", style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.0)),
                            backgroundColor: _isMocking ? Colors.redAccent : const Color(0xFF2962FF),
                            foregroundColor: Colors.white,
                            elevation: 4,
                          ),
                        ],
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

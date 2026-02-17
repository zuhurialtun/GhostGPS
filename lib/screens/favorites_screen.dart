import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../models/saved_location.dart';
import '../services/storage_service.dart';
import '../widgets/custom_toast.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final StorageService _storageService = StorageService();
  List<SavedLocation> _favorites = [];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final favs = await _storageService.getFavorites();
    setState(() {
      _favorites = favs;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Favorites", style: TextStyle(letterSpacing: 1.0)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF1A237E)),
      ),
      backgroundColor: const Color(0xFFF5F7FA),
      body: _favorites.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.bookmark_border, size: 80, color: Colors.blueGrey),
                  SizedBox(height: 16),
                  Text(
                    "No favorites yet.",
                    style: TextStyle(color: Colors.blueGrey, fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _favorites.length,
              itemBuilder: (context, index) {
                final loc = _favorites[index];
                return Card(
                  color: Colors.white,
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.blueGrey.withOpacity(0.1)),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    leading: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE3F2FD), // Light Blue
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.location_on, color: Color(0xFF2962FF)),
                    ),
                    title: Text(
                      loc.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF263238), fontSize: 16),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        "${loc.latitude.toStringAsFixed(4)}, ${loc.longitude.toStringAsFixed(4)}",
                        style: TextStyle(color: Colors.blueGrey[400], fontSize: 13),
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context, loc);
                    },
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == 'copy') {
                          await Clipboard.setData(ClipboardData(text: "${loc.latitude}, ${loc.longitude}"));
                          if (mounted) {
                            CustomToast.show(context, "Coordinates copied to clipboard");
                          }
                        } else if (value == 'share') {
                          final String text =
                              "${loc.name}\n${loc.latitude}, ${loc.longitude}\nhttps://www.google.com/maps/search/?api=1&query=${loc.latitude},${loc.longitude}";
                          await Share.share(text);
                        } else if (value == 'delete') {
                          await _storageService.removeLocation(loc.id);
                          _loadFavorites();
                        }
                      },
                      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                        const PopupMenuItem<String>(
                          value: 'copy',
                          child: ListTile(leading: Icon(Icons.copy, size: 20), title: Text('Copy Coordinates'), contentPadding: EdgeInsets.zero),
                        ),
                        const PopupMenuItem<String>(
                          value: 'share',
                          child: ListTile(leading: Icon(Icons.share, size: 20), title: Text('Share Location'), contentPadding: EdgeInsets.zero),
                        ),
                        const PopupMenuDivider(),
                        const PopupMenuItem<String>(
                          value: 'delete',
                          child: ListTile(
                            leading: Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                            title: Text('Delete', style: TextStyle(color: Colors.redAccent)),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                      icon: const Icon(Icons.more_vert, color: Colors.blueGrey),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddLocationDialog,
        backgroundColor: const Color(0xFF2962FF),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showAddLocationDialog() {
    final nameController = TextEditingController();
    final coordsController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Add New Location"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: "Name", hintText: "e.g. Home"),
                  autofocus: true,
                ),
                TextField(
                  controller: coordsController,
                  decoration: const InputDecoration(
                    labelText: "Coordinates (Lat, Long)",
                    hintText: "e.g. 41.0082, 28.9784",
                    helperText: "Separate with comma or space",
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                final coordsText = coordsController.text.trim();

                if (name.isEmpty || coordsText.isEmpty) {
                  CustomToast.show(context, "All fields are required.", isError: true);
                  return;
                }

                // Parse coordinates
                // Split by comma or whitespace, filter out empty strings
                final parts = coordsText.split(RegExp(r'[,\s]+')).where((s) => s.isNotEmpty).toList();

                if (parts.length != 2) {
                  CustomToast.show(context, "Invalid format. Usage: Lat, Long", isError: true);
                  return;
                }

                final lat = double.tryParse(parts[0]);
                final long = double.tryParse(parts[1]);

                if (lat == null || lat < -90 || lat > 90) {
                  CustomToast.show(context, "Invalid Latitude. Must be between -90 and 90.", isError: true);
                  return;
                }

                if (long == null || long < -180 || long > 180) {
                  CustomToast.show(context, "Invalid Longitude. Must be between -180 and 180.", isError: true);
                  return;
                }

                final newLoc = SavedLocation(id: DateTime.now().toIso8601String(), name: name, latitude: lat, longitude: long);

                _storageService.saveLocation(newLoc).then((_) {
                  _loadFavorites();
                  Navigator.pop(context);
                  CustomToast.show(context, "Location added successfully!");
                });
              },
              child: const Text("Add"),
            ),
          ],
        );
      },
    );
  }
}

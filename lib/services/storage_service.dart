import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/saved_location.dart';

class StorageService {
  static const String _favoritesKey = 'favorites';

  Future<void> saveLocation(SavedLocation location) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> favorites = prefs.getStringList(_favoritesKey) ?? [];
    favorites.add(jsonEncode(location.toJson()));
    await prefs.setStringList(_favoritesKey, favorites);
  }

  Future<List<SavedLocation>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> favorites = prefs.getStringList(_favoritesKey) ?? [];
    return favorites.map((e) => SavedLocation.fromJson(jsonDecode(e))).toList();
  }

  Future<void> removeLocation(String id) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> favorites = prefs.getStringList(_favoritesKey) ?? [];
    favorites.removeWhere((element) {
      final loc = SavedLocation.fromJson(jsonDecode(element));
      return loc.id == id;
    });
    await prefs.setStringList(_favoritesKey, favorites);
  }
}

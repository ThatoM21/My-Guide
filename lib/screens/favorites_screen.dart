import 'package:flutter/material.dart';

import '../services/places_repository.dart';
import '../services/trips_api.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final favorites = await TripsApi.favorites();
      final places = await PlacesRepository.instance.load();
      final byId = {for (final place in places) place['id']: place};
      if (!mounted) return;
      setState(() {
        _items = favorites.map((item) {
          final placeId = item['place']?.toString() ?? '';
          final place = byId[placeId];
          return {
            'placeId': placeId,
            'name': item['place_name']?.toString() ?? place?['title'] ?? 'Place',
            'location': place?['location']?.toString() ?? 'Pretoria',
          };
        }).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _remove(String placeId) async {
    try {
      await TripsApi.removeFavorite(placeId);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Favorites"),
        backgroundColor: Colors.deepPurple,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : _items.isEmpty
                  ? const Center(
                      child: Text(
                        "Your favorites will appear here",
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final place = _items[index];
                        return Card(
                          color: const Color(0xFF1A0A2E),
                          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          child: ListTile(
                            leading: const Icon(Icons.place, color: Colors.deepPurpleAccent),
                            title: Text(
                              place['name'] ?? 'Unknown',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              place['location'] ?? 'Pretoria',
                              style: const TextStyle(color: Colors.white70),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.redAccent),
                              onPressed: () => _remove(place['placeId'] as String),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}

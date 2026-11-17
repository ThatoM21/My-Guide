import 'package:flutter/material.dart';

import '../services/trips_api.dart';

class PlacesVisitedScreen extends StatefulWidget {
  const PlacesVisitedScreen({super.key});

  @override
  State<PlacesVisitedScreen> createState() => _PlacesVisitedScreenState();
}

class _PlacesVisitedScreenState extends State<PlacesVisitedScreen> {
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
      final items = await TripsApi.visited();
      if (!mounted) return;
      setState(() {
        _items = items;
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

  Future<void> _remove(String id) async {
    try {
      await TripsApi.removeVisited(id);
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
        title: const Text("Places I've Visited"),
        backgroundColor: Colors.deepPurple,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!, style: const TextStyle(color: Colors.white)),
                  ),
                )
              : _items.isEmpty
                  ? const Center(
                      child: Text(
                        "Places you mark as visited will appear here",
                        style: TextStyle(color: Colors.white, fontSize: 18),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        final when = [
                          item['visited_on']?.toString() ?? '',
                          item['visited_time']?.toString() ?? '',
                        ].where((part) => part.isNotEmpty).join(' ');
                        return Card(
                          color: const Color(0xFF1A0A2E),
                          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          child: ListTile(
                            leading: const Icon(Icons.place, color: Colors.deepPurpleAccent),
                            title: Text(
                              item['place_name']?.toString() ?? 'Place',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              when.isEmpty ? 'Visited' : when,
                              style: const TextStyle(color: Colors.white70),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.redAccent),
                              onPressed: () => _remove(item['id'].toString()),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}

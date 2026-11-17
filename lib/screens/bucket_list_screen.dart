import 'package:flutter/material.dart';

import '../services/trips_api.dart';

class BucketListScreen extends StatefulWidget {
  const BucketListScreen({super.key});

  @override
  State<BucketListScreen> createState() => _BucketListScreenState();
}

class _BucketListScreenState extends State<BucketListScreen> {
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
      final items = await TripsApi.bucketList();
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

  Future<void> _toggle(Map<String, dynamic> item) async {
    try {
      await TripsApi.setBucketCompleted(
        item['id'].toString(),
        item['is_completed'] != true,
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _remove(String id) async {
    try {
      await TripsApi.removeBucketItem(id);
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
        title: const Text("Bucket List"),
        backgroundColor: Colors.deepPurple,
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
                        "Your bucket list will appear here",
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        final done = item['is_completed'] == true;
                        return Card(
                          color: const Color(0xFF1A0A2E),
                          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          child: ListTile(
                            leading: IconButton(
                              icon: Icon(
                                done ? Icons.check_circle : Icons.radio_button_unchecked,
                                color: done ? Colors.greenAccent : Colors.white70,
                              ),
                              onPressed: () => _toggle(item),
                            ),
                            title: Text(
                              item['place_name']?.toString() ?? 'Place',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                decoration: done ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            subtitle: Text(
                              item['notes']?.toString().isNotEmpty == true
                                  ? item['notes'].toString()
                                  : 'Saved place',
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

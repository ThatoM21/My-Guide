import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/trips_api.dart';
import '../widgets/catalog_image.dart';

class PlaceDetailsScreen extends StatefulWidget {
  final String placeId;
  final String title;
  final String location;
  final String imageUrl;
  final String rating;
  final String category;
  final String distance;
  final String description;
  final String moreInfo;
  final String openingHours;
  final double latitude;
  final double longitude;

  const PlaceDetailsScreen({
    super.key,
    this.placeId = '',
    required this.title,
    required this.location,
    required this.imageUrl,
    required this.rating,
    required this.category,
    this.distance = "",
    required this.description,
    required this.moreInfo,
    required this.openingHours,
    this.latitude = 0,
    this.longitude = 0,
  });

  factory PlaceDetailsScreen.fromMap(Map<String, dynamic> place) {
    return PlaceDetailsScreen(
      placeId: place['id']?.toString() ?? '',
      title: place['title']?.toString() ?? '',
      location: place['location']?.toString() ?? '',
      imageUrl: place['image']?.toString() ?? '',
      rating: place['rating']?.toString() ?? '',
      category: place['category']?.toString() ?? '',
      distance: place['distance']?.toString() ?? '',
      description: place['description']?.toString() ?? '',
      moreInfo: place['moreInfo']?.toString() ?? '',
      openingHours: place['hours']?.toString() ?? '',
      latitude: (place['lat'] as num?)?.toDouble() ?? 0,
      longitude: (place['lng'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  State<PlaceDetailsScreen> createState() => _PlaceDetailsScreenState();
}

class _PlaceDetailsScreenState extends State<PlaceDetailsScreen> {
  bool _showMore = false;
  bool _isFavourite = false;

  @override
  void initState() {
    super.initState();
    _loadFavorite();
  }

  Future<void> _loadFavorite() async {
    if (widget.placeId.isEmpty) return;
    try {
      final favorites = await TripsApi.favorites();
      if (!mounted) return;
      setState(() {
        _isFavourite = favorites.any((item) => item['place']?.toString() == widget.placeId);
      });
    } catch (_) {}
  }

  Future<void> _toggleFavorite() async {
    if (widget.placeId.isEmpty) return;
    try {
      if (_isFavourite) {
        await TripsApi.removeFavorite(widget.placeId);
      } else {
        await TripsApi.addFavorite(widget.placeId);
      }
      if (!mounted) return;
      setState(() => _isFavourite = !_isFavourite);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _openDirections() async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${widget.latitude},${widget.longitude}',
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open directions.')),
      );
    }
  }

  Future<void> _saveTrip(Future<void> Function() action, String success) async {
    if (widget.placeId.isEmpty) return;
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF18181A),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: const Color(0xFF18181A),
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: Icon(
                  _isFavourite ? Icons.favorite : Icons.favorite_border,
                  color: _isFavourite ? Colors.redAccent : Colors.white,
                ),
                onPressed: _toggleFavorite,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                widget.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CatalogImage(
                    source: widget.imageUrl,
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black87,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blueAccent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          widget.category,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.star,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        widget.rating,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  _InfoRow(
                    icon: Icons.location_on,
                    iconColor: Colors.redAccent,
                    text: widget.location,
                  ),

                  const SizedBox(height: 12),

                  _InfoRow(
                    icon: Icons.directions_walk,
                    iconColor: Colors.greenAccent,
                    text: widget.distance,
                  ),

                  const SizedBox(height: 20),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: const Color(0xFF252525),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: _InfoRow(
                      icon: Icons.access_time,
                      iconColor: Colors.blueAccent,
                      text: widget.openingHours,
                    ),
                  ),

                  const SizedBox(height: 30),

                  const Text(
                    "About this place",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    widget.description,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 12),
                                    TextButton(
                    onPressed: () {
                      setState(() {
                        _showMore = !_showMore;
                      });
                    },
                    child: Text(
                      _showMore ? "See Less" : "See More",
                      style: const TextStyle(
                        color: Colors.blueAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 300),
                    crossFadeState: _showMore
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    firstChild: const SizedBox.shrink(),
                    secondChild: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),

                        const Text(
                          "More Information",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          widget.moreInfo,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 35),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _saveTrip(
                        () => TripsApi.addBucketItem(widget.placeId),
                        'Added to your bucket list.',
                      ),
                      icon: const Icon(Icons.star_outline),
                      label: const Text('Add to bucket list'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _saveTrip(
                        () => TripsApi.markVisited(widget.placeId),
                        'Marked as visited.',
                      ),
                      icon: const Icon(Icons.check),
                      label: const Text("I've visited this"),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openDirections,
                      icon: const Icon(Icons.navigation),
                      label: const Text(
                        "Navigate",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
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

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String text;

  const _InfoRow({
    required this.icon,
    required this.iconColor,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: iconColor,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),
        ),
      ],
    );
  }
}
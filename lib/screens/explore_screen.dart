import 'package:flutter/material.dart';

import '../data/itinerary_data.dart';
import '../services/places_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/catalog_image.dart';

import 'place_details_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, this.itineraryDayId});

  final String? itineraryDayId;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String selectedCategory = 'All';
  List<Map<String, dynamic>> _places = [];
  bool _loading = true;
  String? _error;

  final List<String> categories = [
    'All',
    'Attraction',
    'Hotel',
    'Restaurant',
    'Shopping',
    'Event',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final places = await PlacesRepository.instance.load();
      if (!mounted) return;
      setState(() {
        _places = places;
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

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: Text(_error!, style: const TextStyle(color: Colors.white))),
      );
    }
    final filteredPlaces = selectedCategory == 'All'
        ? _places
        : _places
            .where(
              (place) => place['category'] == selectedCategory,
            )
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Explore',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: Column(
        children: [
          // CATEGORY BUTTONS
          SizedBox(
            height: 55,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
              ),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];

                final bool selected =
                    selectedCategory == category;

                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: selected,

                    onSelected: (_) {
                      setState(() {
                        selectedCategory = category;
                      });
                    },

                    selectedColor: AppColors.accent,
                    backgroundColor: AppColors.card,

                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.white
                          : Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 10),

          // PLACES
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: filteredPlaces.length,

              itemBuilder: (context, index) {
                final place = filteredPlaces[index];

                return Container(
                  margin: const EdgeInsets.only(bottom: 20),

                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(20),
                  ),

                  clipBehavior: Clip.antiAlias,

                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      // IMAGE
                      CatalogImage(
                        source: place['image']?.toString() ?? '',
                        height: 190,
                        width: double.infinity,
                      ),

                      // INFORMATION
                      Padding(
                        padding: const EdgeInsets.all(16),

                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,

                          children: [
                            // TITLE + RATING
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    place['title'],

                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                  ),
                                ),

                                const Icon(
                                  Icons.star,
                                  color: Colors.orange,
                                  size: 18,
                                ),

                                const SizedBox(width: 4),

                                Text(
                                  place['rating'],

                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),

                            // LOCATION
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on,
                                  color: AppColors.accent,
                                  size: 18,
                                ),

                                const SizedBox(width: 5),

                                Expanded(
                                  child: Text(
                                    place['location'],

                                    style: const TextStyle(
                                      color: Colors.white60,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            // DESCRIPTION
                            Text(
                              place['description'],

                              maxLines: 2,

                              overflow:
                                  TextOverflow.ellipsis,

                              style: const TextStyle(
                                color: Colors.white60,
                                height: 1.4,
                              ),
                            ),

                            const SizedBox(height: 15),

                            // BUTTONS
                            Row(
                              children: [
                                Expanded(
                                  child:
                                      ElevatedButton.icon(
                                    onPressed: () async {
                                      final String placeName =
                                          place['title'];
                                      try {
                                        await ItineraryData.addPlace(
                                          placeId: place['id'].toString(),
                                          dayId: widget.itineraryDayId,
                                        );
                                        if (!context.mounted) return;
                                        String? dayName;
                                        for (final day in ItineraryData.days) {
                                          if (day['id'] == widget.itineraryDayId) {
                                            dayName = day['day']?.toString();
                                            break;
                                          }
                                        }
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              dayName == null || dayName.isEmpty
                                                  ? '$placeName added to your itinerary.'
                                                  : '$placeName added to $dayName.',
                                            ),
                                            duration: const Duration(seconds: 2),
                                          ),
                                        );
                                      } catch (error) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text(error.toString())),
                                        );
                                      }
                                    },

                                    icon: const Icon(
                                      Icons.add,
                                      size: 18,
                                    ),

                                    label: const Text(
                                      'Add to Itinerary',
                                    ),

                                    style:
                                        ElevatedButton
                                            .styleFrom(
                                      backgroundColor:
                                          AppColors.accent,
                                      foregroundColor:
                                          Colors.white,
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 8),

                                // VIEW DETAILS
                                IconButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,

                                      MaterialPageRoute(
                                        builder: (_) =>
                                            PlaceDetailsScreen.fromMap(place),
                                      ),
                                    );
                                  },

                                  icon: const Icon(
                                    Icons
                                        .arrow_forward_ios,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
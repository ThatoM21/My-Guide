import 'package:flutter/material.dart';

import '../services/places_repository.dart';
import 'place_card.dart';

class SuggestedPlaces extends StatelessWidget {
  final ScrollController scrollController;

  const SuggestedPlaces({
    super.key,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: PlacesRepository.instance.load(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Could not load places.',
              style: TextStyle(color: Colors.white70),
            ),
          );
        }
        final places = snapshot.data ?? [];
        return ListView.separated(
          controller: scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          itemCount: places.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            return PlaceCard.fromMap(places[index]);
          },
        );
      },
    );
  }
}

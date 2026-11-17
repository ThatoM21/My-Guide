import '../services/places_repository.dart';

Future<Map<String, dynamic>?> matchCatalogPlace(String landmark) async {
  final query = landmark.trim().toLowerCase();
  if (query.isEmpty || query == 'unknown') return null;

  final places = await PlacesRepository.instance.load();

  for (final place in places) {
    final title = (place['title'] as String).toLowerCase();
    if (title.isEmpty) continue;
    if (query.contains(title) || title.contains(query)) {
      return place;
    }
  }

  const aliases = {
    'union building': 'Union Buildings',
    'voortrekker': 'Voortrekker Monument',
    'church square': 'Church Square',
    'freedom park': 'Freedom Park',
    'national zoological': 'National Zoological Garden',
    'pretoria zoo': 'National Zoological Garden',
    'loftus': 'Loftus Versfeld Stadium',
    'menlyn': 'Menlyn Park Shopping Centre',
  };

  for (final entry in aliases.entries) {
    if (query.contains(entry.key)) {
      for (final place in places) {
        if (place['title'] == entry.value) return place;
      }
    }
  }
  return null;
}

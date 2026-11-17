import '../services/trips_api.dart';

class ItineraryData {
  static const tripTitle = 'My Pretoria trip';
  static String? itineraryId;
  static List<Map<String, dynamic>> days = [];

  static Future<void> load() async {
    final trips = await TripsApi.itineraries();
    Map<String, dynamic>? mine;
    for (final trip in trips) {
      if (trip['title'] == tripTitle) {
        mine = trip;
        break;
      }
    }
    mine ??= trips.isEmpty ? null : trips.first;
    if (mine == null) {
      itineraryId = null;
      days = [];
      return;
    }
    itineraryId = mine['id'].toString();
    days = _daysFrom(mine['days']);
  }

  static Future<String> _ensure() async {
    if (itineraryId == null) await load();
    if (itineraryId != null) return itineraryId!;
    final created = await TripsApi.createItinerary(tripTitle);
    itineraryId = created['id'].toString();
    days = _daysFrom(created['days']);
    return itineraryId!;
  }

  static Future<void> addPlace({
    required String placeId,
    String? dayId,
  }) async {
    final id = await _ensure();
    if (days.isEmpty) {
      await TripsApi.createDay(id, {
        'day_number': 1,
        'title': 'Day 1',
        'notes': 'Pretoria',
      });
      await load();
    }
    final requested = dayId;
    final targetDayId = requested != null && days.any((day) => day['id'] == requested)
        ? requested
        : days.first['id'].toString();
    await TripsApi.createItem(id, targetDayId, {'place': placeId});
    await load();
  }

  static Future<void> removePlace(int dayIndex, int placeIndex) async {
    if (dayIndex < 0 || dayIndex >= days.length) return;
    final itemIds = days[dayIndex]['itemIds'];
    if (itemIds is! List || placeIndex < 0 || placeIndex >= itemIds.length) {
      return;
    }
    final id = itineraryId;
    final dayId = days[dayIndex]['id']?.toString();
    if (id == null || dayId == null) return;
    await TripsApi.deleteItem(id, dayId, itemIds[placeIndex].toString());
    await load();
  }

  static Future<void> addDay(String name, String date) async {
    final id = await _ensure();
    final number = days.fold<int>(0, (highest, day) {
      final current = day['dayNumber'] as int? ?? 0;
      return current > highest ? current : highest;
    }) + 1;
    await TripsApi.createDay(id, {
      'day_number': number,
      'title': name.trim().isEmpty ? 'Day $number' : name.trim(),
      'notes': date.trim().isEmpty ? 'New Day' : date.trim(),
    });
    await load();
  }

  static Future<void> renameDay(int dayIndex, String name, String date) async {
    if (dayIndex < 0 || dayIndex >= days.length) return;
    if (name.trim().isEmpty) return;
    final id = itineraryId;
    final dayId = days[dayIndex]['id']?.toString();
    if (id == null || dayId == null) return;
    await TripsApi.updateDay(id, dayId, {
      'title': name.trim(),
      'notes': date.trim().isEmpty ? 'New Day' : date.trim(),
    });
    await load();
  }

  static Future<void> deleteDay(int dayIndex) async {
    if (dayIndex < 0 || dayIndex >= days.length) return;
    if (days.length <= 1) return;
    final id = itineraryId;
    final dayId = days[dayIndex]['id']?.toString();
    if (id == null || dayId == null) return;
    await TripsApi.deleteDay(id, dayId);
    await load();
  }

  static List<Map<String, dynamic>> _daysFrom(dynamic raw) {
    if (raw is! List) return [];
    final mapped = <Map<String, dynamic>>[];
    for (final day in raw) {
      if (day is! Map) continue;
      final names = <String>[];
      final itemIds = <String>[];
      final items = day['items'];
      if (items is List) {
        for (final item in items) {
          if (item is! Map) continue;
          names.add(item['place_name']?.toString() ?? 'Place');
          itemIds.add(item['id'].toString());
        }
      }
      final title = day['title']?.toString().trim() ?? '';
      final notes = day['notes']?.toString().trim() ?? '';
      mapped.add({
        'id': day['id'].toString(),
        'dayNumber': day['day_number'] is int
            ? day['day_number']
            : int.tryParse('${day['day_number']}') ?? mapped.length + 1,
        'day': title.isEmpty ? 'Day ${day['day_number']}' : title,
        'date': notes,
        'places': names,
        'itemIds': itemIds,
      });
    }
    return mapped;
  }
}

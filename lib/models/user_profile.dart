class UserProfile {
  final String id;
  final String name;
  final String username;
  final String email;
  final String phone;
  final String firstName;
  final String lastName;
  final String bio;
  final String? avatar;
  final List<Landmark> landmarks;
  final List<Accommodation> accommodations;
  final List<VisitedPlace> visitedPlaces;
  final List<ItineraryDay> itinerary;
  final List<BucketItem> bucketList;

  UserProfile({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.phone,
    required this.firstName,
    required this.lastName,
    required this.bio,
    this.avatar,
    required this.landmarks,
    required this.accommodations,
    required this.visitedPlaces,
    required this.itinerary,
    required this.bucketList,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '${json['first_name'] ?? ''} ${json['last_name'] ?? ''}'.trim(),
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone_number'] ?? json['phone'] ?? '',
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      bio: json['bio'] ?? '',
      avatar: json['avatar'],
      landmarks: (json['landmarks'] as List<dynamic>?)
              ?.map((item) => Landmark.fromJson(item))
              .toList() ?? 
          [],
      accommodations: (json['accommodations'] as List<dynamic>?)
              ?.map((item) => Accommodation.fromJson(item))
              .toList() ?? 
          [],
      visitedPlaces: (json['visited_places'] as List<dynamic>?)
              ?.map((item) => VisitedPlace.fromJson(item))
              .toList() ?? 
          [],
      itinerary: (json['itinerary'] as List<dynamic>?)
              ?.map((item) => ItineraryDay.fromJson(item))
              .toList() ?? 
          [],
      bucketList: (json['bucket_list'] as List<dynamic>?)
              ?.map((item) => BucketItem.fromJson(item))
              .toList() ?? 
          [],
    );
  }
}

class Landmark {
  final String name;
  final String address;
  final String city;
  final String description;
  final String bookingUrl;
  final String image;

  Landmark({
    required this.name,
    required this.address,
    required this.city,
    required this.description,
    required this.bookingUrl,
    required this.image,
  });

  factory Landmark.fromJson(Map<String, dynamic> json) {
    return Landmark(
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      description: json['description'] ?? '',
      bookingUrl: json['booking_url'] ?? json['bookingUrl'] ?? '',
      image: json['image'] ?? '',
    );
  }
}

class Accommodation {
  final String name;
  final String address;
  final String city;
  final String country;
  final String bookingUrl;
  final String image;

  Accommodation({
    required this.name,
    required this.address,
    required this.city,
    required this.country,
    required this.bookingUrl,
    required this.image,
  });

  factory Accommodation.fromJson(Map<String, dynamic> json) {
    return Accommodation(
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      country: json['country'] ?? '',
      bookingUrl: json['booking_url'] ?? json['bookingUrl'] ?? '',
      image: json['image'] ?? '',
    );
  }
}

class VisitedPlace {
  final String place;
  final String date;
  final String time;
  final String notes;

  VisitedPlace({
    required this.place,
    required this.date,
    required this.time,
    required this.notes,
  });

  factory VisitedPlace.fromJson(Map<String, dynamic> json) {
    return VisitedPlace(
      place: json['place'] ?? '',
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      notes: json['notes'] ?? '',
    );
  }
}

class ItineraryDay {
  final String day;
  final String date;
  final String time;
  final String place;
  final String activity;

  ItineraryDay({
    required this.day,
    required this.date,
    required this.time,
    required this.place,
    required this.activity,
  });

  factory ItineraryDay.fromJson(Map<String, dynamic> json) {
    return ItineraryDay(
      day: json['day'] ?? '',
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      place: json['place'] ?? '',
      activity: json['activity'] ?? '',
    );
  }
}

class BucketItem {
  final String place;
  final String date;
  final String notes;

  BucketItem({
    required this.place,
    required this.date,
    required this.notes,
  });

  factory BucketItem.fromJson(Map<String, dynamic> json) {
    return BucketItem(
      place: json['place'] ?? '',
      date: json['date'] ?? '',
      notes: json['notes'] ?? '',
    );
  }
}
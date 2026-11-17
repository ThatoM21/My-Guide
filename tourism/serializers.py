from rest_framework import serializers

from .models import Place


class PlaceSerializer(serializers.ModelSerializer):
    """Catalogue place, using the JSON names the Flutter app already reads.

    Flutter name  <- database field
    title         <- title
    location      <- address
    lat / lng     <- latitude / longitude
    category      <- category slug (attraction, hotel, restaurant, ...)
    image         <- hero_image_url
    description   <- short_description
    moreInfo      <- description (the long text)
    hours         <- opening_hours
    distance      <- distance_from_cbd_km, formatted like "2.3 km"
    """

    location = serializers.CharField(source="address", read_only=True)
    lat = serializers.FloatField(source="latitude", read_only=True)
    lng = serializers.FloatField(source="longitude", read_only=True)
    category = serializers.CharField(source="category_id", read_only=True)
    image = serializers.CharField(source="hero_image_url", read_only=True)
    description = serializers.CharField(source="short_description", read_only=True)
    moreInfo = serializers.CharField(source="description", read_only=True)
    hours = serializers.CharField(source="opening_hours", read_only=True)
    rating = serializers.FloatField(read_only=True)
    distance = serializers.SerializerMethodField()
    distanceKm = serializers.FloatField(source="distance_from_cbd_km", read_only=True)

    class Meta:
        model = Place
        fields = [
            "id", "slug", "title", "category", "description", "moreInfo",
            "location", "city", "lat", "lng", "rating", "image", "hours",
            "is_open_24_hours", "price_level", "cuisine", "website_url",
            "distance", "distanceKm",
        ]
        read_only_fields = fields

    def get_distance(self, obj):
        if obj.distance_from_cbd_km is None:
            return None
        return f"{obj.distance_from_cbd_km:.1f} km"

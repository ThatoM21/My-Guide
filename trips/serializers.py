from django.utils import timezone
from rest_framework import serializers

from .models import (
    BucketListItem,
    Favorite,
    Itinerary,
    ItineraryDay,
    ItineraryItem,
    VisitedPlace,
)


class DuplicateCheckMixin:
    """Return a clean 400 instead of a database error for a repeated (user, place)."""

    duplicate_message = "This place is already in your list."

    def validate(self, attrs):
        request = self.context.get("request")
        place = attrs.get("place")
        if request and place and self.Meta.model.objects.filter(
            user=request.user, place=place
        ).exists():
            raise serializers.ValidationError({"place": self.duplicate_message})
        return attrs


class BucketListItemSerializer(DuplicateCheckMixin, serializers.ModelSerializer):
    place_name = serializers.CharField(source="place.title", read_only=True)
    added_at = serializers.DateTimeField(source="created_at", read_only=True)
    duplicate_message = "This place is already in your bucket list."

    class Meta:
        model = BucketListItem
        fields = [
            "id", "place", "place_name", "target_date", "notes",
            "is_completed", "added_at",
        ]
        read_only_fields = ["id", "added_at"]


class FavoriteSerializer(DuplicateCheckMixin, serializers.ModelSerializer):
    place_name = serializers.CharField(source="place.title", read_only=True)
    duplicate_message = "This place is already in your favorites."

    class Meta:
        model = Favorite
        fields = ["place", "place_name", "created_at"]
        read_only_fields = ["created_at"]


class VisitedPlaceSerializer(serializers.ModelSerializer):
    """The database allows one visit per place per day, not one per place ever."""

    place_name = serializers.CharField(source="place.title", read_only=True)

    class Meta:
        model = VisitedPlace
        fields = ["id", "place", "place_name", "visited_on", "visited_time", "notes", "created_at"]
        read_only_fields = ["id", "created_at"]

    def validate(self, attrs):
        request = self.context.get("request")
        place = attrs.get("place")
        if request and place:
            visited_on = attrs.get("visited_on") or timezone.localdate()
            if VisitedPlace.objects.filter(
                user=request.user, place=place, visited_on=visited_on
            ).exists():
                raise serializers.ValidationError(
                    {"place": "This place is already marked as visited on that day."}
                )
        return attrs


class ItineraryItemSerializer(serializers.ModelSerializer):
    place_name = serializers.SerializerMethodField()

    class Meta:
        model = ItineraryItem
        fields = [
            "id", "place", "place_name", "custom_place_name", "activity",
            "visit_time", "sort_order",
        ]

    def get_place_name(self, obj):
        return obj.place.title if obj.place_id else obj.custom_place_name


class ItineraryDaySerializer(serializers.ModelSerializer):
    items = ItineraryItemSerializer(many=True, read_only=True)

    class Meta:
        model = ItineraryDay
        fields = ["id", "day_number", "title", "planned_date", "notes", "items"]


class ItinerarySerializer(serializers.ModelSerializer):
    days = ItineraryDaySerializer(many=True, read_only=True)

    class Meta:
        model = Itinerary
        fields = [
            "id", "title", "description", "start_date", "end_date",
            "is_public", "created_at", "days",
        ]
        read_only_fields = ["id", "created_at"]

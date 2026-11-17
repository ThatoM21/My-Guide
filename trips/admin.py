from django.contrib import admin

from .models import BucketListItem, Itinerary, ItineraryItem, VisitedPlace


@admin.register(BucketListItem)
class BucketListItemAdmin(admin.ModelAdmin):
    list_display = ["id", "user", "place", "is_completed", "target_date", "created_at"]
    list_filter = ["is_completed", "created_at"]


@admin.register(VisitedPlace)
class VisitedPlaceAdmin(admin.ModelAdmin):
    list_display = ["id", "user", "place", "visited_on", "visited_time"]
    list_filter = ["visited_on", "created_at"]


@admin.register(Itinerary)
class ItineraryAdmin(admin.ModelAdmin):
    list_display = ["id", "user", "title", "start_date", "end_date"]
    list_filter = ["is_public", "start_date", "end_date", "created_at"]


@admin.register(ItineraryItem)
class ItineraryItemAdmin(admin.ModelAdmin):
    list_display = [
        "id",
        "day",
        "place",
        "custom_place_name",
        "activity",
        "visit_time",
    ]
    list_filter = ["day"]

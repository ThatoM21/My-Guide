from django.urls import path

from . import views

# All ids in this app are UUIDs (see trips/models.py), so use <uuid:...>.
urlpatterns = [
    path("bucket-list/", views.BucketListListCreate.as_view(), name="bucket-list"),
    path("bucket-list/<uuid:pk>/", views.BucketListDestroy.as_view(), name="bucket-list-detail"),
    path("favorites/", views.FavoriteListCreate.as_view(), name="favorites"),
    path("favorites/<uuid:place_id>/", views.FavoriteDestroy.as_view(), name="favorites-detail"),
    path("visited/", views.VisitedPlaceListCreate.as_view(), name="visited"),
    path("visited/<uuid:pk>/", views.VisitedPlaceDestroy.as_view(), name="visited-detail"),
    path("itineraries/", views.ItineraryListCreate.as_view(), name="itineraries"),
    path("itineraries/<uuid:pk>/", views.ItineraryDetail.as_view(), name="itinerary-detail"),
    path(
        "itineraries/<uuid:itinerary_id>/days/",
        views.ItineraryDayListCreate.as_view(),
        name="itinerary-days",
    ),
    path(
        "itineraries/<uuid:itinerary_id>/days/<uuid:pk>/",
        views.ItineraryDayDetail.as_view(),
        name="itinerary-day-detail",
    ),
    path(
        "itineraries/<uuid:itinerary_id>/days/<uuid:day_id>/items/",
        views.ItineraryItemListCreate.as_view(),
        name="itinerary-items",
    ),
    path(
        "itineraries/<uuid:itinerary_id>/days/<uuid:day_id>/items/<uuid:pk>/",
        views.ItineraryItemDetail.as_view(),
        name="itinerary-item-detail",
    ),
]

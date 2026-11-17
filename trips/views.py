from django.shortcuts import get_object_or_404
from rest_framework import generics, permissions

from .models import (
    BucketListItem,
    Favorite,
    Itinerary,
    ItineraryDay,
    ItineraryItem,
    VisitedPlace,
)
from .serializers import (
    BucketListItemSerializer,
    FavoriteSerializer,
    ItineraryDaySerializer,
    ItineraryItemSerializer,
    ItinerarySerializer,
    VisitedPlaceSerializer,
)


class OwnedByUserMixin:
    """Every trips endpoint needs a login and only touches the caller's rows."""

    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return super().get_queryset().filter(user=self.request.user)

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


# ---------- Bucket list ----------
class BucketListListCreate(OwnedByUserMixin, generics.ListCreateAPIView):
    queryset = BucketListItem.objects.select_related("place")
    serializer_class = BucketListItemSerializer


class BucketListDestroy(OwnedByUserMixin, generics.RetrieveUpdateDestroyAPIView):
    queryset = BucketListItem.objects.all()
    serializer_class = BucketListItemSerializer


# ---------- Favorites (primary key is user + place, so delete by place id) ----------
class FavoriteListCreate(OwnedByUserMixin, generics.ListCreateAPIView):
    queryset = Favorite.objects.select_related("place")
    serializer_class = FavoriteSerializer


class FavoriteDestroy(OwnedByUserMixin, generics.DestroyAPIView):
    queryset = Favorite.objects.all()
    serializer_class = FavoriteSerializer
    lookup_field = "place_id"
    lookup_url_kwarg = "place_id"


# ---------- Visited ----------
class VisitedPlaceListCreate(OwnedByUserMixin, generics.ListCreateAPIView):
    queryset = VisitedPlace.objects.select_related("place")
    serializer_class = VisitedPlaceSerializer


class VisitedPlaceDestroy(OwnedByUserMixin, generics.DestroyAPIView):
    queryset = VisitedPlace.objects.all()
    serializer_class = VisitedPlaceSerializer


# ---------- Itineraries ----------
class ItineraryListCreate(OwnedByUserMixin, generics.ListCreateAPIView):
    queryset = Itinerary.objects.prefetch_related("days__items__place")
    serializer_class = ItinerarySerializer


class ItineraryDetail(OwnedByUserMixin, generics.RetrieveUpdateDestroyAPIView):
    queryset = Itinerary.objects.prefetch_related("days__items__place")
    serializer_class = ItinerarySerializer


class _OwnedItineraryMixin:
    permission_classes = [permissions.IsAuthenticated]

    def _itinerary(self):
        return get_object_or_404(
            Itinerary,
            pk=self.kwargs["itinerary_id"],
            user=self.request.user,
        )


class ItineraryDayListCreate(_OwnedItineraryMixin, generics.ListCreateAPIView):
    serializer_class = ItineraryDaySerializer

    def get_queryset(self):
        return ItineraryDay.objects.filter(
            itinerary_id=self.kwargs["itinerary_id"],
            itinerary__user=self.request.user,
        ).prefetch_related("items__place")

    def perform_create(self, serializer):
        serializer.save(itinerary=self._itinerary())


class ItineraryDayDetail(_OwnedItineraryMixin, generics.RetrieveUpdateDestroyAPIView):
    serializer_class = ItineraryDaySerializer

    def get_queryset(self):
        return ItineraryDay.objects.filter(
            itinerary_id=self.kwargs["itinerary_id"],
            itinerary__user=self.request.user,
        )


class ItineraryItemListCreate(_OwnedItineraryMixin, generics.ListCreateAPIView):
    serializer_class = ItineraryItemSerializer

    def get_queryset(self):
        return ItineraryItem.objects.filter(
            day_id=self.kwargs["day_id"],
            day__itinerary_id=self.kwargs["itinerary_id"],
            day__itinerary__user=self.request.user,
        ).select_related("place")

    def perform_create(self, serializer):
        day = get_object_or_404(
            ItineraryDay,
            pk=self.kwargs["day_id"],
            itinerary_id=self.kwargs["itinerary_id"],
            itinerary__user=self.request.user,
        )
        serializer.save(day=day)


class ItineraryItemDetail(_OwnedItineraryMixin, generics.RetrieveUpdateDestroyAPIView):
    serializer_class = ItineraryItemSerializer

    def get_queryset(self):
        return ItineraryItem.objects.filter(
            day_id=self.kwargs["day_id"],
            day__itinerary_id=self.kwargs["itinerary_id"],
            day__itinerary__user=self.request.user,
        )

from django.db.models import Q
from rest_framework import generics, permissions

from .models import Place
from .serializers import PlaceSerializer


class PlaceListView(generics.ListAPIView):
    """Public catalogue. Optional filters: ?category=hotel  ?search=capital"""

    serializer_class = PlaceSerializer
    permission_classes = [permissions.AllowAny]
    pagination_class = None

    def get_queryset(self):
        qs = Place.objects.filter(is_published=True).order_by("title")
        category = self.request.query_params.get("category")
        if category:
            qs = qs.filter(category_id=category)
        search = self.request.query_params.get("search")
        if search:
            qs = qs.filter(
                Q(title__icontains=search)
                | Q(short_description__icontains=search)
                | Q(address__icontains=search)
            )
        return qs


class PlaceDetailView(generics.RetrieveAPIView):
    queryset = Place.objects.filter(is_published=True)
    serializer_class = PlaceSerializer
    permission_classes = [permissions.AllowAny]

from django.urls import path
from . import views

urlpatterns = [
    path("places/", views.PlaceListView.as_view(), name="place-list"),
    path("places/<uuid:pk>/", views.PlaceDetailView.as_view(), name="place-detail"),
]
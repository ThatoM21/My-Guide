from django.contrib import admin
from .models import Place


@admin.register(Place)
class PlaceAdmin(admin.ModelAdmin):
    list_display = ["id", "title", "latitude", "longitude"]
    search_fields = ["title"]
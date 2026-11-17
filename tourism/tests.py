from django.contrib.auth import get_user_model
from django.test import TestCase
from rest_framework.test import APIClient

from tourism.models import Place, PlaceCategory


def create_place(category, slug, title, published=True):
    """Insert a catalogue row without writing the generated search vector."""
    from django.db import connection

    with connection.cursor() as cursor:
        cursor.execute(
            """
            INSERT INTO places (
                slug, title, category_slug, short_description, address,
                city, latitude, longitude, is_published
            )
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
            RETURNING id
            """,
            [
                slug,
                title,
                category.pk,
                "Short note",
                "Pretoria",
                "Pretoria",
                -25.74,
                28.21,
                published,
            ],
        )
        place_id = cursor.fetchone()[0]
    return Place.objects.get(pk=place_id)


class PlaceCatalogueApiTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.category, _ = PlaceCategory.objects.get_or_create(
            slug="attraction", defaults={"label": "Attraction"}
        )
        self.place = create_place(self.category, "test-union", "Test Union")
        create_place(self.category, "test-hidden", "Test Hidden", published=False)

    def test_place_list_is_public_and_hides_unpublished(self):
        response = self.client.get("/api/tourism/places/")
        self.assertEqual(response.status_code, 200)
        titles = [row["title"] for row in response.data]
        self.assertIn("Test Union", titles)
        self.assertNotIn("Test Hidden", titles)
        row = next(item for item in response.data if item["title"] == "Test Union")
        self.assertEqual(row["category"], "attraction")
        self.assertIn("lat", row)
        self.assertIn("lng", row)

    def test_category_filter(self):
        hotel, _ = PlaceCategory.objects.get_or_create(
            slug="hotel", defaults={"label": "Hotel"}
        )
        create_place(hotel, "test-capital", "Test Capital")
        response = self.client.get("/api/tourism/places/", {"category": "hotel"})
        self.assertEqual(response.status_code, 200)
        titles = [row["title"] for row in response.data]
        self.assertIn("Test Capital", titles)
        self.assertNotIn("Test Union", titles)

    def test_place_detail(self):
        response = self.client.get(f"/api/tourism/places/{self.place.id}/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data["title"], "Test Union")
        self.assertEqual(response.data["description"], "Short note")

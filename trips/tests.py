from django.contrib.auth import get_user_model
from django.test import TestCase
from rest_framework.test import APIClient

from tourism.models import PlaceCategory
from tourism.tests import create_place


class TripsApiTests(TestCase):
    def setUp(self):
        user_model = get_user_model()
        self.owner = user_model.objects.create_user(username="owner", password="test-pass-123")
        self.other = user_model.objects.create_user(username="other", password="test-pass-123")
        category, _ = PlaceCategory.objects.get_or_create(
            slug="attraction", defaults={"label": "Attraction"}
        )
        self.place = create_place(category, "test-church", "Test Church")
        self.client = APIClient()
        self.client.force_authenticate(self.owner)

    def test_favorites_are_private_to_the_user(self):
        created = self.client.post("/api/trips/favorites/", {"place": str(self.place.id)}, format="json")
        self.assertEqual(created.status_code, 201, created.data)

        listed = self.client.get("/api/trips/favorites/")
        self.assertEqual(listed.status_code, 200)
        self.assertEqual(len(listed.data), 1)
        self.assertEqual(listed.data[0]["place_name"], "Test Church")

        other = APIClient()
        other.force_authenticate(self.other)
        self.assertEqual(other.get("/api/trips/favorites/").data, [])

        anonymous = APIClient()
        self.assertEqual(anonymous.get("/api/trips/favorites/").status_code, 401)

    def test_bucket_item_can_be_completed(self):
        created = self.client.post("/api/trips/bucket-list/", {"place": str(self.place.id)}, format="json")
        self.assertEqual(created.status_code, 201, created.data)
        item_id = created.data["id"]

        updated = self.client.patch(
            f"/api/trips/bucket-list/{item_id}/",
            {"is_completed": True},
            format="json",
        )
        self.assertEqual(updated.status_code, 200, updated.data)
        self.assertTrue(updated.data["is_completed"])

    def test_itinerary_day_and_stop_can_be_added(self):
        created = self.client.post("/api/trips/itineraries/", {"title": "My Pretoria trip"}, format="json")
        self.assertEqual(created.status_code, 201, created.data)
        itinerary_id = created.data["id"]

        day = self.client.post(
            f"/api/trips/itineraries/{itinerary_id}/days/",
            {"day_number": 1, "title": "Day 1", "notes": "Pretoria"},
            format="json",
        )
        self.assertEqual(day.status_code, 201, day.data)

        item = self.client.post(
            f"/api/trips/itineraries/{itinerary_id}/days/{day.data['id']}/items/",
            {"place": str(self.place.id)},
            format="json",
        )
        self.assertEqual(item.status_code, 201, item.data)
        self.assertEqual(item.data["place_name"], "Test Church")

        detail = self.client.get(f"/api/trips/itineraries/{itinerary_id}/")
        self.assertEqual(len(detail.data["days"]), 1)
        self.assertEqual(len(detail.data["days"][0]["items"]), 1)

    def test_visited_place_is_listed_for_the_owner(self):
        created = self.client.post("/api/trips/visited/", {"place": str(self.place.id)}, format="json")
        self.assertEqual(created.status_code, 201, created.data)
        listed = self.client.get("/api/trips/visited/")
        self.assertEqual(listed.data[0]["place_name"], "Test Church")

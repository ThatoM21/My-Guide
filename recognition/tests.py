from django.test import TestCase
from rest_framework.test import APIClient


class RecognitionApiTests(TestCase):
    def setUp(self):
        self.client = APIClient()

    def test_recognize_requires_an_image(self):
        response = self.client.post("/api/recognition/recognize/", {})
        self.assertEqual(response.status_code, 400)
        self.assertFalse(response.data["success"])

    def test_guide_rejects_an_unknown_landmark(self):
        response = self.client.post(
            "/api/recognition/guide/",
            {"landmark": "Unknown", "confidence": 0, "locations": []},
            format="json",
        )
        self.assertEqual(response.status_code, 400)
        self.assertFalse(response.data["success"])

    def test_chat_requires_a_message_or_intro(self):
        response = self.client.post(
            "/api/recognition/chat/",
            {"place": {"title": "Union Buildings"}},
            format="json",
        )
        self.assertEqual(response.status_code, 400)
        self.assertFalse(response.data["success"])

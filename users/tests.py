from django.contrib.auth import get_user_model
from django.test import TestCase
from rest_framework.test import APIClient


class AccountApiTests(TestCase):
    def test_register_stores_phone_and_profile_returns_it(self):
        client = APIClient()
        created = client.post(
            "/api/auth/register/",
            {
                "username": "visitor",
                "email": "visitor@example.invalid",
                "password": "test-pass-123",
                "first_name": "Ada",
                "last_name": "Lovelace",
                "phone_number": "+27123456789",
            },
            format="json",
        )
        self.assertEqual(created.status_code, 201, created.data)

        token = client.post(
            "/api/token/",
            {"username": "visitor", "password": "test-pass-123"},
            format="json",
        )
        self.assertEqual(token.status_code, 200, token.data)

        client.credentials(HTTP_AUTHORIZATION=f"Bearer {token.data['access']}")
        profile = client.get("/api/users/me/")
        self.assertEqual(profile.status_code, 200)
        self.assertEqual(profile.data["phone_number"], "+27123456789")
        self.assertEqual(profile.data["first_name"], "Ada")

        updated = client.patch(
            "/api/users/me/",
            {"first_name": "Grace", "phone_number": "+27987654321"},
            format="json",
        )
        self.assertEqual(updated.status_code, 200, updated.data)
        self.assertEqual(updated.data["first_name"], "Grace")
        self.assertEqual(updated.data["phone_number"], "+27987654321")

        user = get_user_model().objects.get(username="visitor")
        self.assertEqual(user.first_name, "Grace")


class PasswordResetFlowTests(TestCase):
    def setUp(self):
        get_user_model().objects.create_user(
            username="reset-user",
            email="reset-user@example.invalid",
            password="test-pass-123",
        )
        self.client = APIClient()

    def test_debug_response_opens_the_reset_screen_data(self):
        with self.settings(DEBUG=True):
            found = self.client.post(
                "/api/auth/forgot-password/",
                {"email": "reset-user@example.invalid"},
                format="json",
            )
        self.assertEqual(found.status_code, 200)
        self.assertTrue(found.data["uid"])
        self.assertTrue(found.data["token"])

        missing = self.client.post(
            "/api/auth/forgot-password/",
            {"email": "nobody@example.invalid"},
            format="json",
        )
        self.assertEqual(missing.status_code, 200)
        self.assertEqual(missing.data["message"], found.data["message"])
        self.assertNotIn("uid", missing.data)

    def test_token_is_hidden_when_debug_is_off(self):
        with self.settings(DEBUG=False):
            response = self.client.post(
                "/api/auth/forgot-password/",
                {"email": "reset-user@example.invalid"},
                format="json",
            )
        self.assertEqual(response.status_code, 200)
        self.assertNotIn("uid", response.data)
        self.assertNotIn("token", response.data)

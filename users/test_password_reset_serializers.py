from secrets import token_urlsafe
from urllib.parse import urlparse

from django.contrib.auth import get_user_model
from django.core import mail
from django.test import TestCase

from users.serializers import (
    PasswordResetConfirmSerializer,
    PasswordResetRequestSerializer,
)


class PasswordResetSerializerTests(TestCase):
    def setUp(self):
        self.old_password = "Old-" + token_urlsafe(16)
        user_model = get_user_model()
        self.user = user_model.objects.create_user(
            username="reset-serializer-test",
            email="reset-test@example.invalid",
            password=self.old_password,
        )

    def make_reset_link(self):
        serializer = PasswordResetRequestSerializer(
            data={"email": self.user.email}
        )
        self.assertTrue(serializer.is_valid(), serializer.errors)

        link = serializer.save()

        self.assertIn("/api/auth/reset-password/", link)
        return link

    def get_uid_and_token(self):
        path = urlparse(self.make_reset_link()).path.rstrip("/")
        parts = path.split("/")
        return parts[-2], parts[-1]

    def test_reset_request_generates_link_for_dummy_user(self):
        uid, token = self.get_uid_and_token()
        self.assertTrue(uid)
        self.assertTrue(token)

    def test_valid_reset_changes_password(self):
        uid, token = self.get_uid_and_token()
        new_password = "New-" + token_urlsafe(16)

        serializer = PasswordResetConfirmSerializer(
            data={
                "uid": uid,
                "token": token,
                "new_password": new_password,
            }
        )
        self.assertTrue(serializer.is_valid(), serializer.errors)

        updated_user = serializer.save()
        self.assertTrue(updated_user.check_password(new_password))
        self.assertFalse(updated_user.check_password(self.old_password))

    def test_invalid_token_is_rejected(self):
        uid, _ = self.get_uid_and_token()
        serializer = PasswordResetConfirmSerializer(
            data={
                "uid": uid,
                "token": "not-a-valid-token",
                "new_password": "New-" + token_urlsafe(16),
            }
        )
        self.assertFalse(serializer.is_valid())

    def test_unknown_email_is_accepted_but_sends_nothing(self):
        serializer = PasswordResetRequestSerializer(
            data={"email": "nobody@example.invalid"}
        )
        self.assertTrue(serializer.is_valid(), serializer.errors)
        self.assertIsNone(serializer.save())
        self.assertEqual(len(mail.outbox), 0)

    def test_known_email_sends_one_message(self):
        self.make_reset_link()
        self.assertEqual(len(mail.outbox), 1)

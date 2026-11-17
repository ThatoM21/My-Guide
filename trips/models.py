"""Draft Django models for MyGuide's user-owned PostgreSQL tables.

These models preserve the table names and keys from myguide_db.sql. They are a
draft for review; do not run migrations against myguide_db until the replacement
migration set has been written and tested on scratch databases.
"""

import uuid

from django.conf import settings
from django.db import models
from django.db.models import F, Q
from django.db.models.functions import Length, Now
models.TextField.register_lookup(Length)
from django.utils import timezone


def _uuid_db_default():
    """PostgreSQL-side UUID default matching gen_random_uuid()."""
    return models.Func(function="gen_random_uuid", output_field=models.UUIDField())


class _CurrentDate(models.Func):
    """PostgreSQL CURRENT_DATE expression for the visited_on DB default."""

    template = "CURRENT_DATE"
    arity = 0
    output_field = models.DateField()


class Favorite(models.Model):
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="favorites",
        db_index=False,
    )
    place = models.ForeignKey(
        "tourism.Place",
        on_delete=models.CASCADE,
        related_name="favorited_by",
        db_index=False,
    )
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())
    # The SQL table has no standalone id column.
    pk = models.CompositePrimaryKey("user_id", "place_id")

    class Meta:
        db_table = "favorites"
        ordering = ["-created_at"]
        indexes = [models.Index(fields=["place"], name="favorites_place_idx")]

    def __str__(self):
        return f"{self.place_id} (favorite)"


class VisitedPlace(models.Model):
    id = models.UUIDField(
        primary_key=True,
        default=uuid.uuid4,
        db_default=_uuid_db_default(),
        editable=False,
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="visited_places",
        db_index=False,
    )
    place = models.ForeignKey(
        "tourism.Place",
        on_delete=models.CASCADE,
        related_name="visits",
        db_index=False,
    )
    visited_on = models.DateField(
        default=timezone.localdate,
        db_default=_CurrentDate(),
    )
    visited_time = models.TimeField(null=True, blank=True)
    notes = models.TextField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())
    updated_at = models.DateTimeField(auto_now=True, db_default=Now())

    class Meta:
        db_table = "visited_places"
        ordering = ["-visited_on", "-created_at"]
        constraints = [
            models.UniqueConstraint(
                fields=["user", "place", "visited_on"],
                name="visited_places_unique_per_day",
            ),
            models.CheckConstraint(
                condition=Q(notes__isnull=True) | Q(notes__length__lte=1000),
                name="visited_places_notes_length",
            ),
        ]
        indexes = [
            models.Index(
                fields=["user", "-visited_on"], name="visited_places_user_date_idx"
            ),
            models.Index(fields=["place"], name="visited_places_place_idx"),
        ]

    def __str__(self):
        return f"{self.place_id} (visited)"


class BucketListItem(models.Model):
    id = models.UUIDField(
        primary_key=True,
        default=uuid.uuid4,
        db_default=_uuid_db_default(),
        editable=False,
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="bucket_list",
        db_index=False,
    )
    place = models.ForeignKey(
        "tourism.Place",
        on_delete=models.CASCADE,
        related_name="bucket_list_entries",
        db_index=False,
    )
    target_date = models.DateField(null=True, blank=True)
    notes = models.TextField(null=True, blank=True)
    is_completed = models.BooleanField(default=False, db_default=False)
    completed_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())
    updated_at = models.DateTimeField(auto_now=True, db_default=Now())

    class Meta:
        db_table = "bucket_list_items"
        ordering = ["-created_at"]
        constraints = [
            models.UniqueConstraint(
                fields=["user", "place"], name="bucket_list_unique_place"
            ),
            models.CheckConstraint(
                condition=Q(notes__isnull=True) | Q(notes__length__lte=1000),
                name="bucket_list_notes_length",
            ),
            models.CheckConstraint(
                condition=(
                    Q(is_completed=True, completed_at__isnull=False)
                    | Q(is_completed=False, completed_at__isnull=True)
                ),
                name="bucket_list_completion_state",
            ),
        ]
        indexes = [
            models.Index(
                fields=["user", "is_completed", "target_date"],
                name="bucket_list_user_idx",
            ),
            models.Index(fields=["place"], name="bucket_list_place_idx"),
        ]

    def __str__(self):
        return f"{self.place_id} in {self.user}'s bucket list"


class Itinerary(models.Model):
    id = models.UUIDField(
        primary_key=True,
        default=uuid.uuid4,
        db_default=_uuid_db_default(),
        editable=False,
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="itineraries",
        db_index=False,
    )
    title = models.TextField()
    description = models.TextField(null=True, blank=True)
    start_date = models.DateField(null=True, blank=True)
    end_date = models.DateField(null=True, blank=True)
    is_public = models.BooleanField(default=False, db_default=False)
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())
    updated_at = models.DateTimeField(auto_now=True, db_default=Now())

    class Meta:
        db_table = "itineraries"
        ordering = ["-created_at"]
        constraints = [
            models.CheckConstraint(
                condition=Q(title__regex=r"\S"),
                name="itineraries_title_not_blank",
            ),
            models.CheckConstraint(
                condition=(
                    Q(end_date__isnull=True)
                    | Q(start_date__isnull=True)
                    | Q(end_date__gte=F("start_date"))
                ),
                name="itineraries_date_order",
            ),
        ]
        indexes = [
            models.Index(
                fields=["user", "-created_at"], name="itineraries_user_created_idx"
            ),
            models.Index(
                fields=["-created_at"],
                condition=Q(is_public=True),
                name="itineraries_public_created_idx",
            ),
        ]

    def __str__(self):
        return self.title


class ItineraryDay(models.Model):
    id = models.UUIDField(
        primary_key=True,
        default=uuid.uuid4,
        db_default=_uuid_db_default(),
        editable=False,
    )
    itinerary = models.ForeignKey(
        Itinerary,
        on_delete=models.CASCADE,
        related_name="days",
        db_index=False,
    )
    day_number = models.SmallIntegerField()
    title = models.TextField(null=True, blank=True)
    planned_date = models.DateField(null=True, blank=True)
    notes = models.TextField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())
    updated_at = models.DateTimeField(auto_now=True, db_default=Now())

    class Meta:
        db_table = "itinerary_days"
        ordering = ["day_number"]
        constraints = [
            models.CheckConstraint(
                condition=Q(day_number__gt=0),
                name="itinerary_days_number_positive",
            ),
            models.UniqueConstraint(
                fields=["itinerary", "day_number"],
                name="itinerary_days_unique_number",
            ),
        ]

    def __str__(self):
        return f"{self.itinerary_id}: day {self.day_number}"


class ItineraryItem(models.Model):
    id = models.UUIDField(
        primary_key=True,
        default=uuid.uuid4,
        db_default=_uuid_db_default(),
        editable=False,
    )
    day = models.ForeignKey(
        ItineraryDay,
        db_column="day_id",
        on_delete=models.CASCADE,
        related_name="items",
        db_index=False,
    )
    place = models.ForeignKey(
        "tourism.Place",
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="itinerary_items",
        db_index=False,
    )
    custom_place_name = models.TextField(null=True, blank=True)
    activity = models.TextField(null=True, blank=True)
    visit_time = models.TimeField(null=True, blank=True)
    sort_order = models.SmallIntegerField(default=0, db_default=0)
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())
    updated_at = models.DateTimeField(auto_now=True, db_default=Now())

    class Meta:
        db_table = "itinerary_items"
        ordering = ["day_id", "sort_order", "visit_time"]
        constraints = [
            models.CheckConstraint(
                condition=(
                    Q(place__isnull=False)
                    | (
                        Q(custom_place_name__isnull=False)
                        & Q(custom_place_name__regex=r"\S")
                    )
                ),
                name="itinerary_items_has_target",
            )
        ]
        indexes = [
            models.Index(
                fields=["day", "sort_order", "visit_time"],
                name="itinerary_items_day_sort_idx",
            ),
            models.Index(fields=["place"], name="itinerary_items_place_idx"),
        ]

    def __str__(self):
        return self.custom_place_name or str(self.place_id)


class Notification(models.Model):
    TYPE_CHOICES = [
        ("system", "System"),
        ("reminder", "Reminder"),
        ("favorite", "Favorite"),
        ("review", "Review"),
        ("safety", "Safety"),
    ]

    id = models.UUIDField(
        primary_key=True,
        default=uuid.uuid4,
        db_default=_uuid_db_default(),
        editable=False,
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="notifications",
        db_index=False,
    )
    type = models.TextField(default="system", db_default="system", choices=TYPE_CHOICES)
    title = models.TextField()
    body = models.TextField(null=True, blank=True)
    payload = models.JSONField(default=dict, db_default="{}")
    place = models.ForeignKey(
        "tourism.Place",
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="notifications",
        db_index=False,
    )
    read_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())

    class Meta:
        db_table = "notifications"
        ordering = ["-created_at"]
        constraints = [
            models.CheckConstraint(
                condition=Q(type__in=["system", "reminder", "favorite", "review", "safety"]),
                name="notifications_type_valid",
            ),
            models.CheckConstraint(
                condition=Q(title__regex=r"\S"),
                name="notifications_title_not_blank",
            ),
        ]
        indexes = [
            models.Index(
                fields=["user", "-created_at"], name="notifications_user_created_idx"
            ),
            models.Index(
                fields=["user"],
                condition=Q(read_at__isnull=True),
                name="notifications_unread_idx",
            ),
        ]

    def __str__(self):
        return self.title


class SafetyAlert(models.Model):
    SEVERITY_CHOICES = [
        ("info", "Info"),
        ("caution", "Caution"),
        ("danger", "Danger"),
    ]

    id = models.UUIDField(
        primary_key=True,
        default=uuid.uuid4,
        db_default=_uuid_db_default(),
        editable=False,
    )
    title = models.TextField()
    body = models.TextField()
    severity = models.TextField(default="info", db_default="info", choices=SEVERITY_CHOICES)
    area = models.TextField(null=True, blank=True)
    latitude = models.FloatField(null=True, blank=True)
    longitude = models.FloatField(null=True, blank=True)
    starts_at = models.DateTimeField(null=True, blank=True)
    ends_at = models.DateTimeField(null=True, blank=True)
    is_active = models.BooleanField(default=True, db_default=True)
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        db_column="created_by",
        on_delete=models.SET_NULL,
        related_name="safety_alerts_created",
        db_index=False,
    )
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())
    updated_at = models.DateTimeField(auto_now=True, db_default=Now())

    class Meta:
        db_table = "safety_alerts"
        ordering = ["-created_at"]
        constraints = [
            models.CheckConstraint(
                condition=Q(severity__in=["info", "caution", "danger"]),
                name="safety_alerts_severity_valid",
            ),
            models.CheckConstraint(
                condition=Q(latitude__isnull=True)
                | Q(latitude__gte=-90, latitude__lte=90),
                name="safety_alerts_latitude_range",
            ),
            models.CheckConstraint(
                condition=Q(longitude__isnull=True)
                | Q(longitude__gte=-180, longitude__lte=180),
                name="safety_alerts_longitude_range",
            ),
            models.CheckConstraint(
                condition=Q(ends_at__isnull=True)
                | Q(starts_at__isnull=True)
                | Q(ends_at__gt=F("starts_at")),
                name="safety_alerts_window",
            ),
            models.CheckConstraint(
                condition=Q(title__regex=r"\S"),
                name="safety_alerts_title_not_blank",
            ),
        ]
        indexes = [
            models.Index(
                fields=["-created_at"],
                condition=Q(is_active=True),
                name="safety_active_created_idx",
            )
        ]

    def __str__(self):
        return self.title

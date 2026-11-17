"""Draft Django models for the MyGuide PostgreSQL catalogue schema.

These models describe the SQL contract in myguide_db.sql. They are a draft for
review; do not run migrations against myguide_db until the replacement migration
set has been written and tested on scratch databases.
"""

import uuid
from decimal import Decimal

from django.conf import settings
from django.contrib.postgres.indexes import GinIndex
from django.contrib.postgres.search import SearchVectorField
from django.db import models
from django.db.models import Q
from django.db.models.functions import Length, Now
models.TextField.register_lookup(Length)


def _uuid_db_default():
    """PostgreSQL-side UUID default matching gen_random_uuid()."""
    return models.Func(function="gen_random_uuid", output_field=models.UUIDField())


class PlaceCategory(models.Model):
    slug = models.TextField(primary_key=True)
    label = models.TextField()
    icon = models.TextField(null=True, blank=True)
    sort_order = models.SmallIntegerField(default=0, db_default=0)
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())

    class Meta:
        db_table = "place_categories"
        ordering = ["sort_order", "label"]
        constraints = [
            models.CheckConstraint(
                condition=Q(slug__regex=r"^[a-z0-9]+(-[a-z0-9]+)*$"),
                name="place_categories_slug_format",
            ),
            models.CheckConstraint(
                condition=Q(label__regex=r"\S"),
                name="place_categories_label_not_blank",
            ),
        ]

    def __str__(self):
        return self.label


class Place(models.Model):
    id = models.UUIDField(
        primary_key=True,
        default=uuid.uuid4,
        db_default=_uuid_db_default(),
        editable=False,
    )
    slug = models.TextField(unique=True)
    title = models.TextField()
    category = models.ForeignKey(
        PlaceCategory,
        to_field="slug",
        db_column="category_slug",
        related_name="places",
        on_delete=models.PROTECT,
        db_index=False,
    )
    short_description = models.TextField(default="", db_default="")
    description = models.TextField(null=True, blank=True)
    address = models.TextField()
    city = models.TextField(default="Pretoria", db_default="Pretoria")
    latitude = models.FloatField()
    longitude = models.FloatField()
    distance_from_cbd_km = models.DecimalField(
        max_digits=6, decimal_places=2, null=True, blank=True
    )
    opening_hours = models.TextField(null=True, blank=True)
    is_open_24_hours = models.BooleanField(default=False, db_default=False)
    price_level = models.SmallIntegerField(null=True, blank=True)
    cuisine = models.TextField(null=True, blank=True)
    phone = models.TextField(null=True, blank=True)
    website_url = models.TextField(null=True, blank=True)
    booking_url = models.TextField(null=True, blank=True)
    hero_image_url = models.TextField(null=True, blank=True)
    rating = models.DecimalField(
        max_digits=2,
        decimal_places=1,
        default=Decimal("0.0"),
        db_default=Decimal("0.0"),
    )
    review_count = models.IntegerField(default=0, db_default=0)
    is_published = models.BooleanField(default=True, db_default=True)
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        db_column="created_by",
        related_name="places_created",
        on_delete=models.SET_NULL,
        db_index=False,
    )
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())
    updated_at = models.DateTimeField(auto_now=True, db_default=Now())
    # The SQL migration must create this as a GENERATED STORED tsvector column.
    # SearchVectorField records its Django state/type but does not by itself
    # reproduce the exact generated expression in the supplied SQL.
    search_vector = SearchVectorField(editable=False)

    class Meta:
        db_table = "places"
        ordering = ["title"]
        constraints = [
            models.CheckConstraint(
                condition=Q(slug__regex=r"^[a-z0-9]+(-[a-z0-9]+)*$"),
                name="places_slug_format",
            ),
            models.CheckConstraint(
                condition=Q(title__regex=r"\S"),
                name="places_title_not_blank",
            ),
            models.CheckConstraint(
                condition=Q(latitude__gte=-90, latitude__lte=90),
                name="places_latitude_range",
            ),
            models.CheckConstraint(
                condition=Q(longitude__gte=-180, longitude__lte=180),
                name="places_longitude_range",
            ),
            models.CheckConstraint(
                condition=Q(distance_from_cbd_km__isnull=True)
                | Q(distance_from_cbd_km__gte=0),
                name="places_distance_nonnegative",
            ),
            models.CheckConstraint(
                condition=Q(rating__gte=0, rating__lte=5),
                name="places_rating_range",
            ),
            models.CheckConstraint(
                condition=Q(review_count__gte=0),
                name="places_review_count_nonnegative",
            ),
            models.CheckConstraint(
                condition=Q(price_level__isnull=True)
                | Q(price_level__gte=1, price_level__lte=4),
                name="places_price_level_range",
            ),
            models.CheckConstraint(
                condition=Q(website_url__isnull=True)
                | Q(website_url__iregex=r"^https?://"),
                name="places_website_url_format",
            ),
            models.CheckConstraint(
                condition=Q(booking_url__isnull=True)
                | Q(booking_url__iregex=r"^https?://"),
                name="places_booking_url_format",
            ),
        ]
        indexes = [
            GinIndex(fields=["search_vector"], name="places_search_vector_idx"),
            models.Index(
                fields=["category", "-rating", "title"],
                condition=Q(is_published=True),
                name="places_category_published_idx",
            ),
            models.Index(
                fields=["-rating", "title"],
                condition=Q(is_published=True),
                name="places_rating_idx",
            ),
            models.Index(
                fields=["latitude", "longitude"],
                condition=Q(is_published=True),
                name="places_coordinates_idx",
            ),
        ]

    def __str__(self):
        return self.title


class PlaceImage(models.Model):
    id = models.UUIDField(
        primary_key=True,
        default=uuid.uuid4,
        db_default=_uuid_db_default(),
        editable=False,
    )
    place = models.ForeignKey(
        Place,
        on_delete=models.CASCADE,
        related_name="images",
        db_index=False,
    )
    image_url = models.TextField()
    alt_text = models.TextField(null=True, blank=True)
    width = models.IntegerField(null=True, blank=True)
    height = models.IntegerField(null=True, blank=True)
    sort_order = models.SmallIntegerField(default=0, db_default=0)
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())

    class Meta:
        db_table = "place_images"
        constraints = [
            models.UniqueConstraint(
                fields=["place", "image_url"], name="place_images_unique_url"
            ),
            models.CheckConstraint(
                condition=Q(width__isnull=True) | Q(width__gt=0),
                name="place_images_width_positive",
            ),
            models.CheckConstraint(
                condition=Q(height__isnull=True) | Q(height__gt=0),
                name="place_images_height_positive",
            ),
        ]
        indexes = [
            models.Index(
                fields=["place", "sort_order"], name="place_images_place_sort_idx"
            )
        ]

    def __str__(self):
        return f"Image for {self.place_id}"


class Review(models.Model):
    id = models.UUIDField(
        primary_key=True,
        default=uuid.uuid4,
        db_default=_uuid_db_default(),
        editable=False,
    )
    place = models.ForeignKey(
        Place,
        on_delete=models.CASCADE,
        related_name="reviews",
        db_index=False,
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="place_reviews",
        db_index=False,
    )
    rating = models.SmallIntegerField()
    comment = models.TextField(null=True, blank=True)
    is_visible = models.BooleanField(default=True, db_default=True)
    created_at = models.DateTimeField(auto_now_add=True, db_default=Now())
    updated_at = models.DateTimeField(auto_now=True, db_default=Now())

    class Meta:
        db_table = "reviews"
        constraints = [
            models.UniqueConstraint(
                fields=["place", "user"], name="reviews_unique_user_place"
            ),
            models.CheckConstraint(
                condition=Q(rating__gte=1, rating__lte=5),
                name="reviews_rating_range",
            ),
            models.CheckConstraint(
                condition=Q(comment__isnull=True) | Q(comment__length__lte=2000),
                name="reviews_comment_length",
            ),
        ]
        indexes = [
            models.Index(
                fields=["place", "-created_at"],
                condition=Q(is_visible=True),
                name="reviews_place_vis_created_idx",
            ),
            models.Index(
                fields=["user", "-created_at"], name="reviews_user_created_idx"
            ),
        ]

    def __str__(self):
        return f"{self.rating}/5 for {self.place_id}"

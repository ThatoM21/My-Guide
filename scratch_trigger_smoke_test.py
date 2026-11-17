"""Rollback-only PostgreSQL trigger smoke test for the MyGuide scratch DB.

Copy this file into C:\\MyGuideAuthApi and run from that project root:
    python manage.py shell -c "exec(open('scratch_trigger_smoke_test.py', encoding='utf-8').read())"

Every test write is inside one transaction that is explicitly rolled back.
"""

from django.conf import settings
from django.contrib.auth import get_user_model
from django.db import connection, transaction

from tourism.models import Place, Review
from trips.models import BucketListItem

EXPECTED_DATABASE = "myguide_migration_scratch_20261109_131110"
actual_database = str(settings.DATABASES["default"]["NAME"])
if actual_database != EXPECTED_DATABASE:
    raise SystemExit(
        "Refusing to run: expected the scratch database "
        f"{EXPECTED_DATABASE!r}, but settings point to {actual_database!r}."
    )
if connection.vendor != "postgresql":
    raise SystemExit("Refusing to run: this smoke test requires PostgreSQL.")

User = get_user_model()
user = User.objects.order_by("pk").first()
if user is None:
    raise SystemExit("No user exists in scratch; no trigger tests were run.")

review_place = None
bucket_place = None
for candidate in Place.objects.order_by("id"):
    if review_place is None and not Review.objects.filter(place_id=candidate.pk).exists():
        review_place = candidate
    if bucket_place is None and not BucketListItem.objects.filter(
        user_id=user.pk, place_id=candidate.pk
    ).exists():
        bucket_place = candidate
    if review_place is not None and bucket_place is not None:
        break

if review_place is None:
    raise SystemExit("No place without an existing review was found; no writes made.")
if bucket_place is None:
    raise SystemExit("No unused place for a bucket-list test was found; no writes made.")

with transaction.atomic():
    # Verify that PostgreSQL installed search_vector as a stored generated column.
    with connection.cursor() as cursor:
        cursor.execute(
            """
            SELECT attgenerated::text
            FROM pg_attribute
            WHERE attrelid = 'public.places'::regclass
              AND attname = 'search_vector'
              AND NOT attisdropped
            """
        )
        generated_flag = cursor.fetchone()
    if generated_flag is None or generated_flag[0] != "s":
        raise AssertionError("places.search_vector is not a stored generated column.")

    # Change a title temporarily and confirm the stored search vector follows it.
    token = "zqmyguideprobe"
    with connection.cursor() as cursor:
        cursor.execute(
            "SELECT title FROM public.places WHERE id = %s",
            [review_place.pk],
        )
        original_title = cursor.fetchone()[0]
        cursor.execute(
            "UPDATE public.places SET title = %s WHERE id = %s",
            [f"{original_title} {token}", review_place.pk],
        )
        cursor.execute(
            """
            SELECT search_vector @@ plainto_tsquery('english', %s)
            FROM public.places WHERE id = %s
            """,
            [token, review_place.pk],
        )
        search_matches = cursor.fetchone()[0]
    if not search_matches:
        raise AssertionError("Updating places.title did not refresh search_vector.")

    # A visible review should update the cached rating and count.
    review = Review.objects.create(
        place=review_place,
        user=user,
        rating=4,
        comment="Temporary trigger smoke test",
        is_visible=True,
    )
    review_place.refresh_from_db(fields=["rating", "review_count"])
    if review_place.review_count != 1 or str(review_place.rating) != "4.0":
        raise AssertionError(
            "Review insert trigger failed: expected rating 4.0 and review_count 1, "
            f"got rating {review_place.rating} and review_count {review_place.review_count}."
        )

    # Hiding the review should recalculate the cache to zero.
    review.is_visible = False
    review.save(update_fields=["is_visible"])
    review_place.refresh_from_db(fields=["rating", "review_count"])
    if review_place.review_count != 0 or str(review_place.rating) != "0.0":
        raise AssertionError(
            "Review visibility trigger failed: expected rating 0.0 and count 0, "
            f"got rating {review_place.rating} and count {review_place.review_count}."
        )

    # Completion should set completed_at; clearing completion should clear it.
    bucket_item = BucketListItem.objects.create(
        user=user,
        place=bucket_place,
        is_completed=True,
    )
    bucket_item.refresh_from_db(fields=["is_completed", "completed_at"])
    if not bucket_item.is_completed or bucket_item.completed_at is None:
        raise AssertionError("Bucket-list trigger did not set completed_at.")

    bucket_item.is_completed = False
    bucket_item.save(update_fields=["is_completed"])
    bucket_item.refresh_from_db(fields=["is_completed", "completed_at"])
    if bucket_item.is_completed or bucket_item.completed_at is not None:
        raise AssertionError("Bucket-list trigger did not clear completed_at.")

    print("PASS: search_vector generation and refresh")
    print("PASS: visible-review rating/count trigger")
    print("PASS: bucket-list completion timestamp trigger")
    transaction.set_rollback(True)

print("All trigger checks passed; all test writes were rolled back.")

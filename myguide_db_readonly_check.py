"""Read-only smoke test of the live local myguide_db using Django's ORM.

Copy to the project root and run:
    python manage.py shell -c "exec(open('myguide_db_readonly_check.py', encoding='utf-8').read())"

The script refuses to run unless settings NAME and PostgreSQL current_database()
are both exactly `myguide_db`. It sets the transaction read-only before queries.
"""

from django.conf import settings
from django.db import connection, transaction

EXPECTED_DATABASE = "myguide_db"
configured_name = str(settings.DATABASES["default"]["NAME"])
if configured_name != EXPECTED_DATABASE:
    raise SystemExit(
        "Refusing to run: settings point to "
        f"{configured_name!r}, not {EXPECTED_DATABASE!r}."
    )
if connection.vendor != "postgresql":
    raise SystemExit("Refusing to run: this check requires PostgreSQL.")

from tourism.models import Place, PlaceCategory, PlaceImage, Review
from trips.models import (
    BucketListItem,
    Favorite,
    Itinerary,
    ItineraryDay,
    ItineraryItem,
    Notification,
    SafetyAlert,
    VisitedPlace,
)

models_to_check = [
    PlaceCategory,
    Place,
    PlaceImage,
    Review,
    Favorite,
    VisitedPlace,
    BucketListItem,
    Itinerary,
    ItineraryDay,
    ItineraryItem,
    Notification,
    SafetyAlert,
]

with transaction.atomic():
    with connection.cursor() as cursor:
        # Must be the first query in this transaction; guards against writes.
        cursor.execute("SET TRANSACTION READ ONLY")
        cursor.execute("SELECT current_database()")
        actual_name = cursor.fetchone()[0]
    if actual_name != EXPECTED_DATABASE:
        raise SystemExit(
            f"Refusing to continue: PostgreSQL connected to {actual_name!r}."
        )

    print("Connected database:", actual_name)
    for model in models_to_check:
        has_rows = model.objects.first() is not None
        print(model._meta.db_table, "OK" if has_rows else "OK (empty)")

    print(
        "Catalogue counts:",
        "categories=", PlaceCategory.objects.count(),
        "places=", Place.objects.count(),
        "images=", PlaceImage.objects.count(),
    )
    # End this read-only transaction without committing anything.
    transaction.set_rollback(True)

print("Read-only model/database check completed; no data was changed.")

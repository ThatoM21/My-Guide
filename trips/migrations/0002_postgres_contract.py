"""PostgreSQL-only contract operations for MyGuide (draft; scratch testing only).

The replacement initial migrations create the Django model state. This migration
aligns PostgreSQL-specific generated columns, referential actions, and triggers.
"""

from django.db import migrations


NORMALIZE_FOREIGN_KEYS_SQL = r"""
DO $myguide$
DECLARE
    fk RECORD;
    existing_fk RECORD;
    source_attnum SMALLINT;
    target_attnum SMALLINT;
    has_expected_action BOOLEAN;
    constraint_name TEXT;
BEGIN
    FOR fk IN
        SELECT * FROM (VALUES
            ('places', 'category_slug', 'place_categories', 'slug', 'r', 'c', 'RESTRICT', 'CASCADE'),
            ('places', 'created_by', 'users_customuser', 'id', 'n', 'a', 'SET NULL', 'NO ACTION'),
            ('place_images', 'place_id', 'places', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('favorites', 'user_id', 'users_customuser', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('favorites', 'place_id', 'places', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('visited_places', 'user_id', 'users_customuser', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('visited_places', 'place_id', 'places', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('bucket_list_items', 'user_id', 'users_customuser', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('bucket_list_items', 'place_id', 'places', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('itineraries', 'user_id', 'users_customuser', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('itinerary_days', 'itinerary_id', 'itineraries', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('itinerary_items', 'day_id', 'itinerary_days', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('itinerary_items', 'place_id', 'places', 'id', 'n', 'a', 'SET NULL', 'NO ACTION'),
            ('reviews', 'place_id', 'places', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('reviews', 'user_id', 'users_customuser', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('notifications', 'user_id', 'users_customuser', 'id', 'c', 'a', 'CASCADE', 'NO ACTION'),
            ('notifications', 'place_id', 'places', 'id', 'n', 'a', 'SET NULL', 'NO ACTION'),
            ('safety_alerts', 'created_by', 'users_customuser', 'id', 'n', 'a', 'SET NULL', 'NO ACTION')
        ) AS expected(
            table_name, column_name, ref_table, ref_column,
            delete_code, update_code, delete_action, update_action
        )
    LOOP
        SELECT attnum INTO source_attnum
        FROM pg_attribute
        WHERE attrelid = to_regclass(format('public.%I', fk.table_name))
          AND attname = fk.column_name
          AND NOT attisdropped;

        SELECT attnum INTO target_attnum
        FROM pg_attribute
        WHERE attrelid = to_regclass(format('public.%I', fk.ref_table))
          AND attname = fk.ref_column
          AND NOT attisdropped;

        IF source_attnum IS NULL OR target_attnum IS NULL THEN
            RAISE EXCEPTION 'Expected MyGuide FK column missing: %.% -> %.%',
                fk.table_name, fk.column_name, fk.ref_table, fk.ref_column;
        END IF;

        has_expected_action := FALSE;
        constraint_name := NULL;

        FOR existing_fk IN
            SELECT conname, confdeltype::text AS delete_code, confupdtype::text AS update_code
            FROM pg_constraint
            WHERE contype = 'f'
              AND conrelid = to_regclass(format('public.%I', fk.table_name))
              AND confrelid = to_regclass(format('public.%I', fk.ref_table))
              AND conkey = ARRAY[source_attnum]::SMALLINT[]
              AND confkey = ARRAY[target_attnum]::SMALLINT[]
        LOOP
            IF existing_fk.delete_code = fk.delete_code
               AND existing_fk.update_code = fk.update_code THEN
                has_expected_action := TRUE;
            ELSE
                constraint_name := existing_fk.conname;
                EXECUTE format(
                    'ALTER TABLE public.%I DROP CONSTRAINT %I',
                    fk.table_name, existing_fk.conname
                );
            END IF;
        END LOOP;

        IF NOT has_expected_action THEN
            IF constraint_name IS NULL THEN
                constraint_name := format('myguide_%s_%s_fk', fk.table_name, fk.column_name);
            END IF;
            EXECUTE format(
                'ALTER TABLE public.%I ADD CONSTRAINT %I FOREIGN KEY (%I) REFERENCES public.%I (%I) ON DELETE %s ON UPDATE %s',
                fk.table_name, constraint_name, fk.column_name,
                fk.ref_table, fk.ref_column, fk.delete_action, fk.update_action
            );
        END IF;
    END LOOP;
END
$myguide$;
"""

GENERATED_SEARCH_VECTOR_SQL = r"""
DO $myguide$
DECLARE
    generated_flag TEXT;
BEGIN
    SELECT attgenerated::text INTO generated_flag
    FROM pg_attribute
    WHERE attrelid = 'public.places'::regclass
      AND attname = 'search_vector'
      AND NOT attisdropped;

    IF generated_flag IS NULL THEN
        RAISE EXCEPTION 'Expected places.search_vector column is missing';
    ELSIF generated_flag <> 's' THEN
        DROP INDEX IF EXISTS public.places_search_vector_idx;
        ALTER TABLE public.places DROP COLUMN search_vector;
        ALTER TABLE public.places
            ADD COLUMN search_vector tsvector GENERATED ALWAYS AS (
                setweight(to_tsvector('english', coalesce(title, '')), 'A') ||
                setweight(to_tsvector('english', coalesce(cuisine, '')), 'B') ||
                setweight(to_tsvector('english', coalesce(address, '')), 'B') ||
                setweight(to_tsvector('english', coalesce(short_description, '')), 'C')
            ) STORED;
    END IF;
END
$myguide$;
"""

CREATE_SEARCH_VECTOR_INDEX_SQL = r"""
CREATE INDEX IF NOT EXISTS places_search_vector_idx
    ON public.places USING gin (search_vector);
"""

NORMALIZE_LONG_INDEX_NAMES_SQL = r"""
DO $myguide$
BEGIN
    IF to_regclass('public.reviews_place_visible_created_idx') IS NOT NULL
       AND to_regclass('public.reviews_place_vis_created_idx') IS NULL THEN
        ALTER INDEX public.reviews_place_visible_created_idx
            RENAME TO reviews_place_vis_created_idx;
    END IF;

    IF to_regclass('public.safety_alerts_active_created_idx') IS NOT NULL
       AND to_regclass('public.safety_active_created_idx') IS NULL THEN
        ALTER INDEX public.safety_alerts_active_created_idx
            RENAME TO safety_active_created_idx;
    END IF;
END
$myguide$;
"""

REFRESH_PLACE_RATING_SQL = r"""
CREATE OR REPLACE FUNCTION public.refresh_place_rating()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
DECLARE
    v_old_place_id uuid;
    v_new_place_id uuid;
    v_place_id uuid;
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        v_old_place_id := OLD.place_id;
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        v_new_place_id := NEW.place_id;
    END IF;

    FOR v_place_id IN
        SELECT DISTINCT x.place_id
        FROM (
            SELECT v_old_place_id AS place_id
            UNION ALL
            SELECT v_new_place_id AS place_id
        ) AS x
        WHERE x.place_id IS NOT NULL
    LOOP
        UPDATE public.places p
        SET rating = COALESCE(
                (SELECT round(avg(r.rating)::numeric, 1)
                 FROM public.reviews r
                 WHERE r.place_id = v_place_id AND r.is_visible),
                0.0
            ),
            review_count = (
                SELECT count(*)::integer
                FROM public.reviews r
                WHERE r.place_id = v_place_id AND r.is_visible
            ),
            updated_at = now()
        WHERE p.id = v_place_id;
    END LOOP;

    RETURN NULL;
END;
$function$;
"""

DROP_REVIEW_TRIGGER_SQL = "DROP TRIGGER IF EXISTS reviews_refresh_place_rating ON public.reviews;"

CREATE_REVIEW_TRIGGER_SQL = """
CREATE TRIGGER reviews_refresh_place_rating
AFTER INSERT OR UPDATE OR DELETE ON public.reviews
FOR EACH ROW EXECUTE FUNCTION public.refresh_place_rating();
"""

BUCKET_TIMESTAMP_SQL = r"""
CREATE OR REPLACE FUNCTION public.set_bucket_completion_timestamp()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
BEGIN
    IF NEW.is_completed THEN
        NEW.completed_at := COALESCE(NEW.completed_at, now());
    ELSE
        NEW.completed_at := NULL;
    END IF;
    NEW.updated_at := now();
    RETURN NEW;
END;
$function$;
"""

DROP_BUCKET_TRIGGER_SQL = """
DROP TRIGGER IF EXISTS bucket_list_set_completion_timestamp
    ON public.bucket_list_items;
"""

CREATE_BUCKET_TRIGGER_SQL = """
CREATE TRIGGER bucket_list_set_completion_timestamp
BEFORE INSERT OR UPDATE ON public.bucket_list_items
FOR EACH ROW EXECUTE FUNCTION public.set_bucket_completion_timestamp();
"""


class Migration(migrations.Migration):
    dependencies = [
        ("tourism", "0001_squashed_0003_place_more_info"),
        ("trips", "0001_squashed_0001_initial"),
    ]

    operations = [
        migrations.RunSQL(NORMALIZE_FOREIGN_KEYS_SQL),
        migrations.RunSQL(GENERATED_SEARCH_VECTOR_SQL),
        migrations.RunSQL(CREATE_SEARCH_VECTOR_INDEX_SQL),
        migrations.RunSQL(NORMALIZE_LONG_INDEX_NAMES_SQL),
        migrations.RunSQL(REFRESH_PLACE_RATING_SQL),
        migrations.RunSQL(DROP_REVIEW_TRIGGER_SQL),
        migrations.RunSQL(CREATE_REVIEW_TRIGGER_SQL),
        migrations.RunSQL(BUCKET_TIMESTAMP_SQL),
        migrations.RunSQL(DROP_BUCKET_TRIGGER_SQL),
        migrations.RunSQL(CREATE_BUCKET_TRIGGER_SQL),
    ]

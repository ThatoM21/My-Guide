-- =============================================================================
-- MyGuide - local PostgreSQL schema for pgAdmin
-- =============================================================================
-- Purpose:
--   Create the MyGuide catalogue and user-owned data tables in plain PostgreSQL.
--   The catalogue seed is based on the Flutter data files and the Supabase seed.
--
-- SQL-FIRST SETUP (for a BRAND-NEW DISPOSABLE PostgreSQL database only):
--   1. Never use the primary `myguide_db` or an already-populated scratch DB.
--      Create a separate empty test DB and point local Django settings to it.
--   2. This project uses Django's users.CustomUser (BigAutoField). Run only
--      `python manage.py migrate users` first; do NOT run full `migrate` here,
--      because that would also create the tourism/trips tables below.
--   3. Connect pgAdmin's Query Tool to that disposable DB and run this script once.
--   4. Then run `python manage.py migrate --fake-initial` to adopt the tables
--      and apply the Django PostgreSQL-contract and seed migrations.
--
-- ALTERNATIVE DJANGO-FIRST SETUP:
--   On a separate empty DB, run `python manage.py migrate` and do NOT run this
--   SQL file. These are alternative setup paths, not consecutive scripts.
--
-- This script deliberately does NOT create users/auth tables. User IDs in its
-- foreign keys reference public.users_customuser(id).

-- Image columns contain paths/URLs only

--
-- CURRENT DJANGO RECONCILIATION:
--   The matching tourism/trips models and replacement migrations use these
--   explicit table names. Follow exactly one setup path above. For SQL-first
--   setup, finish with `migrate --fake-initial`; do not run a plain full
--   `migrate` before this script, because that creates the same app tables.
--
-- PostgreSQL 13+ is assumed (gen_random_uuid() 
-- =============================================================================

BEGIN;

DO $$
BEGIN
    IF to_regclass('public.users_customuser') IS NULL THEN
        RAISE EXCEPTION
          'Required table public.users_customuser was not found. On a new SQL-first disposable DB, run: python manage.py migrate users';
    END IF;
END;
$$;

-- -----------------------------------------------------------------------------
-- 1. Public catalogue
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.place_categories (
    slug        text PRIMARY KEY,
    label       text NOT NULL,
    icon        text,
    sort_order  smallint NOT NULL DEFAULT 0,
    created_at  timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT place_categories_slug_format
        CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    CONSTRAINT place_categories_label_not_blank
        CHECK (length(trim(label)) > 0)
);

CREATE TABLE IF NOT EXISTS public.places (
    id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    slug                  text NOT NULL UNIQUE,
    title                 text NOT NULL,
    category_slug         text NOT NULL
                              REFERENCES public.place_categories(slug)
                              ON UPDATE CASCADE ON DELETE RESTRICT,
    short_description     text NOT NULL DEFAULT '',
    description           text,
    address               text NOT NULL,
    city                  text NOT NULL DEFAULT 'Pretoria',
    latitude              double precision NOT NULL,
    longitude             double precision NOT NULL,
    distance_from_cbd_km  numeric(6,2),
    opening_hours         text,
    is_open_24_hours      boolean NOT NULL DEFAULT false,
    price_level           smallint,
    cuisine               text,
    phone                 text,
    website_url           text,
    booking_url           text,
    hero_image_url        text,
    -- Seeded values represent the current curated Flutter display ratings.
    -- Once user reviews are added, this cache is recalculated by a DB trigger.
    rating                numeric(2,1) NOT NULL DEFAULT 0.0,
    review_count          integer NOT NULL DEFAULT 0,
    is_published          boolean NOT NULL DEFAULT true,
    created_by            bigint
                              REFERENCES public.users_customuser(id)
                              ON DELETE SET NULL,
    created_at            timestamptz NOT NULL DEFAULT now(),
    updated_at            timestamptz NOT NULL DEFAULT now(),
    search_vector         tsvector GENERATED ALWAYS AS (
        setweight(to_tsvector('english', coalesce(title, '')), 'A') ||
        setweight(to_tsvector('english', coalesce(cuisine, '')), 'B') ||
        setweight(to_tsvector('english', coalesce(address, '')), 'B') ||
        setweight(to_tsvector('english', coalesce(short_description, '')), 'C')
    ) STORED,
    CONSTRAINT places_slug_format
        CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    CONSTRAINT places_title_not_blank
        CHECK (length(trim(title)) > 0),
    CONSTRAINT places_latitude_range
        CHECK (latitude BETWEEN -90 AND 90),
    CONSTRAINT places_longitude_range
        CHECK (longitude BETWEEN -180 AND 180),
    CONSTRAINT places_distance_nonnegative
        CHECK (distance_from_cbd_km IS NULL OR distance_from_cbd_km >= 0),
    CONSTRAINT places_rating_range
        CHECK (rating BETWEEN 0 AND 5),
    CONSTRAINT places_review_count_nonnegative
        CHECK (review_count >= 0),
    CONSTRAINT places_price_level_range
        CHECK (price_level IS NULL OR price_level BETWEEN 1 AND 4),
    CONSTRAINT places_website_url_format
        CHECK (website_url IS NULL OR website_url ~* '^https?://'),
    CONSTRAINT places_booking_url_format
        CHECK (booking_url IS NULL OR booking_url ~* '^https?://')
);

CREATE TABLE IF NOT EXISTS public.place_images (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    place_id    uuid NOT NULL
                    REFERENCES public.places(id) ON DELETE CASCADE,
    image_url   text NOT NULL,
    alt_text    text,
    width       integer CHECK (width IS NULL OR width > 0),
    height      integer CHECK (height IS NULL OR height > 0),
    sort_order  smallint NOT NULL DEFAULT 0,
    created_at  timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT place_images_unique_url UNIQUE (place_id, image_url)
);

-- -----------------------------------------------------------------------------
-- 2. User-owned records
--    user_id uses Django CustomUser's current BigAutoField (PostgreSQL bigint).
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.favorites (
    user_id     bigint NOT NULL
                    REFERENCES public.users_customuser(id) ON DELETE CASCADE,
    place_id    uuid NOT NULL
                    REFERENCES public.places(id) ON DELETE CASCADE,
    created_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, place_id)
);

CREATE TABLE IF NOT EXISTS public.visited_places (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      bigint NOT NULL
                     REFERENCES public.users_customuser(id) ON DELETE CASCADE,
    place_id     uuid NOT NULL
                     REFERENCES public.places(id) ON DELETE CASCADE,
    visited_on   date NOT NULL DEFAULT CURRENT_DATE,
    visited_time time,
    notes        text,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT visited_places_unique_per_day
        UNIQUE (user_id, place_id, visited_on),
    CONSTRAINT visited_places_notes_length
        CHECK (notes IS NULL OR length(notes) <= 1000)
);

CREATE TABLE IF NOT EXISTS public.bucket_list_items (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      bigint NOT NULL
                     REFERENCES public.users_customuser(id) ON DELETE CASCADE,
    place_id     uuid NOT NULL
                     REFERENCES public.places(id) ON DELETE CASCADE,
    target_date  date,
    notes        text,
    is_completed boolean NOT NULL DEFAULT false,
    completed_at timestamptz,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT bucket_list_unique_place UNIQUE (user_id, place_id),
    CONSTRAINT bucket_list_notes_length
        CHECK (notes IS NULL OR length(notes) <= 1000),
    CONSTRAINT bucket_list_completion_state
        CHECK (
            (is_completed AND completed_at IS NOT NULL) OR
            (NOT is_completed AND completed_at IS NULL)
        )
);

CREATE TABLE IF NOT EXISTS public.itineraries (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     bigint NOT NULL
                    REFERENCES public.users_customuser(id) ON DELETE CASCADE,
    title       text NOT NULL,
    description text,
    start_date  date,
    end_date    date,
    is_public   boolean NOT NULL DEFAULT false,
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT itineraries_title_not_blank
        CHECK (length(trim(title)) > 0),
    CONSTRAINT itineraries_date_order
        CHECK (end_date IS NULL OR start_date IS NULL OR end_date >= start_date)
);

CREATE TABLE IF NOT EXISTS public.itinerary_days (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    itinerary_id uuid NOT NULL
                     REFERENCES public.itineraries(id) ON DELETE CASCADE,
    day_number   smallint NOT NULL,
    title        text,
    planned_date date,
    notes        text,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT itinerary_days_number_positive CHECK (day_number > 0),
    CONSTRAINT itinerary_days_unique_number UNIQUE (itinerary_id, day_number)
);

CREATE TABLE IF NOT EXISTS public.itinerary_items (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    day_id            uuid NOT NULL
                          REFERENCES public.itinerary_days(id) ON DELETE CASCADE,
    place_id          uuid
                          REFERENCES public.places(id) ON DELETE SET NULL,
    custom_place_name text,
    activity          text,
    visit_time        time,
    sort_order        smallint NOT NULL DEFAULT 0,
    created_at        timestamptz NOT NULL DEFAULT now(),
    updated_at        timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT itinerary_items_has_target
        CHECK (
            place_id IS NOT NULL OR
            length(trim(coalesce(custom_place_name, ''))) > 0
        )
);

CREATE TABLE IF NOT EXISTS public.reviews (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    place_id   uuid NOT NULL
                   REFERENCES public.places(id) ON DELETE CASCADE,
    user_id    bigint NOT NULL
                   REFERENCES public.users_customuser(id) ON DELETE CASCADE,
    rating     smallint NOT NULL,
    comment    text,
    is_visible boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT reviews_unique_user_place UNIQUE (place_id, user_id),
    CONSTRAINT reviews_rating_range CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT reviews_comment_length
        CHECK (comment IS NULL OR length(comment) <= 2000)
);

CREATE TABLE IF NOT EXISTS public.notifications (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    bigint NOT NULL
                   REFERENCES public.users_customuser(id) ON DELETE CASCADE,
    type       text NOT NULL DEFAULT 'system',
    title      text NOT NULL,
    body       text,
    payload    jsonb NOT NULL DEFAULT '{}'::jsonb,
    place_id   uuid
                   REFERENCES public.places(id) ON DELETE SET NULL,
    read_at    timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT notifications_type_valid
        CHECK (type IN ('system', 'reminder', 'favorite', 'review', 'safety')),
    CONSTRAINT notifications_title_not_blank
        CHECK (length(trim(title)) > 0)
);

CREATE TABLE IF NOT EXISTS public.safety_alerts (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    title      text NOT NULL,
    body       text NOT NULL,
    severity   text NOT NULL DEFAULT 'info',
    area       text,
    latitude   double precision,
    longitude  double precision,
    starts_at  timestamptz,
    ends_at    timestamptz,
    is_active  boolean NOT NULL DEFAULT true,
    created_by bigint
                   REFERENCES public.users_customuser(id) ON DELETE SET NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT safety_alerts_severity_valid
        CHECK (severity IN ('info', 'caution', 'danger')),
    CONSTRAINT safety_alerts_latitude_range
        CHECK (latitude IS NULL OR latitude BETWEEN -90 AND 90),
    CONSTRAINT safety_alerts_longitude_range
        CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180),
    CONSTRAINT safety_alerts_window
        CHECK (ends_at IS NULL OR starts_at IS NULL OR ends_at > starts_at),
    CONSTRAINT safety_alerts_title_not_blank
        CHECK (length(trim(title)) > 0)
);

-- -----------------------------------------------------------------------------
-- 3. Indexes used by catalogue and personal-data queries
-- -----------------------------------------------------------------------------

CREATE INDEX IF NOT EXISTS places_search_vector_idx
    ON public.places USING gin (search_vector);
CREATE INDEX IF NOT EXISTS places_category_published_idx
    ON public.places (category_slug, rating DESC, title)
    WHERE is_published;
CREATE INDEX IF NOT EXISTS places_rating_idx
    ON public.places (rating DESC, title)
    WHERE is_published;
CREATE INDEX IF NOT EXISTS places_coordinates_idx
    ON public.places (latitude, longitude)
    WHERE is_published;
CREATE INDEX IF NOT EXISTS place_images_place_sort_idx
    ON public.place_images (place_id, sort_order);
CREATE INDEX IF NOT EXISTS favorites_place_idx
    ON public.favorites (place_id);
CREATE INDEX IF NOT EXISTS visited_places_user_date_idx
    ON public.visited_places (user_id, visited_on DESC);
CREATE INDEX IF NOT EXISTS visited_places_place_idx
    ON public.visited_places (place_id);
CREATE INDEX IF NOT EXISTS bucket_list_user_idx
    ON public.bucket_list_items (user_id, is_completed, target_date);
CREATE INDEX IF NOT EXISTS bucket_list_place_idx
    ON public.bucket_list_items (place_id);
CREATE INDEX IF NOT EXISTS itineraries_user_created_idx
    ON public.itineraries (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS itineraries_public_created_idx
    ON public.itineraries (created_at DESC)
    WHERE is_public;
CREATE INDEX IF NOT EXISTS itinerary_items_day_sort_idx
    ON public.itinerary_items (day_id, sort_order, visit_time);
CREATE INDEX IF NOT EXISTS itinerary_items_place_idx
    ON public.itinerary_items (place_id);
CREATE INDEX IF NOT EXISTS reviews_place_visible_created_idx
    ON public.reviews (place_id, created_at DESC)
    WHERE is_visible;
CREATE INDEX IF NOT EXISTS reviews_user_created_idx
    ON public.reviews (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS notifications_user_created_idx
    ON public.notifications (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS notifications_unread_idx
    ON public.notifications (user_id)
    WHERE read_at IS NULL;
CREATE INDEX IF NOT EXISTS safety_alerts_active_created_idx
    ON public.safety_alerts (created_at DESC)
    WHERE is_active;

-- -----------------------------------------------------------------------------
-- 4. Keep a place's cached rating/count consistent with visible reviews
-- -----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.refresh_place_rating()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_old_place_id uuid;
    v_new_place_id uuid;
    v_place_id     uuid;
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
$$;

DROP TRIGGER IF EXISTS reviews_refresh_place_rating ON public.reviews;
CREATE TRIGGER reviews_refresh_place_rating
AFTER INSERT OR UPDATE OR DELETE ON public.reviews
FOR EACH ROW EXECUTE FUNCTION public.refresh_place_rating();

-- Completing/removing completion from a bucket item keeps its timestamp in sync.
CREATE OR REPLACE FUNCTION public.set_bucket_completion_timestamp()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.is_completed THEN
        NEW.completed_at := COALESCE(NEW.completed_at, now());
    ELSE
        NEW.completed_at := NULL;
    END IF;
    NEW.updated_at := now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS bucket_list_set_completion_timestamp
    ON public.bucket_list_items;
CREATE TRIGGER bucket_list_set_completion_timestamp
BEFORE INSERT OR UPDATE ON public.bucket_list_items
FOR EACH ROW EXECUTE FUNCTION public.set_bucket_completion_timestamp();

-- -----------------------------------------------------------------------------
-- 5. Seed categories and catalogue records from the supplied project data
--    (19 places: 6 attractions, 5 hotels, 4 restaurants, 2 shopping, 2 events)
-- -----------------------------------------------------------------------------

INSERT INTO public.place_categories (slug, label, icon, sort_order) VALUES
    ('attraction', 'Attraction', 'place', 1),
    ('hotel', 'Hotel', 'hotel', 2),
    ('restaurant', 'Restaurant', 'restaurant', 3),
    ('shopping', 'Shopping', 'shopping_bag', 4),
    ('event', 'Event', 'event', 5)
ON CONFLICT (slug) DO UPDATE SET
    label = EXCLUDED.label,
    icon = EXCLUDED.icon,
    sort_order = EXCLUDED.sort_order;

INSERT INTO public.places (
    slug, title, category_slug, short_description, description,
    address, city, latitude, longitude, distance_from_cbd_km,
    opening_hours, is_open_24_hours, price_level, cuisine,
    website_url, hero_image_url, rating
) VALUES
    ('union-buildings', 'Union Buildings', 'attraction',
     'The official seat of the South African Government and one of Pretoria''s most iconic landmarks.',
     'The Union Buildings were designed by Sir Herbert Baker and completed in 1913. They serve as the official seat of the South African government and house the offices of the President. Visitors can enjoy the terraced gardens, panoramic views of Pretoria, and the Nelson Mandela statue.',
     'Arcadia, Pretoria', 'Pretoria', -25.7405, 28.2116, 2.30,
     '08:00 - 17:00', false, 1, NULL,
     'https://www.gov.za', 'assets/images/union_buildings.jpg', 4.9),

    ('church-square', 'Church Square', 'attraction',
     'The historical heart of Pretoria, surrounded by heritage buildings.',
     'Church Square has been the centre of Pretoria since the city''s founding in 1855. It is surrounded by important heritage buildings, including the Palace of Justice and the Old Capitol Theatre, and is home to the statue of Paul Kruger.',
     'Pretoria Central', 'Pretoria', -25.7461, 28.1881, 1.10,
     'Open 24 Hours', true, 1, NULL,
     NULL, 'assets/images/church_square.jpg', 4.8),

    ('freedom-park', 'Freedom Park', 'attraction',
     'A national heritage site celebrating South Africa''s journey to democracy.',
     'Freedom Park is a national heritage site dedicated to remembering South Africa''s journey to democracy. Visitors can explore museums, memorials, gardens and exhibitions that tell the story of the country''s diverse history.',
     'Salvokop, Pretoria', 'Pretoria', -25.7711, 28.1870, 3.70,
     '08:00 - 16:30', false, 1, NULL,
     'https://www.freedompark.co.za', 'assets/images/freedom_park.jpg', 4.8),

    ('voortrekker-monument', 'Voortrekker Monument', 'attraction',
     'A world-famous monument offering panoramic views over Pretoria.',
     'The Voortrekker Monument commemorates the Voortrekkers who left the Cape Colony during the Great Trek. It features impressive architecture, historical exhibits, a museum, and spectacular views of Pretoria from its upper levels.',
     'Eeufees Road, Pretoria', 'Pretoria', -25.7769, 28.1752, 5.00,
     '08:00 - 17:00', false, 2, NULL,
     'https://www.vtm.org.za', 'assets/images/voortrekker.jpg', 4.9),

    ('national-zoo', 'National Zoological Garden', 'attraction',
     'South Africa''s national zoo, with thousands of animals from around the world.',
     'The National Zoological Garden is the largest zoo in South Africa. It is home to thousands of animals including mammals, reptiles, birds and marine life, and offers picnic areas, guided tours and educational programmes.',
     'Pretoria CBD', 'Pretoria', -25.7324, 28.1894, 2.80,
     '08:30 - 17:30', false, 2, NULL,
     'https://www.nzg.ac.za', 'assets/images/zoo.jpg', 4.7),

    ('loftus-versfeld-stadium', 'Loftus Versfeld Stadium', 'attraction',
     'A famous rugby and football stadium in the heart of Pretoria.',
     'Loftus Versfeld is one of South Africa''s most iconic stadiums and the home of the Blue Bulls. It hosts rugby, football and major entertainment events.',
     'Arcadia, Pretoria', 'Pretoria', -25.7545, 28.2226, 2.60,
     'Event Dependent', false, 2, NULL,
     NULL, 'assets/images/loftus.jpg', 4.7),

    ('the-capital-pretoria', 'The Capital Pretoria', 'hotel',
     'Modern luxury hotel near the Union Buildings.',
     'The Capital Pretoria offers luxury rooms, conference facilities, a swimming pool and free Wi-Fi.',
     '390 Van Der Walt Street, Pretoria', 'Pretoria', -25.7479, 28.1935, 2.00,
     'Open 24 Hours', true, 4, NULL,
     'https://thecapital.co.za', 'assets/images/the_capital.jpg', 4.5),

    ('manhattan-hotel', 'Manhattan Hotel', 'hotel',
     'One of Pretoria''s most popular business hotels.',
     'Located in the CBD with restaurants, conference venues and comfortable accommodation.',
     '247 Scheiding Street, Pretoria', 'Pretoria', -25.7485, 28.1903, 1.40,
     'Open 24 Hours', true, 3, NULL,
     'https://www.manhattanhotel.co.za', 'assets/images/manhattan_hotel.jpg', 4.5),

    ('stayeasy-pretoria', 'StayEasy Pretoria', 'hotel',
     'Affordable accommodation in the Pretoria CBD.',
     'StayEasy provides comfortable rooms, breakfast and secure parking, within walking distance of the city centre.',
     '632 Lilian Ngoyi Street, Pretoria', 'Pretoria', -25.7474, 28.1895, 1.50,
     'Open 24 Hours', true, 2, NULL,
     'https://www.southernsun.com/stayeasy-pretoria', 'assets/images/stayeasy.jpg', 4.4),

    ('64-on-malabor', '64 on Malabor', 'hotel',
     'Boutique guesthouse in leafy Lynnwood Glen.',
     'A quiet upmarket guesthouse with garden rooms, ideal for travellers who prefer to stay outside the CBD.',
     '64 Malabor Street, Lynnwood Glen, Pretoria', 'Pretoria', -25.7654, 28.2778, 8.40,
     'Open 24 Hours', true, 3, NULL,
     'https://64onmalabor.co.za', 'assets/images/64_on_malabor.jpg', 4.6),

    ('new-capital-hotel', 'New Capital Hotel', 'hotel',
     'Central hotel with easy access to the CBD.',
     'A practical city-centre hotel close to government buildings, restaurants and transport.',
     'Pretoria Central', 'Pretoria', -25.7468, 28.1880, 0.60,
     'Open 24 Hours', true, 2, NULL,
     'https://bookings.anewhotels.com', 'assets/images/new_capital_hotel.jpg', 4.3),

    ('kream-restaurant', 'Kream Restaurant', 'restaurant',
     'Fine dining in Brooklyn, Pretoria.',
     'Kream serves premium steaks, seafood and international cuisine in an elegant dining room.',
     'Brooklyn, Pretoria', 'Pretoria', -25.7698, 28.2367, 6.30,
     '11:00 - 22:00', false, 4, 'Fine Dining',
     'https://kream.co.za', 'assets/images/kream.jpg', 4.8),

    ('crawdaddys', 'Crawdaddy''s', 'restaurant',
     'Popular grill and seafood restaurant in Brooklyn.',
     'Known for steaks, seafood and family-friendly dining, with a lively bar area.',
     'Brooklyn, Pretoria', 'Pretoria', -25.7689, 28.2370, 6.20,
     '10:00 - 22:00', false, 3, 'Steak & Seafood',
     NULL, 'assets/images/crawdaddys.jpg', 4.6),

    ('summit-grill', 'Summit Grill', 'restaurant',
     'Grill house in Menlyn with city views.',
     'A grill house serving flame-grilled steaks, ribs and burgers, popular for weekend dinners.',
     'Menlyn, Pretoria', 'Pretoria', -25.7850, 28.2760, 11.20,
     '12:00 - 23:00', false, 3, 'Grill House',
     NULL, 'assets/images/menlyn.jpg', 4.5),

    ('geet-indian-restaurant', 'Geet Indian Restaurant', 'restaurant',
     'Indian curries and tandoori specialities.',
     'A long-standing Pretoria favourite for North Indian curries, biryanis and freshly baked naan.',
     'Pretoria', 'Pretoria', -25.7600, 28.2300, 5.40,
     '11:30 - 22:00', false, 2, 'Indian',
     NULL, NULL, 4.6),

    ('menlyn-park', 'Menlyn Park Shopping Centre', 'shopping',
     'One of Africa''s largest shopping malls.',
     'Menlyn Park offers over 500 stores, restaurants and entertainment, including a cinema complex.',
     'Menlyn, Pretoria', 'Pretoria', -25.7845, 28.2758, 11.00,
     '09:00 - 20:00', false, 3, NULL,
     'https://www.menlynpark.co.za', 'assets/images/menlyn.jpg', 4.8),

    ('brooklyn-mall', 'Brooklyn Mall', 'shopping',
     'Premium shopping destination in Brooklyn.',
     'Brooklyn Mall features fashion stores, restaurants and cinemas in an upmarket setting.',
     'Brooklyn, Pretoria', 'Pretoria', -25.7690, 28.2360, 6.00,
     '09:00 - 19:00', false, 3, NULL,
     'https://www.brooklynmall.co.za', 'assets/images/brooklyn_mall.jpg', 4.7),

    ('loftus-match-day', 'Loftus Versfeld Match Day', 'event',
     'Watch live rugby and football at Loftus Versfeld.',
     'Loftus Versfeld regularly hosts rugby, football and entertainment events. Check the fixture list before you travel.',
     'Arcadia, Pretoria', 'Pretoria', -25.7545, 28.2226, 2.60,
     'Event Times', false, 2, NULL,
     NULL, 'assets/images/loftus.jpg', 4.8),

    ('jacaranda-festival', 'Jacaranda Festival', 'event',
     'Pretoria''s spring celebration of the purple jacaranda blooms.',
     'Every October the city turns purple. The Jacaranda Festival brings street markets, food stalls, music and guided walks through the flowering avenues.',
     'Pretoria', 'Pretoria', -25.7461, 28.1881, 1.00,
     'October, annual', false, 1, NULL,
     NULL, 'assets/images/church_square.jpg', 4.7)
ON CONFLICT (slug) DO NOTHING;

-- A few gallery paths from the Supabase seed. These are text paths, not blobs.
INSERT INTO public.place_images (place_id, image_url, alt_text, sort_order)
SELECT p.id, v.image_url, v.alt_text, v.sort_order
FROM public.places AS p
JOIN (VALUES
    ('union-buildings', 'assets/images/union_buildings.jpg', 'Terraced gardens below the Union Buildings', 1),
    ('union-buildings', 'assets/images/voortrekker.jpg', 'View across the city', 2),
    ('church-square', 'assets/images/church_square.jpg', 'Statue of Paul Kruger on Church Square', 1),
    ('freedom-park', 'assets/images/freedom_park.jpg', 'Freedom Park memorial', 1),
    ('voortrekker-monument', 'assets/images/voortrekker.jpg', 'The Voortrekker Monument', 1),
    ('national-zoo', 'assets/images/zoo.jpg', 'Entrance to the National Zoological Garden', 1)
) AS v(slug, image_url, alt_text, sort_order)
    ON v.slug = p.slug
ON CONFLICT (place_id, image_url) DO NOTHING;

COMMIT;

-- Quick verification (run after the transaction completes):
SELECT c.slug AS category, c.label, count(p.id) AS place_count
FROM public.place_categories AS c
LEFT JOIN public.places AS p ON p.category_slug = c.slug
GROUP BY c.slug, c.label, c.sort_order
ORDER BY c.sort_order;

SELECT count(*) AS total_places FROM public.places;

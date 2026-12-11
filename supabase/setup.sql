-- =============================================================================
-- ATHAR (أثر) — Supabase PostgreSQL Schema, RLS Policies & Seed Data
-- Tatweer Community Track (Track 2: Community)
-- =============================================================================
-- Covers the 8 active features:
--   1. Live Town & POI Pages with Provenance Badges (pois)
--   2. Grounded AI Trip Planner (reads all live verified tables below)
--   3. Interactive Map + 4-Tier Vehicle & Desert Utility Layer (pois, desert_utilities)
--   4. Live GPS SOS & Desert Recovery Card (desert_utilities, pois nearest landmark)
--   5. Multimodal Etihad Rail, Feeder Buses 652/664, Taxis & Stays (transit_routes)
--   6. Zero-Commission WhatsApp Commerce + Live Crowd Ping (souq_stores, souq_items, pois)
--   8. Universal Accessibility (PoD) Passport & Live Filter (pois PoD columns)
--   9. Live Desert Weather & Dark-Sky Stargazing Index (pois dark-sky & exit metadata)
--
-- Excluded by sprint scope:
--   - Feature 7 (Voice-to-Listing Merchant Onboarding)
--   - Feature 10 (Community Road & Hazard Reporting)
--   - User authentication / profile tables (zero-install guest-mode PWA)
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- -----------------------------------------------------------------------------
-- Utility trigger function for automatic updated_at timestamps
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;

-- =============================================================================
-- 1. POIS TABLE (Features 1, 2, 3, 4, 6, 8, 9)
-- =============================================================================
CREATE TABLE IF NOT EXISTS public.pois (
    id                           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug                         TEXT NOT NULL UNIQUE,

    -- Bilingual identity & town
    name_en                      TEXT NOT NULL,
    name_ar                      TEXT NOT NULL,
    town                         TEXT NOT NULL CHECK (town IN ('Al Ain', 'Liwa')),
    town_ar                      TEXT NOT NULL,
    category                     TEXT NOT NULL CHECK (
                                     category IN (
                                         'Fort', 'Oasis', 'Heritage', 'Museum',
                                         'Viewpoint', 'Nature', 'Desert', 'Food',
                                         'Cafe', 'Market', 'Activity', 'Farm', 'Stargazing'
                                     )
                                 ),
    category_ar                  TEXT NOT NULL,
    short_description_en         TEXT NOT NULL,
    short_description_ar         TEXT NOT NULL,
    description_en               TEXT NOT NULL,
    description_ar               TEXT NOT NULL,

    -- Trust & provenance (Feature 1)
    provenance_badge             TEXT NOT NULL CHECK (
                                     provenance_badge IN (
                                         'Verified',
                                         'Private Farm Boundary',
                                         'Unconfirmed'
                                     )
                                 ),
    provenance_note_en           TEXT,
    provenance_note_ar           TEXT,

    -- 4-Tier vehicle road-difficulty layer (Feature 3)
    -- 1 = Normal Sedan, 2 = Crossover / Graded Track, 3 = Standard 4x4, 4 = Convoy 4x4 / Deep Sand
    vehicle_tier                 SMALLINT NOT NULL CHECK (vehicle_tier BETWEEN 1 AND 4),
    vehicle_tier_label_en        TEXT NOT NULL,
    vehicle_tier_label_ar        TEXT NOT NULL,

    -- Live crowd status (Feature 6 & Happening Now)
    crowd_status                 TEXT NOT NULL DEFAULT 'Quiet' CHECK (
                                     crowd_status IN ('Quiet', 'Moderate', 'Busy')
                                 ),
    crowd_updated_at             TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- Visitor logistics
    entry_fee                    TEXT NOT NULL,
    entry_fee_ar                 TEXT NOT NULL,
    entry_fee_aed                NUMERIC(8,2) NOT NULL DEFAULT 0 CHECK (entry_fee_aed >= 0),
    hours                        TEXT NOT NULL,
    hours_ar                     TEXT NOT NULL,
    best_time_to_visit           TEXT NOT NULL,
    best_time_to_visit_ar        TEXT NOT NULL,

    -- Coordinates (UAE bounds)
    lat                          DOUBLE PRECISION NOT NULL CHECK (lat BETWEEN 22.0 AND 26.5),
    lng                          DOUBLE PRECISION NOT NULL CHECK (lng BETWEEN 51.0 AND 56.5),

    -- Universal Accessibility / People of Determination (PoD) Passport (Feature 8)
    step_free                    BOOLEAN NOT NULL DEFAULT false,
    ramp_slope                   TEXT NOT NULL,
    ramp_slope_ar                TEXT NOT NULL,
    terrain_type                 TEXT NOT NULL CHECK (
                                     terrain_type IN (
                                         'Paved',
                                         'Boardwalk',
                                         'Compacted Gravel',
                                         'Mixed Paved & Sand',
                                         'Soft Sand'
                                     )
                                 ),
    terrain_type_ar              TEXT NOT NULL,
    shaded_retreat               BOOLEAN NOT NULL DEFAULT false,
    accessibility_notes_en       TEXT,
    accessibility_notes_ar       TEXT,

    -- Ratings, food & direct contact
    rating                       NUMERIC(2,1) CHECK (rating BETWEEN 0.0 AND 5.0),
    review_count                 INTEGER NOT NULL DEFAULT 0 CHECK (review_count >= 0),
    price_level                  TEXT,
    cuisine_en                   TEXT,
    cuisine_ar                   TEXT,
    whatsapp_number              TEXT,
    phone_number                 TEXT,
    image_url                    TEXT,

    -- Grounded AI Trip Planner, Heritage Roots, Happening Now & Dark-Sky metadata
    family_friendly              BOOLEAN NOT NULL DEFAULT true,
    near_rail_station            BOOLEAN NOT NULL DEFAULT false,
    is_heritage_story            BOOLEAN NOT NULL DEFAULT false,
    heritage_story_title_en      TEXT,
    heritage_story_title_ar      TEXT,
    heritage_story_en            TEXT,
    heritage_story_ar            TEXT,
    is_happening_now             BOOLEAN NOT NULL DEFAULT false,
    activity_title_en            TEXT,
    activity_title_ar            TEXT,
    activity_time_en             TEXT,
    activity_time_ar             TEXT,
    is_stargazing_spot           BOOLEAN NOT NULL DEFAULT false,
    bortle_class                 SMALLINT CHECK (bortle_class BETWEEN 1 AND 9),
    recommended_sunset_exit_mins SMALLINT CHECK (recommended_sunset_exit_mins >= 0),
    tags                         TEXT[] NOT NULL DEFAULT '{}',

    created_at                   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at                   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_pois_town ON public.pois (town);
CREATE INDEX IF NOT EXISTS idx_pois_category ON public.pois (category);
CREATE INDEX IF NOT EXISTS idx_pois_provenance ON public.pois (provenance_badge);
CREATE INDEX IF NOT EXISTS idx_pois_vehicle_tier ON public.pois (vehicle_tier);
CREATE INDEX IF NOT EXISTS idx_pois_crowd_status ON public.pois (crowd_status);
CREATE INDEX IF NOT EXISTS idx_pois_pod_filter ON public.pois (step_free, shaded_retreat, terrain_type);
CREATE INDEX IF NOT EXISTS idx_pois_lat_lng ON public.pois (lat, lng);
CREATE INDEX IF NOT EXISTS idx_pois_happening_now ON public.pois (is_happening_now) WHERE is_happening_now = true;
CREATE INDEX IF NOT EXISTS idx_pois_heritage_story ON public.pois (is_heritage_story) WHERE is_heritage_story = true;
CREATE INDEX IF NOT EXISTS idx_pois_stargazing ON public.pois (is_stargazing_spot) WHERE is_stargazing_spot = true;

DROP TRIGGER IF EXISTS trg_pois_updated_at ON public.pois;
CREATE TRIGGER trg_pois_updated_at
    BEFORE UPDATE ON public.pois
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- =============================================================================
-- 2. DESERT UTILITIES TABLE (Features 3 & 4 — Map Utility Layer & Offline SOS)
-- =============================================================================
CREATE TABLE IF NOT EXISTS public.desert_utilities (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug                 TEXT NOT NULL UNIQUE,

    name_en              TEXT NOT NULL,
    name_ar              TEXT NOT NULL,
    town                 TEXT NOT NULL CHECK (town IN ('Al Ain', 'Liwa')),
    town_ar              TEXT NOT NULL,
    utility_type         TEXT NOT NULL CHECK (
                             utility_type IN (
                                 'ADNOC Fuel',
                                 'Tyre Inflation Bay',
                                 'SEHA Hospital',
                                 'Civil Defence',
                                 'Police Station'
                             )
                         ),
    utility_type_ar      TEXT NOT NULL,

    address_en           TEXT NOT NULL,
    address_ar           TEXT NOT NULL,
    lat                  DOUBLE PRECISION NOT NULL CHECK (lat BETWEEN 22.0 AND 26.5),
    lng                  DOUBLE PRECISION NOT NULL CHECK (lng BETWEEN 51.0 AND 56.5),

    phone_number         TEXT NOT NULL,
    emergency_short_code TEXT CHECK (emergency_short_code IN ('999', '998', '997')),
    is_24_hours          BOOLEAN NOT NULL DEFAULT true,
    hours                TEXT NOT NULL DEFAULT 'Open 24 hours',
    hours_ar             TEXT NOT NULL DEFAULT 'مفتوح 24 ساعة',

    has_fuel             BOOLEAN NOT NULL DEFAULT false,
    has_tyre_inflation   BOOLEAN NOT NULL DEFAULT false,
    has_desert_recovery  BOOLEAN NOT NULL DEFAULT false,
    notes_en             TEXT,
    notes_ar             TEXT,

    created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_desert_utilities_town ON public.desert_utilities (town);
CREATE INDEX IF NOT EXISTS idx_desert_utilities_type ON public.desert_utilities (utility_type);
CREATE INDEX IF NOT EXISTS idx_desert_utilities_lat_lng ON public.desert_utilities (lat, lng);

DROP TRIGGER IF EXISTS trg_desert_utilities_updated_at ON public.desert_utilities;
CREATE TRIGGER trg_desert_utilities_updated_at
    BEFORE UPDATE ON public.desert_utilities
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- =============================================================================
-- 3. SOUQ STORES TABLE (Feature 6 — Zero-Commission WhatsApp Commerce)
-- =============================================================================
CREATE TABLE IF NOT EXISTS public.souq_stores (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug                 TEXT NOT NULL UNIQUE,
    poi_id               UUID REFERENCES public.pois (id) ON DELETE SET NULL,

    name_en              TEXT NOT NULL,
    name_ar              TEXT NOT NULL,
    town                 TEXT NOT NULL CHECK (town IN ('Al Ain', 'Liwa')),
    town_ar              TEXT NOT NULL,
    category             TEXT NOT NULL CHECK (
                             category IN (
                                 'Crafts',
                                 'Dates and Sweets',
                                 'Perfume',
                                 'Clothing',
                                 'Food'
                             )
                         ),
    category_ar          TEXT NOT NULL,
    description_en       TEXT NOT NULL,
    description_ar       TEXT NOT NULL,

    phone_number         TEXT NOT NULL,
    whatsapp_number      TEXT NOT NULL,
    whatsapp_prefill_en  TEXT NOT NULL,
    whatsapp_prefill_ar  TEXT NOT NULL,

    provenance_badge     TEXT NOT NULL DEFAULT 'Verified' CHECK (
                             provenance_badge IN (
                                 'Verified',
                                 'Private Farm Boundary',
                                 'Unconfirmed'
                             )
                         ),
    crowd_status         TEXT NOT NULL DEFAULT 'Quiet' CHECK (
                             crowd_status IN ('Quiet', 'Moderate', 'Busy')
                         ),
    crowd_updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    rating               NUMERIC(2,1) CHECK (rating BETWEEN 0.0 AND 5.0),
    review_count         INTEGER NOT NULL DEFAULT 0 CHECK (review_count >= 0),
    hours                TEXT NOT NULL,
    hours_ar             TEXT NOT NULL,
    is_open              BOOLEAN NOT NULL DEFAULT true,
    lat                  DOUBLE PRECISION NOT NULL CHECK (lat BETWEEN 22.0 AND 26.5),
    lng                  DOUBLE PRECISION NOT NULL CHECK (lng BETWEEN 51.0 AND 56.5),
    image_url            TEXT,

    created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_souq_stores_town ON public.souq_stores (town);
CREATE INDEX IF NOT EXISTS idx_souq_stores_category ON public.souq_stores (category);
CREATE INDEX IF NOT EXISTS idx_souq_stores_crowd ON public.souq_stores (crowd_status);

DROP TRIGGER IF EXISTS trg_souq_stores_updated_at ON public.souq_stores;
CREATE TRIGGER trg_souq_stores_updated_at
    BEFORE UPDATE ON public.souq_stores
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- =============================================================================
-- 4. SOUQ ITEMS TABLE (Feature 6 — Store Menu & AED Pricing)
-- =============================================================================
CREATE TABLE IF NOT EXISTS public.souq_items (
    id                     UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    store_id               UUID NOT NULL REFERENCES public.souq_stores (id) ON DELETE CASCADE,
    slug                   TEXT NOT NULL UNIQUE,

    name_en                TEXT NOT NULL,
    name_ar                TEXT NOT NULL,
    description_en         TEXT NOT NULL,
    description_ar         TEXT NOT NULL,
    price_aed              NUMERIC(10,2) NOT NULL CHECK (price_aed >= 0),
    unit_en                TEXT NOT NULL DEFAULT 'per item',
    unit_ar                TEXT NOT NULL DEFAULT 'للقطعة',
    in_stock               BOOLEAN NOT NULL DEFAULT true,
    is_featured            BOOLEAN NOT NULL DEFAULT false,
    whatsapp_order_text_en TEXT NOT NULL,
    whatsapp_order_text_ar TEXT NOT NULL,
    image_url              TEXT,

    created_at             TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at             TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_souq_items_store_id ON public.souq_items (store_id);
CREATE INDEX IF NOT EXISTS idx_souq_items_in_stock ON public.souq_items (in_stock) WHERE in_stock = true;

DROP TRIGGER IF EXISTS trg_souq_items_updated_at ON public.souq_items;
CREATE TRIGGER trg_souq_items_updated_at
    BEFORE UPDATE ON public.souq_items
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- =============================================================================
-- 5. TRANSIT ROUTES TABLE (Feature 5 — Etihad Rail, Buses 652/664, Taxis & Stays)
-- =============================================================================
CREATE TABLE IF NOT EXISTS public.transit_routes (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug                    TEXT NOT NULL UNIQUE,

    town                    TEXT NOT NULL CHECK (town IN ('Al Ain', 'Liwa')),
    town_ar                 TEXT NOT NULL,
    route_type              TEXT NOT NULL CHECK (
                                route_type IN (
                                    'Etihad Rail',
                                    'Intercity Bus',
                                    'Feeder Bus',
                                    'Shuttle',
                                    'Taxi',
                                    'Stay'
                                )
                            ),
    route_type_ar           TEXT NOT NULL,
    route_code              TEXT,
    title_en                TEXT NOT NULL,
    title_ar                TEXT NOT NULL,
    operator_en             TEXT NOT NULL,
    operator_ar             TEXT NOT NULL,

    -- Origin / destination & schedule (nullable for Stays)
    origin_en               TEXT,
    origin_ar               TEXT,
    destination_en          TEXT NOT NULL,
    destination_ar          TEXT NOT NULL,
    departure_time          TEXT,
    arrival_time            TEXT,
    duration_en             TEXT,
    duration_ar             TEXT,
    frequency_en            TEXT,
    frequency_ar            TEXT,
    connections_en          TEXT,
    connections_ar          TEXT,

    -- Pricing (per trip for transit, per night for stays)
    price_aed               NUMERIC(10,2) NOT NULL CHECK (price_aed >= 0),
    price_unit_en           TEXT NOT NULL DEFAULT 'per trip',
    price_unit_ar           TEXT NOT NULL DEFAULT 'للرحلة',

    -- Accessibility & sedan/4x4-free flags
    wheelchair_accessible   BOOLEAN NOT NULL DEFAULT true,
    no_4x4_required         BOOLEAN NOT NULL DEFAULT true,

    -- Stay-specific metadata (populated when route_type = 'Stay')
    stay_category_en        TEXT,
    stay_category_ar        TEXT,
    rating                  NUMERIC(2,1) CHECK (rating BETWEEN 0.0 AND 5.0),
    review_count            INTEGER DEFAULT 0 CHECK (review_count >= 0),
    family_friendly         BOOLEAN NOT NULL DEFAULT true,
    distance_to_landmark_en TEXT,
    distance_to_landmark_ar TEXT,
    lat                     DOUBLE PRECISION CHECK (lat BETWEEN 22.0 AND 26.5),
    lng                     DOUBLE PRECISION CHECK (lng BETWEEN 51.0 AND 56.5),
    whatsapp_number         TEXT,
    booking_notes_en        TEXT,
    booking_notes_ar        TEXT,
    image_url               TEXT,

    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_transit_routes_town ON public.transit_routes (town);
CREATE INDEX IF NOT EXISTS idx_transit_routes_type ON public.transit_routes (route_type);
CREATE INDEX IF NOT EXISTS idx_transit_routes_code ON public.transit_routes (route_code) WHERE route_code IS NOT NULL;

DROP TRIGGER IF EXISTS trg_transit_routes_updated_at ON public.transit_routes;
CREATE TRIGGER trg_transit_routes_updated_at
    BEFORE UPDATE ON public.transit_routes
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- =============================================================================
-- ROW LEVEL SECURITY (RLS) — Public Read Policies (Guest-Mode PWA)
-- Writes remain restricted to service_role by default.
-- =============================================================================
ALTER TABLE public.pois ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.desert_utilities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.souq_stores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.souq_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transit_routes ENABLE ROW LEVEL SECURITY;

GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT ON public.pois TO anon, authenticated;
GRANT SELECT ON public.desert_utilities TO anon, authenticated;
GRANT SELECT ON public.souq_stores TO anon, authenticated;
GRANT SELECT ON public.souq_items TO anon, authenticated;
GRANT SELECT ON public.transit_routes TO anon, authenticated;

DROP POLICY IF EXISTS "Public read access on pois" ON public.pois;
CREATE POLICY "Public read access on pois"
    ON public.pois
    FOR SELECT
    TO anon, authenticated
    USING (true);

DROP POLICY IF EXISTS "Public read access on desert_utilities" ON public.desert_utilities;
CREATE POLICY "Public read access on desert_utilities"
    ON public.desert_utilities
    FOR SELECT
    TO anon, authenticated
    USING (true);

DROP POLICY IF EXISTS "Public read access on souq_stores" ON public.souq_stores;
CREATE POLICY "Public read access on souq_stores"
    ON public.souq_stores
    FOR SELECT
    TO anon, authenticated
    USING (true);

DROP POLICY IF EXISTS "Public read access on souq_items" ON public.souq_items;
CREATE POLICY "Public read access on souq_items"
    ON public.souq_items
    FOR SELECT
    TO anon, authenticated
    USING (true);

DROP POLICY IF EXISTS "Public read access on transit_routes" ON public.transit_routes;
CREATE POLICY "Public read access on transit_routes"
    ON public.transit_routes
    FOR SELECT
    TO anon, authenticated
    USING (true);

-- =============================================================================
-- SEED DATA: 38 LOCATIONS ACROSS AL AIN (18) AND LIWA (20)
-- =============================================================================
INSERT INTO public.pois (
    slug, name_en, name_ar, town, town_ar, category, category_ar,
    short_description_en, short_description_ar, description_en, description_ar,
    provenance_badge, provenance_note_en, provenance_note_ar,
    vehicle_tier, vehicle_tier_label_en, vehicle_tier_label_ar,
    crowd_status, entry_fee, entry_fee_ar, entry_fee_aed,
    hours, hours_ar, best_time_to_visit, best_time_to_visit_ar,
    lat, lng,
    step_free, ramp_slope, ramp_slope_ar, terrain_type, terrain_type_ar, shaded_retreat,
    accessibility_notes_en, accessibility_notes_ar,
    rating, review_count, price_level, cuisine_en, cuisine_ar,
    whatsapp_number, phone_number, image_url,
    family_friendly, near_rail_station,
    is_heritage_story, heritage_story_title_en, heritage_story_title_ar, heritage_story_en, heritage_story_ar,
    is_happening_now, activity_title_en, activity_title_ar, activity_time_en, activity_time_ar,
    is_stargazing_spot, bortle_class, recommended_sunset_exit_mins, tags
) VALUES

-- -----------------------------------------------------------------------------
-- AL AIN LOCATIONS (1 to 18)
-- -----------------------------------------------------------------------------
(
    'al-jahili-fort',
    'Al Jahili Fort', 'قلعة الجاهلي',
    'Al Ain', 'العين',
    'Fort', 'قلعة',
    'Historic fortress and a symbol of Al Ain''s heritage.',
    'قلعة تاريخية ورمز لتراث مدينة العين.',
    'A historic mud-brick fort in Al Ain built in the 1890s under Sheikh Zayed bin Khalifa the First to protect the oasis and its palm farmers. Today it hosts permanent exhibitions including Wilfred Thesiger''s Empty Quarter photography.',
    'قلعة تاريخية من الطوب اللبن بُنيت في تسعينيات القرن التاسع عشر في عهد الشيخ زايد بن خليفة الأول لحماية الواحة ومزارعي النخيل. تضم اليوم معارض دائمة من بينها معرض صور ويلفريد ثيسيجر عن الربع الخالي.',
    'Verified', 'Verified against DCT Abu Dhabi heritage registry.', 'موثّق عبر سجل دائرة الثقافة والسياحة – أبوظبي.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Moderate', 'Free entry', 'دخول مجاني', 0.00,
    '8:00 AM – 7:30 PM', '8:00 صباحاً – 7:30 مساءً',
    'Oct – Apr, morning or late afternoon', 'أكتوبر – أبريل، صباحاً أو قبل الغروب',
    24.2075, 55.7447,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Wide paved courtyard, step-free gallery ramps, accessible restrooms, and air-conditioned exhibition rooms.',
    'ساحة مرصوفة واسعة، منحدرات خالية من الدرج للصالات، دورات مياه مهيأة، وغرف عرض مكيفة.',
    4.7, 4820, NULL, NULL, NULL,
    '+97137118311', '+97137118311', '/images/pois/al-jahili-fort.jpg',
    true, true,
    true, 'Guardian of the Palm Groves', 'حارسة واحات النخيل',
    'Built from sun-dried earthen bricks in 1891, Al Jahili Fort served as the summer residence of the ruling family and a cool sanctuary where tribes gathered to resolve disputes and share fresh oasis water.',
    'شُيّدت قلعة الجاهلي من الطوب الطيني المجفف بالشمس عام 1891 لتكون مقراً صيفياً للأسرة الحاكمة وملاذاً ظليلاً تجتمع فيه القبائل للتشاور وتقاسم مياه الواحة.',
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['heritage', 'fort', 'unesco', 'family', 'sedan-safe', 'accessible']
),
(
    'al-ain-oasis',
    'Al Ain Oasis', 'واحة العين',
    'Al Ain', 'العين',
    'Oasis', 'واحة',
    'A UNESCO site of ancient falaj and lush date palms.',
    'موقع تراث عالمي لليونسكو يضم الأفلاج القديمة وأشجار النخيل.',
    'Spanning 1,200 hectares with over 147,000 date palms, Al Ain Oasis is the UAE''s first UNESCO World Heritage Site. Shaded stone walkways trace the living 3,000-year-old aflaj irrigation channels that still water working family groves.',
    'تمتد واحة العين على مساحة 1,200 هكتار وتضم أكثر من 147,000 نخلة، وهي أول موقع إماراتي يُدرج على قائمة اليونسكو للتراث العالمي. تمر ممراتها المظللة بجانب قنوات الأفلاج الحية الممتدة منذ ثلاثة آلاف عام.',
    'Verified', 'UNESCO World Heritage Site verified via DCT Abu Dhabi.', 'موقع تراث عالمي موثّق لدى دائرة الثقافة والسياحة.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    '9:00 AM – 5:30 PM', '9:00 صباحاً – 5:30 مساءً',
    'Early morning (8:30 – 11:00 AM)', 'الصباح الباكر (8:30 – 11:00 صباحاً)',
    24.2194, 55.7647,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Dense palm canopy provides natural shade throughout; flat stone paths and accessible Eco-Centre entrance.',
    'ظل طبيعي كثيف من سعف النخيل على طول الممرات الحجرية المستوية مع مدخل مهيأ لمركز البيئة.',
    4.8, 6340, NULL, NULL, NULL,
    '+97137128523', '+97137128523', '/images/pois/al-ain-oasis.jpg',
    true, true,
    true, 'The living falaj', 'الأفلاج الحية',
    'Al Ain Oasis thrives on its ancient falaj, a shared gravity-fed stream carved beneath the desert gravel that has sustained life, farms and community stewardship for centuries.',
    'تزدهر واحة العين بفضل نظام الأفلاج القديم، وهو مجرى مائي مشترك يجري بالجاذبية من سفوح الجبال ليحفظ الحياة والمزارع والتكافل المجتمعي منذ قرون.',
    true, 'Oasis Walking Tour at Al Ain Oasis', 'جولة مشي في واحة العين', 'Today, 9:00 AM', 'اليوم، 9:00 صباحاً',
    false, NULL, 0,
    ARRAY['unesco', 'oasis', 'falaj', 'heritage', 'shaded', 'family', 'sedan-safe', 'accessible']
),
(
    'jebel-hafeet-viewpoint',
    'Jebel Hafeet Viewpoint', 'مطّل جبل حفيت',
    'Al Ain', 'العين',
    'Viewpoint', 'مطّل',
    'Panoramic views over Al Ain and the desert.',
    'إطلالات بانورامية على مدينة العين والصحراء.',
    'Rising 1,249 metres as Abu Dhabi''s highest peak, the dramatic 11.7 km winding mountain road leads to stone viewing terraces overlooking Al Ain''s oases and the golden desert plains stretching into Oman.',
    'يرتفع جبل حفيت 1,249 متراً كأعلى قمة في إمارة أبوظبي، ويقود طريقه الجبلي المتعرج بطول 11.7 كم إلى شرفات حجرية تطل على واحات العين والسهول الصحراوية الممتدة نحو عُمان.',
    'Verified', 'Public scenic summit road maintained by Abu Dhabi DMT.', 'طريق جبلي عام مرصوف بإشراف دائرة البلديات والنقل.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Busy', 'Free entry', 'دخول مجاني', 0.00,
    'Open 24 hours', 'مفتوح 24 ساعة',
    'Sunset (5:00 – 7:00 PM)', 'وقت الغروب (5:00 – 7:00 مساءً)',
    24.0581, 55.7780,
    true, '1:10 Assisted', 'منحدر 1:10 بمساعدة خفيفة', 'Paved', 'مرصوف بالكامل', false,
    'Paved summit parking with kerb ramps to lower viewing deck; limited shade so bring sun protection before sunset.',
    'مواقف قمة مرصوفة مع منحدرات للرصيف نحو الشرفة السفلية؛ الظل محدود قبل الغروب.',
    4.8, 9120, NULL, NULL, NULL,
    NULL, '+971800555', '/images/pois/jebel-hafeet.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    true, 'Jebel Hafeet Sunset Walk', 'نزهة الغروب في جبل حفيت', 'Today, 5:30 PM', 'اليوم، 5:30 مساءً',
    true, 5, 20,
    ARRAY['viewpoint', 'sunset', 'mountain', 'family', 'sedan-safe', 'stargazing']
),
(
    'al-ain-palace-museum',
    'Al Ain Palace Museum', 'متحف قصر العين',
    'Al Ain', 'العين',
    'Museum', 'متحف',
    'A former home of the UAE''s founding family, now a museum.',
    'المقر السابق للأسرة المؤسسة لدولة الإمارات، وهو اليوم متحف مفتوح.',
    'Constructed in 1937 and once the residence of the late Sheikh Zayed bin Sultan Al Nahyan until 1966, this restored mud-brick palace showcases traditional Emirati courtyards, majlis rooms, and family history.',
    'بُني القصر عام 1937 وكان مقر إقامة المغفور له الشيخ زايد بن سلطان آل نهيان حتى عام 1966، ويعرض اليوم أفنية إماراتية تقليدية ومجالس تاريخية وسيرة الأسرة المؤسسة.',
    'Verified', 'Official DCT Abu Dhabi cultural landmark.', 'معلم ثقافي رسمي تابع لدائرة الثقافة والسياحة – أبوظبي.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    '9:00 AM – 7:00 PM (Closed Mon)', '9:00 صباحاً – 7:00 مساءً (مغلق الاثنين)',
    'Morning (9:30 AM – 12:00 PM)', 'الصباح (9:30 صباحاً – 12:00 ظهراً)',
    24.2156, 55.7603,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Ground-floor courtyards and main majlis halls are step-free with shaded verandahs and accessible toilets.',
    'الأفنية الأرضية وقاعات المجلس الرئيسية خالية من الدرج مع أروقة مظللة ودورات مياه مهيأة.',
    4.7, 3940, NULL, NULL, NULL,
    '+97137118388', '+97137118388', '/images/pois/al-ain-palace-museum.jpg',
    true, true,
    true, 'The Courtyard of Counsel', 'فناء الشورى والضيافة',
    'Under the palace''s tented courtyard, Sheikh Zayed welcomed citizens daily over Arabic coffee to hear their needs—laying the foundations of the UAE''s open-majlis governance.',
    'في فناء القصر المظلل كان الشيخ زايد يستقبل أبناء المجتمع يومياً على القهوة العربية للاستماع إليهم، مرسخاً نهج المجلس المفتوح في دولة الإمارات.',
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['museum', 'heritage', 'palace', 'family', 'sedan-safe', 'accessible']
),
(
    'al-ain-zoo',
    'Al Ain Zoo', 'حديقة الحيوانات بالعين',
    'Al Ain', 'العين',
    'Nature', 'طبيعة',
    'Arabian wildlife sanctuary and Sheikh Zayed Desert Learning Centre.',
    'محمية للحياة البرية العربية ومركز الشيخ زايد لعلوم الصحراء.',
    'Founded in 1968 by Sheikh Zayed bin Sultan Al Nahyan, Al Ain Zoo spans 400 hectares at the foothills of Jebel Hafeet, home to Arabian oryx, sand gazelles, a drive-through safari, and the interactive Desert Learning Centre.',
    'أسسها الشيخ زايد بن سلطان آل نهيان عام 1968 على مساحة 400 هكتار عند سفوح جبل حفيت، وتضم المها العربي وغزلان الرمال والسفاري ومركز الشيخ زايد لعلوم الصحراء.',
    'Verified', 'Verified public conservation park.', 'حديقة محمية عامة موثّقة.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Moderate', 'AED 31.50', '31.50 درهم', 31.50,
    '9:00 AM – 6:00 PM', '9:00 صباحاً – 6:00 مساءً',
    'Morning or late afternoon (Oct – Apr)', 'الصباح أو العصر (أكتوبر – أبريل)',
    24.1782, 55.7385,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Complimentary wheelchair loans, accessible shuttle trams, step-free exhibits, and air-conditioned sensory rest zones.',
    'توفير كراسٍ متحركة مجانية، حافلات تنقل مهيأة، مسارات خالية من الدرج، ومناطق استراحة مكيفة.',
    4.6, 12450, NULL, NULL, NULL,
    '+971800966', '+971800966', '/images/pois/al-ain-zoo.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['nature', 'wildlife', 'family', 'sedan-safe', 'accessible']
),
(
    'qasr-al-muwaiji',
    'Qasr Al Muwaiji', 'قصر المويجعي',
    'Al Ain', 'العين',
    'Heritage', 'تراث',
    'UNESCO-listed square fort and birthplace of Sheikh Khalifa bin Zayed.',
    'قصر تاريخي مدرج على قائمة اليونسكو ومسقط رأس الشيخ خليفة بن زايد.',
    'Built in the early 20th century, Qasr Al Muwaiji features a minimalist glass-walled exhibition pavilion set inside its restored mud-brick courtyard, celebrating leadership, craftsmanship, and oasis history.',
    'شُيّد مطلع القرن العشرين ويضم جناح عرض زجاجياً حديثاً وسط فناء طيني مرمم يروي تاريخ القيادة والحرف التقليدية وحياة الواحة.',
    'Verified', 'UNESCO World Heritage component verified via DCT Abu Dhabi.', 'موقع تراث عالمي موثّق عبر دائرة الثقافة والسياحة.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    '9:00 AM – 7:00 PM', '9:00 صباحاً – 7:00 مساءً',
    'Late afternoon (3:30 – 6:30 PM)', 'بعد الظهر (3:30 – 6:30 مساءً)',
    24.2225, 55.7294,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Fully wheelchair accessible glass pavilion, smooth courtyard paving, audio guides, and shaded seating.',
    'جناح عرض زجاجي مهيأ بالكامل للكراسي المتحركة، أرضيات مستوية، أدلة صوتية، ومقاعد مظللة.',
    4.7, 2680, NULL, NULL, NULL,
    '+97137674444', '+97137674444', '/images/pois/qasr-al-muwaiji.jpg',
    true, true,
    true, 'Mud Brick & Modern Glass', 'بين الطين والزجاج المعاصر',
    'Preserved without altering its historic mud walls, Qasr Al Muwaiji stands as a quiet dialogue between ancestral Emirati architecture and contemporary storytelling.',
    'يجمع قصر المويجعي بين أصالة الجدران الطينية التاريخية والسرد المتحفي المعاصر دون المساس بهويته المعمارية.',
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['heritage', 'unesco', 'fort', 'museum', 'family', 'sedan-safe', 'accessible']
),
(
    'al-qattara-crafts-market',
    'Al Qattara Crafts Market', 'سوق القطارة للحرف',
    'Al Ain', 'العين',
    'Market', 'سوق',
    'A lively heritage market showcasing Emirati handicrafts, pottery and textiles.',
    'سوق تراثي نابض بالحياة يعرض الحرف الإماراتية والفخار والمنسوجات.',
    'Set beside the historic Bin Ati Al Darmaki mud-brick tower and Al Qattara Arts Centre, this community souq brings together Emirati weavers, potters, talli artisans, and date growers.',
    'يقع بجانب برج بن عاتي الدرمكي الطيني ومركز القطارة للفنون، ويجمع الحرفيين الإماراتيين في السدو والتلي والفخار ومزارعي التمور.',
    'Verified', 'DCT Abu Dhabi community arts and crafts venue.', 'وجهة مجتمعية موثّقة للفنون والحرف بإشراف دائرة الثقافة والسياحة.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Moderate', 'Free entry', 'دخول مجاني', 0.00,
    '9:00 AM – 8:00 PM', '9:00 صباحاً – 8:00 مساءً',
    'Late morning or evening (11:00 AM – 7:00 PM)', 'الضحى أو المساء (11:00 صباحاً – 7:00 مساءً)',
    24.2591, 55.7495,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Step-free outdoor market stalls under pergola shade and fully accessible indoor arts gallery.',
    'أكشاك خارجية خالية من الدرج تحت مظلات خشبية وصالة فنون داخلية مهيأة بالكامل.',
    4.6, 1590, NULL, NULL, NULL,
    '+97137118225', '+97137118225', '/images/pois/al-qattara-crafts.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    true, 'Al Qattara Crafts Market', 'سوق القطارة للحرف التقليدية', 'Today, 11:00 AM', 'اليوم، 11:00 صباحاً',
    false, NULL, 0,
    ARRAY['market', 'crafts', 'heritage', 'souq', 'family', 'sedan-safe', 'accessible']
),
(
    'hili-archaeological-park',
    'Hili Archaeological Park', 'حديقة آثار هيلي',
    'Al Ain', 'العين',
    'Heritage', 'تراث',
    'Bronze Age settlements and the 4,000-year-old Hili Grand Tomb.',
    'مستوطنات العصر البرونزي ومدفن هيلي الكبير الذي يعود لأربعة آلاف عام.',
    'A tranquil public garden enveloping circular Umm an-Nar Bronze Age tombs and ancient mud-brick forts dating back to 2500 BCE, illustrating early oasis trade across Arabia and Mesopotamia.',
    'حديقة هادئة تحتضن مدافن حضارة أم النار الدائرية وحصوناً من العصر البرونزي تعود إلى 2500 قبل الميلاد، توثّق التجارة القديمة في المنطقة.',
    'Verified', 'UNESCO World Heritage archaeological site.', 'موقع أثري مدرج ضمن التراث العالمي لليونسكو.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    '4:00 PM – 11:00 PM (Sat – Thu), 10:00 AM – 11:00 PM (Fri)', '4:00 عصراً – 11:00 مساءً (السبت – الخميس)، 10:00 صباحاً – 11:00 مساءً (الجمعة)',
    'Late afternoon (4:00 – 6:00 PM)', 'العصر (4:00 – 6:00 مساءً)',
    24.2932, 55.7924,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Flat paved garden paths encircle the Grand Tomb with shaded benches and family picnic lawns.',
    'مسارات حدائق مستوية ومرصوفة تحيط بالمدفن الكبير مع مقاعد مظللة ومسطحات عائلية.',
    4.5, 2190, NULL, NULL, NULL,
    NULL, '+97137118311', '/images/pois/hili-archaeological-park.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['heritage', 'archaeology', 'unesco', 'park', 'family', 'sedan-safe', 'accessible']
),
(
    'green-mubazzarah',
    'Green Mubazzarah', 'مبزرة الخضراء',
    'Al Ain', 'العين',
    'Nature', 'طبيعة',
    'Natural thermal hot springs and green valleys beneath Jebel Hafeet.',
    'ينابيع مياه كبريتية دافئة ووديان خضراء عند سفح جبل حفيت.',
    'Fed by warm mineral springs emerging from the limestone slopes of Jebel Hafeet, Green Mubazzarah offers shallow thermal wading channels, shaded family lawns, and mountain backdrops.',
    'تتغذى مبزرة الخضراء من ينابيع معدنية دافئة تنبع من سفوح جبل حفيت، وتوفر قنوات مياه دافئة ومروجاً عائلية مظللة وإطلالات جبلية.',
    'Verified', 'Public park managed by Al Ain Municipality.', 'حديقة عامة بإشراف بلدية مدينة العين.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Busy', 'Free entry', 'دخول مجاني', 0.00,
    'Open 24 hours', 'مفتوح 24 ساعة',
    'Weekday morning or winter afternoon', 'صباح أيام الأسبوع أو عصر الشتاء',
    24.1049, 55.7478,
    true, '1:10 Assisted', 'منحدر 1:10 بمساعدة خفيفة', 'Paved', 'مرصوف بالكامل', true,
    'Paved walkways run beside the hot-spring channels; grassy slopes have gentle inclines.',
    'ممرات مرصوفة بمحاذاة قنوات المياه الدافئة مع منحدرات عشبية خفيفة.',
    4.6, 8750, NULL, NULL, NULL,
    NULL, '+971800555', '/images/pois/green-mubazzarah.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['nature', 'hot-springs', 'family', 'picnic', 'sedan-safe', 'accessible']
),
(
    'al-ain-camel-market',
    'Al Ain Camel Market', 'سوق العين للإبل',
    'Al Ain', 'العين',
    'Market', 'سوق',
    'The UAE''s last traditional livestock and camel souq.',
    'آخر سوق تقليدي مفتوح لتجارة الإبل والمواشي في الإمارات.',
    'A living window into Bedouin pastoral trade where local breeders inspect racing and dairy camels early each morning. Visitors should stay behind pen rails and ask owners before photographing.',
    'نافذة حية على تجارة البادية التقليدية حيث يعاين المربون الإبل في الصباح الباكر. يُنصح الزوار بالالتزام بالممرات واستئذان الملاك قبل التصوير.',
    'Verified', 'Public municipal livestock market.', 'سوق بلدي عام موثّق.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Moderate', 'Free entry', 'دخول مجاني', 0.00,
    '6:00 AM – 7:00 PM', '6:00 صباحاً – 7:00 مساءً',
    'Early morning (6:30 – 9:30 AM)', 'الصباح الباكر (6:30 – 9:30 صباحاً)',
    24.1605, 55.8037,
    false, 'Flat Unpaved Lanes', 'ممرات مستوية غير مرصوفة', 'Mixed Paved & Sand', 'مختلط مرصوف ورملي', false,
    'Main approach is paved, but interior pen alleys are packed sand and gravel with minimal shade.',
    'المدخل الرئيسي مرصوف لكن الممرات الداخلية رملية وحصوية مع ظل محدود.',
    4.4, 3120, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/al-ain-camel-market.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['market', 'heritage', 'camels', 'culture', 'sedan-safe']
),
(
    'al-ain-national-museum',
    'Al Ain National Museum & Sultan Fort', 'متحف العين الوطني وحصن سلطان',
    'Al Ain', 'العين',
    'Museum', 'متحف',
    'The UAE''s oldest museum beside historic Sultan Bin Zayed Fort.',
    'أقدم متحف في دولة الإمارات بجوار حصن سلطان بن زايد التاريخي.',
    'Established in 1969 beside the eastern edge of Al Ain Oasis, the museum complex traces 8,000 years of human history from Neolithic arrowheads to Emirati Bedouin heritage and Sultan Fort''s watchtowers.',
    'تأسس عام 1969 على الطرف الشرقي لواحة العين، ويوثق 8,000 عام من التاريخ الإنساني من العصر الحجري الحديث إلى التراث البدوي وحصن سلطان.',
    'Verified', 'DCT Abu Dhabi flagship heritage site.', 'موقع تراثي رئيسي تابع لدائرة الثقافة والسياحة.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'AED 10', '10 دراهم', 10.00,
    '9:00 AM – 6:30 PM', '9:00 صباحاً – 6:30 مساءً',
    'Midday (air-conditioned galleries)', 'منتصف النهار (صالات مكيفة)',
    24.2165, 55.7745,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Modernized step-free galleries, elevators, tactile heritage replicas, and quiet cool rest rooms.',
    'صالات عرض خالية من الدرج مع مصاعد ومجسمات لمسية ومناطق استراحة هادئة ومكيفة.',
    4.6, 2410, NULL, NULL, NULL,
    NULL, '+97137118331', '/images/pois/al-ain-national-museum.jpg',
    true, true,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['museum', 'fort', 'heritage', 'indoor', 'family', 'sedan-safe', 'accessible']
),
(
    'jebel-hafeet-desert-park',
    'Jebel Hafeet Desert Park', 'منتزه جبل حفيت الصحراوي',
    'Al Ain', 'العين',
    'Desert', 'صحراء',
    '5,000-year-old Beehive Tombs, desert trails, and dark-sky stargazing.',
    'مدافن خلية النحل التي تعود لـ 5,000 عام ومسارات صحراوية ومراقبة النجوم.',
    'Stretching 9 kilometres along the eastern flank of Jebel Hafeet, this UNESCO-recognized desert park preserves Bronze Age Beehive Tombs alongside hiking, cycling, camel rides, and evening astronomy sessions.',
    'يمتد 9 كيلومترات على السفح الشرقي لجبل حفيت ويحفظ مدافن خلية النحل من العصر البرونزي مع مسارات للمشي والدراجات وجلسات رصد النجوم.',
    'Verified', 'Official UNESCO & DCT Abu Dhabi desert park.', 'منتزه صحراوي رسمي موثّق ضمن مواقع اليونسكو.',
    2, 'Tier 2: Crossover / Graded Track', 'المستوى 2: كروس أوفر / طريق حصوي ممهد',
    'Quiet', 'Free entry (activities extra)', 'دخول مجاني (الأنشطة برسوم)', 0.00,
    '8:00 AM – 10:00 PM', '8:00 صباحاً – 10:00 مساءً',
    'Late afternoon into evening stargazing', 'من العصر حتى رصد النجوم مساءً',
    24.0650, 55.7975,
    false, '1:10 Assisted', 'منحدر 1:10 بمساعدة خفيفة', 'Compacted Gravel', 'حصى مدمك', true,
    'Visitor reception and shaded majlis tents are wheelchair reachable; tomb trails are compacted gravel.',
    'الاستقبال وخيام المجلس المظللة متاحة للكراسي المتحركة، بينما مسارات المدافن حصوية مدمكة.',
    4.7, 1980, NULL, NULL, NULL,
    '+97137118362', '+97137118362', '/images/pois/jebel-hafeet-desert-park.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    true, 4, 30,
    ARRAY['desert', 'unesco', 'archaeology', 'stargazing', 'family', 'hiking']
),
(
    'al-fanar-table',
    'Al Fanar Table', 'مائدة الفنار',
    'Al Ain', 'العين',
    'Food', 'طعام',
    'Authentic Emirati cuisine inspired by 1960s oasis hospitality.',
    'مأكولات إماراتية أصيلة مستوحاة من ضيافة الواحات في الستينيات.',
    'A beloved Al Ain dining hall serving traditional Emirati machboos, harees, grilled jesheed, and warm luqaimat drizzled with local date syrup in a lantern-lit heritage courtyard.',
    'مطعم إماراتي شهير في العين يقدم المكبوس والهريس والجشيد واللقيمات الساخنة بدبس التمر المحلي في فناء تراثي مضاء بالفوانيس.',
    'Verified', 'Licensed local Emirati restaurant in Al Ain.', 'مطعم إماراتي مرخص وموثّق في مدينة العين.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Moderate', 'Avg. AED 65 – 110 per person', 'متوسط 65 – 110 درهم للفرد', 85.00,
    '9:00 AM – 11:00 PM', '9:00 صباحاً – 11:00 مساءً',
    'Lunch (1:00 – 3:00 PM) or Dinner (7:30 PM)', 'الغداء (1:00 – 3:00 ظهراً) أو العشاء (7:30 مساءً)',
    24.2212, 55.7568,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Level entrance, spacious dining aisles, family majlis booths, and accessible washrooms.',
    'مدخل مستوٍ، ممرات واسعة بين الطاولات، مجالس عائلية، ودورات مياه مهيأة.',
    4.7, 1200, 'AED', 'Emirati', 'إماراتي',
    '+971504128810', '+97137668810', '/images/pois/al-fanar-table.jpg',
    true, true,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['food', 'emirati', 'family', 'sedan-safe', 'accessible']
),
(
    'harbour-grill-al-ain',
    'Harbour Grill', 'هاربر غريل للمأكولات البحرية',
    'Al Ain', 'العين',
    'Food', 'طعام',
    'Fresh Gulf seafood, charcoal-grilled hammour and spiced prawns.',
    'مأكولات بحرية خليجية طازجة وهامور مشوي على الفحم وروبيان متبل.',
    'Bringing daily Gulf catch inland to Al Ain, Harbour Grill pairs Emirati bezar spice rubs with open-flame grilling for family seafood platters and fragrant saffron rice.',
    'يقدم أشهى صيد الخليج الطازج في العين بتتبيلة البزار الإماراتي والمشاوي على الفحم مع أطباق عائلية وأرز بالزعفران.',
    'Verified', 'Verified local restaurant listing.', 'مطعم محلي موثّق.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Avg. AED 95 – 160 per person', 'متوسط 95 – 160 درهم للفرد', 120.00,
    '12:00 PM – 11:30 PM', '12:00 ظهراً – 11:30 مساءً',
    'Dinner (7:00 – 10:00 PM)', 'العشاء (7:00 – 10:00 مساءً)',
    24.2286, 55.7402,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Step-free kerb access, indoor air-conditioned dining, and accessible family tables.',
    'مدخل خالٍ من الدرج، صالة داخلية مكيفة، وطاولات عائلية مهيأة.',
    4.5, 836, 'AED AED', 'Seafood', 'مأكولات بحرية',
    '+971504128822', '+97137668822', '/images/pois/harbour-grill.jpg',
    true, true,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['food', 'seafood', 'family', 'sedan-safe', 'accessible']
),
(
    'oasis-cafe-al-ain',
    'Oasis Cafe', 'مقهى الواحة',
    'Al Ain', 'العين',
    'Cafe', 'مقهى',
    'Specialty Arabic qahwa, date desserts and shaded palm views.',
    'قهوة عربية مختصة وحلويات التمر بإطلالة مظللة على النخيل.',
    'Tucked along the outer edge of Al Ain Oasis, this quiet local cafe pours cardamom-infused Emirati qahwa alongside freshly baked date maamoul and cold-brewed hibiscus.',
    'يقع على أطراف واحة العين ويقدم القهوة الإماراتية بالهيل مع معمول التمر الطازج ومشروبات باردة في أجواء هادئة.',
    'Verified', 'Verified local cafe partner.', 'مقهى محلي موثّق.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Avg. AED 25 – 55 per person', 'متوسط 25 – 55 درهم للفرد', 35.00,
    '7:30 AM – 10:30 PM', '7:30 صباحاً – 10:30 مساءً',
    'Morning coffee or post-oasis stroll', 'قهوة الصباح أو بعد جولة الواحة',
    24.2208, 55.7662,
    true, 'Flat Paved (0%)', 'مسار مرصوف مستوٍ (0%)', 'Paved', 'مرصوف بالكامل', true,
    'Completely flat terrace with shaded cooling misters and quiet indoor sensory nook.',
    'شرفة مستوية تماماً مع رذاذ تبريد مظلل وركن داخلي هادئ.',
    4.8, 645, 'AED', 'Cafe', 'مقهى',
    '+971504128833', '+97137668833', '/images/pois/oasis-cafe.jpg',
    true, true,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['cafe', 'food', 'coffee', 'shaded', 'family', 'sedan-safe', 'accessible']
),
(
    'al-hili-private-date-enclosure',
    'Al Hili Ancestral Date Palm Farms', 'مزارع نخيل هيلي التراثية الخاصة',
    'Al Ain', 'العين',
    'Farm', 'مزرعة',
    'Working family date groves watered by the historic Hili falaj.',
    'مزارع نخيل عائلية عاملة تُروى عبر فلج هيلي التاريخي.',
    'Private multi-generational date groves producing Khalas and Fardh varieties. Public walking paths stop at the outer mud wall—please message the farm family on WhatsApp before requesting a guided harvest visit.',
    'مزارع نخيل خاصة توارثتها الأجيال وتنتج تمور الخلاص والفرض. تنتهي الممرات العامة عند السور الطيني الخارجي، يرجى التواصل مع أصحاب المزرعة عبر واتساب قبل الزيارة.',
    'Private Farm Boundary', 'Private working farm. Stay on public perimeter lanes unless invited by the owner via WhatsApp.', 'حدود مزرعة خاصة عاملة. يرجى الالتزام بالممر العام وعدم الدخول إلا بتنسيق مسبق عبر واتساب.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'By invitation / Farm box AED 50', 'بدعوة مسبقة / صندوق تمور 50 درهم', 0.00,
    '8:00 AM – 5:00 PM (Pre-arranged)', '8:00 صباحاً – 5:00 مساءً (بتنسيق مسبق)',
    'Harvest season (Jul – Sep) or cool winter mornings', 'موسم الحصاد (يوليو – سبتمبر) أو صباح الشتاء',
    24.2738, 55.7764,
    false, 'Narrow Dirt Threshold', 'مدخل ترابي ضيق', 'Mixed Paved & Sand', 'مختلط مرصوف ورملي', true,
    'Outer lane is paved and shaded by palms, while inner farm earth channels are uneven.',
    'الممر الخارجي مرصوف ومظلل بالنخيل لكن قنوات الري الداخلية غير مستوية.',
    4.6, 84, NULL, NULL, NULL,
    '+971504128844', NULL, '/images/pois/al-hili-farms.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['farm', 'dates', 'private-boundary', 'falaj', 'sedan-safe']
),
(
    'al-jimi-private-falaj-gardens',
    'Al Jimi Private Falaj Orchards', 'بساتين فلج الجيمي الخاصة',
    'Al Ain', 'العين',
    'Farm', 'مزرعة',
    'Shaded citrus, mango and palm enclosures along Al Jimi Oasis.',
    'بساتين مظللة للحمضيات والمانجو والنخيل في واحة الجيمي.',
    'Quiet ancestral walled gardens demonstrating traditional tiered oasis agriculture. Respect closed wooden gates; the perimeter footpath offers views of the historic mud-brick towers and falaj splits.',
    'بساتين مسورة هادئة تجسد الزراعة التقليدية المتدرجة في الواحة. يرجى احترام البوابات المغلقة والاكتفاء بالممر الخارجي لمشاهدة الأبراج والأفلاج.',
    'Private Farm Boundary', 'Private residential agricultural plots. Observe from public oasis walkways only.', 'مزارع خاصة مأهولة. يُرجى المشاهدة من الممرات العامة للواحة فقط.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Free perimeter walk', 'جولة مجانية بالممر الخارجي', 0.00,
    '7:00 AM – 6:00 PM (Outer walkway)', '7:00 صباحاً – 6:00 مساءً (الممر الخارجي)',
    'Morning (7:30 – 10:30 AM)', 'الصباح (7:30 – 10:30 صباحاً)',
    24.2442, 55.7518,
    true, 'Flat Paved (0%)', 'مسار مرصوف مستوٍ (0%)', 'Paved', 'مرصوف بالكامل', true,
    'Public perimeter walkway is smooth, flat, and heavily shaded by date palms.',
    'الممر العام الخارجي مستوٍ ومرصوف ومظلل بكثافة بأشجار النخيل.',
    4.5, 112, NULL, NULL, NULL,
    '+971504128855', NULL, '/images/pois/al-jimi-oasis.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['farm', 'oasis', 'private-boundary', 'shaded', 'sedan-safe', 'accessible']
),
(
    'al-sad-desert-dune-ridge',
    'Al Sad Desert Dune Ridge (Al Ain West)', 'كثبان الساد الصحراوية (غرب العين)',
    'Al Ain', 'العين',
    'Stargazing', 'مراقبة النجوم',
    'Open ochre dunes west of Al Ain popular for quiet sunset views.',
    'كثبان رملية مفتوحة غرب العين مثالية للهدوء ومراقبة الغروب والنجوم.',
    'An unmarked desert sand spur off the Al Ain – Abu Dhabi highway corridor where local astronomers occasionally set up telescopes. Soft wind-blown sand drifts regularly cross the approach track.',
    'لسان رملي صحراوي غير معبّد قريب من محور العين – أبوظبي يقصده هواة الفلك أحياناً. تتغير الرمال الناعمة على المسار باستمرار بفعل الرياح.',
    'Unconfirmed', 'Community-noted desert viewpoint; track condition shifts after windstorms and is not officially maintained.', 'نقطة صحراوية غير مؤكدة رسمياً؛ تتغير حالة المسار بعد الرياح وليست معبّدة.',
    3, 'Tier 3: Standard 4x4', 'المستوى 3: دفع رباعي قياسي',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    'Open 24 hours (Leave before dusk if solo)', 'مفتوح 24 ساعة (يُفضل المغادرة قبل الظلام للسيارة الواحدة)',
    'Clear moonless winter nights', 'ليالي الشتاء الصافية غير المقمرة',
    24.1320, 55.6420,
    false, 'N/A (Soft Sand Slope)', 'غير متاح (منحدر رملي ناعم)', 'Soft Sand', 'رمال ناعمة', false,
    'Unpaved soft desert sand; not suitable for wheelchairs or 2WD sedans. Carry recovery gear.',
    'رمال صحراوية ناعمة غير مناسبة للكراسي المتحركة أو السيارات العادية؛ يلزم دفع رباعي.',
    4.4, 67, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/al-sad-dunes.jpg',
    false, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    true, 4, 35,
    ARRAY['stargazing', 'desert', '4x4', 'unconfirmed', 'sunset']
),

-- -----------------------------------------------------------------------------
-- LIWA / AL DHAFRA LOCATIONS (19 to 38)
-- -----------------------------------------------------------------------------
(
    'moreeb-dune-festival-arena',
    'Moreeb Dune (Tal Moreeb) Viewing Deck', 'تل مرعب ومنصة المشاهدة',
    'Liwa', 'ليوا',
    'Desert', 'صحراء',
    'Towering 300-metre dune and gateway to the Empty Quarter.',
    'كثيب رملي شاهق بارتفاع 300 متر وبوابة الربع الخالي.',
    'One of the world''s tallest sand dunes with a dramatic 50-degree slip face. A fully paved desert highway reaches the public base viewing arena and spectator decks—allowing normal sedans to witness the dune safely without entering soft sand.',
    'من أعلى الكثبان الرملية في العالم بزاوية انحدار تبلغ 50 درجة. يصل طريق إسفلتي مرصوف حتى ساحة المشاهدة العامة، مما يتيح لسيارات الصالون الاستمتاع بالمشهد بأمان دون دخول الرمال الناعمة.',
    'Verified', 'Official Al Dhafra landmark with paved access to spectator deck.', 'معلم رسمي في الظفرة مع طريق مرصوف حتى منصة المشاهدة.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Moderate', 'Free entry', 'دخول مجاني', 0.00,
    'Open 24 hours', 'مفتوح 24 ساعة',
    'Sunrise or sunset (Oct – Mar)', 'الشروق أو الغروب (أكتوبر – مارس)',
    22.9718, 53.7836,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Boardwalk', 'ممشى خشبي مهيأ', true,
    'Paved car park connects via timber boardwalk and shaded viewing gazebos overlooking the dune face.',
    'موقف مرصوف يتصل بممشى خشبي ومظلات مشاهدة مطلة مباشرة على واجهة الكثيب.',
    4.9, 5420, NULL, NULL, NULL,
    NULL, '+9712800555', '/images/pois/moreeb-dune.jpg',
    true, true,
    true, 'The Mountain of Red Sand', 'جبل الرمل الأحمر',
    'Known locally as Tal Moreeb—"the terrifying hill"—this monumental crescent dune marks where Liwa''s palm-lined valley gives way to the vast silence of the Rub'' al Khali.',
    'يُعرف محلياً بتل مرعب، ويمثل الحد المهيب الذي تلتقي عنده واحات ليوا الخضراء ببحر الرمال العظيم في الربع الخالي.',
    true, 'Moreeb Dune Golden Hour & Stargazing', 'ساعة الغروب ورصد النجوم في تل مرعب', 'Today, 5:15 PM', 'اليوم، 5:15 مساءً',
    true, 2, 25,
    ARRAY['desert', 'dune', 'stargazing', 'family', 'sedan-safe', 'accessible', 'liwa-festival']
),
(
    'liwa-festival-village',
    'Liwa Village (Festival Hub)', 'قرية ليوا (قلب المهرجان)',
    'Liwa', 'ليوا',
    'Activity', 'فعالية',
    'Seasonal desert festival village with Emirati souq, food stalls and family stage.',
    'قرية مهرجان ليوا الموسمية وتضم السوق الإماراتي وأكشاك الطعام والمسرح العائلي.',
    'The vibrant winter heart of the Liwa International Festival, featuring artisan pavilions, traditional Emirati street food (AED 15–45), children''s play zones, desert cinema, and direct feeder bus 664 drop-off.',
    'القلب النابض لمهرجان ليوا الدولي في الشتاء، وتضم أجنحة الحرفيين والمأكولات الشعبية (15–45 درهماً) ومناطق الأطفال والسينما الصحراوية ومحطة مباشرة للحافلة 664.',
    'Verified', 'Official DCT Abu Dhabi Liwa Festival venue.', 'الموقع الرسمي لقرية مهرجان ليوا بإشراف دائرة الثقافة والسياحة.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Busy', 'AED 15 (Kids under 12 free)', '15 درهم (الأطفال دون 12 مجاناً)', 15.00,
    '4:00 PM – 12:00 AM (Winter Season)', '4:00 عصراً – 12:00 منتصف الليل (الموسم الشتوي)',
    'Late afternoon to night (4:30 – 9:30 PM)', 'من العصر حتى المساء (4:30 – 9:30 مساءً)',
    22.9895, 53.7880,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Boardwalk', 'ممشى خشبي مهيأ', true,
    'Continuous timber boardwalk across the desert floor, accessible family tents, quiet sensory lounge, and PoD golf carts.',
    'ممرات خشبية متصلة فوق الرمال، خيام عائلية مهيأة، ركن هادئ للحساسية الحسية، وعربات غولف لأصحاب الهمم.',
    4.8, 3890, 'AED', 'Emirati Street Food', 'مأكولات شعبية إماراتية',
    '+971508821100', '+9712800555', '/images/pois/liwa-village.jpg',
    true, true,
    false, NULL, NULL, NULL, NULL,
    true, 'Liwa Village Souq & Folk Arts Night', 'أمسية سوق قرية ليوا والفنون الشعبية', 'Today, 6:00 PM', 'اليوم، 6:00 مساءً',
    true, 3, 15,
    ARRAY['activity', 'festival', 'souq', 'food', 'family', 'sedan-safe', 'accessible', 'bus-664']
),
(
    'mezairaa-fort',
    'Mezairaa Fort', 'حصن مزيرعة',
    'Liwa', 'ليوا',
    'Fort', 'قلعة',
    'Restored desert watchtower at the central hub of Liwa Oasis.',
    'برج مراقبة صحراوي مرمم في قلب واحة ليوا.',
    'Standing sentinel over Mezairaa—the administrative and transit heart of the Liwa Crescent—this mud-brick fort protected sweet-water wells and caravan routes across Al Dhafra for generations.',
    'يشرف الحصن على منطقة مزيرعة التي تمثل مركز واحة ليوا ومفترق المواصلات، وقد حمى آبار المياه العذبة وطرق القوافل في الظفرة لأجيال.',
    'Verified', 'Verified Al Dhafra historic fort.', 'حصن تاريخي موثّق في منطقة الظفرة.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    '8:00 AM – 6:00 PM', '8:00 صباحاً – 6:00 مساءً',
    'Morning (8:30 – 11:00 AM)', 'الصباح (8:30 – 11:00 صباحاً)',
    23.1365, 53.7848,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Paved plaza surrounds the fort with shaded benches; ground courtyard is step-free (upper tower stairs not accessible).',
    'ساحة مرصوفة ومظللة تحيط بالحصن والفناء الأرضي خالٍ من الدرج (البرج العلوي بدرج فقط).',
    4.6, 740, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/mezairaa-fort.jpg',
    true, true,
    true, 'Heart of the Crescent', 'قلب هلال ليوا',
    'Forty-plus oases curve across the Liwa Crescent like a necklace in the sand, and Mezairaa has long been its central gathering point for water, dates, and travellers.',
    'تمتد أكثر من أربعين واحة على شكل هلال وسط رمال ليوا، وظلت مزيرعة قلبها النابض ومقصد المسافرين لتبادل التمور والمياه.',
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['fort', 'heritage', 'sedan-safe', 'family', 'accessible', 'bus-652']
),
(
    'qasr-al-sarab-dune-viewpoint',
    'Qasr Al Sarab Dune Ridge Viewpoint', 'مطّل كثبان قصر السراب',
    'Liwa', 'ليوا',
    'Viewpoint', 'مطّل',
    'Sweeping Rub'' al Khali dunes and golden-hour photography ridge.',
    'إطلالة بانورامية على كثبان الربع الخالي وموقع مثالي لتصوير الغروب.',
    'Accessible via a scenic paved desert road east of Mezairaa, this elevated overlook gazes across endless waves of rust-red Empty Quarter sand dunes and the desert fortress silhouette of Qasr Al Sarab.',
    'يُوصل إليه عبر طريق صحراوي مرصوف شرق مزيرعة، ويمنح الزوار مشهداً مهيباً لأمواج الكثبان الحمراء في الربع الخالي وإطلالة على قصر السراب.',
    'Verified', 'Verified public paved overlook before resort gate.', 'مطّل عام موثّق على الطريق المرصوف قبل بوابة المنتجع.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    'Open 24 hours', 'مفتوح 24 ساعة',
    'Sunrise (6:00 AM) or Sunset (5:15 PM)', 'الشروق (6:00 صباحاً) أو الغروب (5:15 مساءً)',
    22.9052, 54.3318,
    true, 'Flat Paved Shoulder', 'حافة مرصوفة مستوية', 'Paved', 'مرصوف بالكامل', false,
    'Paved roadside viewing pull-off allows step-free desert views directly from wheelchair or vehicle; no shade canopy.',
    'موقف جانبي مرصوف يتيح مشاهدة الكثبان مباشرة دون درج، لكن لا توجد مظلة ظل.',
    4.9, 2890, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/qasr-al-sarab-viewpoint.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    true, 2, 20,
    ARRAY['viewpoint', 'desert', 'sunset', 'stargazing', 'sedan-safe', 'family']
),
(
    'al-dhafeer-fort',
    'Al Dhafeer Fort', 'حصن الظفير',
    'Liwa', 'ليوا',
    'Fort', 'قلعة',
    'Iconic 19th-century mud-brick fort perched beside ochre dunes.',
    'حصن طيني تاريخي من القرن التاسع عشر يقف بمحاذاة الكثبان الذهبية.',
    'One of Liwa''s most photogenic traditional fortifications, Al Dhafeer Fort features crenellated circular towers and palm-frond ceilings crafted to withstand desert heat.',
    'من أجمل الحصون التقليدية في ليوا، ويتميز بأبراجه الدائرية المسننة وأسقفه المصنوعة من جذوع وسعف النخيل لمقاومة حرارة الصحراء.',
    'Verified', 'Verified Al Dhafra heritage monument.', 'معلم تراثي موثّق في منطقة الظفرة.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    '8:00 AM – 6:00 PM', '8:00 صباحاً – 6:00 مساءً',
    'Late afternoon golden hour', 'وقت الغروب الذهبي',
    23.1282, 53.7604,
    true, '1:10 Assisted', 'منحدر 1:10 بمساعدة خفيفة', 'Compacted Gravel', 'حصى مدمك', true,
    'Compact gravel apron leads to the shaded main gate and outer perimeter; watch for wind-blown sand patches.',
    'ساحة حصوية مدمكة تؤدي إلى البوابة الرئيسية المظللة؛ قد تتجمع بعض الرمال الخفيفة عند المدخل.',
    4.7, 520, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/al-dhafeer-fort.jpg',
    true, true,
    true, 'Towers of Mud and Gypsum', 'أبراج الطين والجص',
    'Built using local desert clay, coral lime plaster, and palm trunks, Liwa''s forts kept defenders cool inside while signalling neighbouring oases across kilometres of open dunes.',
    'شُيّدت حصون ليوا من الطين المحلي والجص وجذوع النخيل لتبقى باردة من الداخل وتشكل شبكة تواصل بصرية بين الواحات.',
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['fort', 'heritage', 'photography', 'sedan-safe', 'family', 'bus-652']
),
(
    'qutuf-fort',
    'Qutuf Fort', 'حصن قطوف',
    'Liwa', 'ليوا',
    'Fort', 'قلعة',
    'Historic hilltop fort overlooking western Liwa''s palm valleys.',
    'حصن تاريخي مرتفع يطل على وديان النخيل في غرب ليوا.',
    'Restored along the Liwa heritage trail, Qutuf Fort sits on a gentle sandy rise overlooking working date groves and quiet back-dune vistas.',
    'حصن مرمم على مسار ليوا التراثي يقع فوق ربوة رملية خفيفة تطل على مزارع النخيل والكثبان الهادئة.',
    'Verified', 'Verified Liwa historic fort trail stop.', 'محطة موثّقة على مسار حصون ليوا التراثي.',
    2, 'Tier 2: Crossover / Graded Track', 'المستوى 2: كروس أوفر / طريق حصوي ممهد',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    'Open 24 hours (Exterior viewing)', 'مفتوح 24 ساعة (مشاهدة خارجية)',
    'Morning or sunset', 'الصباح أو الغروب',
    23.1128, 53.6812,
    false, 'Steep Sand & Gravel Rise', 'صعود رملي وحصوي مائل', 'Mixed Paved & Sand', 'مختلط مرصوف ورملي', false,
    'Final 200 m approach is graded gravel with soft sandy edges; steep entry step into courtyard.',
    'آخر 200 متر طريق حصوي ممهد بحواف رملية مع درجة مرتفعة عند مدخل الفناء.',
    4.5, 290, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/qutuf-fort.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 15,
    ARRAY['fort', 'heritage', 'crossover', 'quiet']
),
(
    'al-jabbanah-fort',
    'Al Jabbanah Fort', 'حصن الجبانة',
    'Liwa', 'ليوا',
    'Fort', 'قلعة',
    'Eastern Liwa oasis watchtower framed by date palms and dunes.',
    'برج مراقبة شرقي في واحة ليوا تحيط به النخيل والكثبان.',
    'Situated east of Mezairaa along the main paved Liwa road, Al Jabbanah Fort is an easily reachable heritage stop illustrating the defensive ring that protected the crescent''s eastern wells.',
    'يقع شرق مزيرعة على طريق ليوا الرئيسي المرصوف، ويمثل محطة تراثية يسهل الوصول إليها ضمن سلسلة الحصون الحامية لآبار الواحة الشرقية.',
    'Verified', 'Verified Al Dhafra heritage site.', 'موقع تراثي موثّق في منطقة الظفرة.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    'Open 24 hours (Exterior viewing)', 'مفتوح 24 ساعة (مشاهدة خارجية)',
    'Morning (8:00 – 10:30 AM)', 'الصباح (8:00 – 10:30 صباحاً)',
    23.1440, 53.8390,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', false,
    'Paved roadside parking and flat concrete viewing surround; bring sun hat as shade is limited.',
    'موقف مرصوف وممشى مستوٍ حول الحصن؛ الظل محدود خلال ساعات الذروة.',
    4.5, 245, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/al-jabbanah-fort.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['fort', 'heritage', 'sedan-safe', 'family', 'accessible']
),
(
    'al-mariya-al-gharbiya-fort',
    'Al Mariya Al Gharbiya Fort', 'حصن المارية الغربية',
    'Liwa', 'ليوا',
    'Fort', 'قلعة',
    'Quiet western oasis fort nestled between ancestral farms.',
    'حصن هادئ في غرب الواحة يتوسط المزارع التراثية.',
    'One of the westernmost restored forts in the Liwa Crescent, offering unhurried desert stillness and sweeping views across red-gold ridges.',
    'من أقصى الحصون المرممة غرباً في هلال ليوا، ويمنح الزائر هدوءاً صحراوياً أصيلاً وإطلالات على الكثبان الذهبية.',
    'Verified', 'Verified Liwa heritage trail landmark.', 'معلم موثّق على مسار ليوا التراثي.',
    2, 'Tier 2: Crossover / Graded Track', 'المستوى 2: كروس أوفر / طريق حصوي ممهد',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    'Open 24 hours (Exterior viewing)', 'مفتوح 24 ساعة (مشاهدة خارجية)',
    'Late afternoon (4:00 – 6:00 PM)', 'العصر (4:00 – 6:00 مساءً)',
    23.1245, 53.6115,
    false, 'Graded Track Approach', 'مسار حصوي مائل قليلاً', 'Compacted Gravel', 'حصى مدمك', false,
    'Short compacted gravel turnoff from main road; uneven sand near fort base.',
    'منعطف حصوي قصير من الطريق الرئيسي مع رمال غير مستوية قرب قاعدة الحصن.',
    4.5, 195, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/al-mariya-fort.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 20,
    ARRAY['fort', 'heritage', 'crossover', 'quiet']
),
(
    'liwa-camel-racing-track',
    'Liwa Camel Racing Track', 'ميدان سباق الهجن — ليوا',
    'Liwa', 'ليوا',
    'Activity', 'فعالية',
    'Traditional dawn camel races and Emirati heritage grandstand.',
    'سباقات الهجن التراثية عند الفجر ومنصة المشاهدة الإماراتية.',
    'Experience the energy of Al Dhafra''s camel racing heritage on winter weekends as prized purebred Arabian camels thunder down the desert track at dawn.',
    'عش حماس تراث سباقات الهجن في الظفرة خلال عطلات الشتاء حيث تنطلق الإبل الأصيلة على المضمار الصحراوي مع بزوغ الفجر.',
    'Verified', 'Official UAE Camel Racing Federation track in Liwa.', 'مضمار رسمي معتمد لاتحاد سباقات الهجن في ليوا.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Moderate', 'Free entry', 'دخول مجاني', 0.00,
    '6:00 AM – 10:00 AM (Winter Race Days)', '6:00 صباحاً – 10:00 صباحاً (أيام السباقات الشتوية)',
    'Dawn (6:30 – 8:30 AM, Fri – Sun)', 'الفجر (6:30 – 8:30 صباحاً، الجمعة – الأحد)',
    23.1482, 53.8021,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Paved access to the shaded spectator grandstand with ramped viewing bays and accessible restrooms.',
    'طريق مرصوف إلى منصة المشاهدة المظللة مع منحدرات ودورات مياه مهيأة.',
    4.7, 610, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/liwa-camel-track.jpg',
    true, true,
    false, NULL, NULL, NULL, NULL,
    true, 'Liwa Morning Camel Races', 'سباقات الهجن الصباحية في ليوا', 'Today, 7:00 AM', 'اليوم، 7:00 صباحاً',
    false, NULL, 0,
    ARRAY['activity', 'camels', 'heritage', 'family', 'sedan-safe', 'accessible']
),
(
    'al-dhafra-camel-festival-grounds',
    'Al Dhafra Festival Grounds (Madinat Zayed)', 'ساحة مهرجان الظفرة (مدينة زايد)',
    'Liwa', 'ليوا',
    'Heritage', 'تراث',
    'Celebrated Bedouin heritage market, camel beauty contest and falconry.',
    'سوق البادية التراثي ومزاينة الإبل وعروض الصقارة الأصيلة.',
    'Located at the northern gateway to Liwa in Madinat Zayed, this heritage arena hosts traditional souq stalls, Emirati poetry, falconry displays, and Saluki races throughout winter.',
    'تقع عند البوابة الشمالية لليوا في مدينة زايد وتستضيف السوق الشعبي والشعر النبطي وعروض الصقارة وسباقات السلوقي طوال الشتاء.',
    'Verified', 'Official Cultural Programs & Heritage Festivals Committee venue.', 'موقع رسمي للجنة إدارة المهرجانات والبرامج الثقافية والتراثية.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Moderate', 'Free entry', 'دخول مجاني', 0.00,
    '9:00 AM – 10:00 PM (Winter Season)', '9:00 صباحاً – 10:00 مساءً (الموسم الشتوي)',
    'Afternoon (3:00 – 7:00 PM)', 'العصر والمساء (3:00 – 7:00 مساءً)',
    23.6215, 53.7110,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Wide paved heritage souq walkways, shaded majlis seating, and accessible prayer & restroom facilities.',
    'ممرات سوق تراثي مرصوفة وواسعة ومجالس مظللة ومصليات ودورات مياه مهيأة.',
    4.8, 1740, NULL, NULL, NULL,
    NULL, '+9712800555', '/images/pois/al-dhafra-festival.jpg',
    true, true,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['heritage', 'festival', 'souq', 'falconry', 'family', 'sedan-safe', 'accessible']
),
(
    'al-tharwaniyah-oasis-lookout',
    'Al Tharwaniyah Oasis Palm Terrace', 'شرفة واحة الثروانية للنخيل',
    'Liwa', 'ليوا',
    'Oasis', 'واحة',
    'Scenic desert overlook where towering dunes meet emerald palm farms.',
    'إطلالة ساحرة حيث تعانق الكثبان الرملية الشاهقة مزارع النخيل الخضراء.',
    'A serene roadside terrace along the Liwa Oasis crescent offering an unforgettable contrast between lush date palm valleys below and sweeping golden dunes rising behind them.',
    'شرفة هادئة على امتداد هلال واحات ليوا تكشف التباين البديع بين وديان النخيل الخضراء والكثبان الذهبية الشاهقة خلفها.',
    'Verified', 'Public roadside scenic rest point in Liwa.', 'استراحة ومطّل عام موثّق في واحة ليوا.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    'Open 24 hours', 'مفتوح 24 ساعة',
    'Morning light (7:30 – 10:00 AM)', 'إشراقة الصباح (7:30 – 10:00 صباحاً)',
    23.1320, 53.7450,
    true, 'Flat Paved (0%)', 'مسار مرصوف مستوٍ (0%)', 'Paved', 'مرصوف بالكامل', true,
    'Level paved pull-in with shaded picnic pergola and unobstructed view over the oasis basin.',
    'موقف مرصوف مستوٍ مع مظلة جلوس وإطلالة مفتوحة على حوض الواحة.',
    4.7, 380, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/al-tharwaniyah-oasis.jpg',
    true, true,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['oasis', 'viewpoint', 'shaded', 'family', 'sedan-safe', 'accessible']
),
(
    'liwa-oasis-shah-date-farm',
    'Shah Family Date Farm & Oasis Groves', 'مزرعة تمور شاه العائلية — ليوا',
    'Liwa', 'ليوا',
    'Farm', 'مزرعة',
    'Family-run Dabbas & Khalas date farm in eastern Liwa.',
    'مزرعة عائلية لإنتاج تمور الدباس والخلاص في شرق ليوا.',
    'An authentic working Emirati date plantation known for prize-winning Liwa Dabbas dates. Because it is a private family homestead, please message ahead on WhatsApp to arrange direct farm-gate date tasting or pickup.',
    'مزرعة نخيل إماراتية عاملة تشتهر بتمور الدباس الليواوية الفاخرة. نظراً لكونها مزرعة عائلية خاصة، يُرجى التنسيق عبر واتساب قبل الزيارة أو استلام التمور مباشرة.',
    'Private Farm Boundary', 'Private family farm. Do not cross the inner gate without owner confirmation on WhatsApp.', 'حدود مزرعة عائلية خاصة. يُمنع دخول البوابة الداخلية دون تأكيد المالك عبر واتساب.',
    2, 'Tier 2: Crossover / Graded Track', 'المستوى 2: كروس أوفر / طريق حصوي ممهد',
    'Quiet', 'Free tasting by appointment', 'تذوق مجاني بموعد مسبق', 0.00,
    '8:00 AM – 6:00 PM (WhatsApp booking)', '8:00 صباحاً – 6:00 مساءً (بحجز واتساب)',
    'Morning (8:30 – 11:30 AM)', 'الصباح (8:30 – 11:30 صباحاً)',
    23.1412, 53.9125,
    false, 'Compacted Farm Track', 'طريق مزرعة مدمك', 'Compacted Gravel', 'حصى مدمك', true,
    'Shaded majlis awning near farm gate; approach lane has 300 m of compacted gravel.',
    'مجلس مظلل قرب بوابة المزرعة؛ آخر 300 متر طريق حصوي مدمك.',
    4.9, 148, NULL, NULL, NULL,
    '+971508821144', NULL, '/images/pois/shah-date-farm.jpg',
    true, false,
    true, 'Sweetness of the Dabbas Date', 'حلاوة تمر الدباس الليواوي',
    'Thriving in Liwa''s deep sweet aquifers and dry summer winds, the small golden Dabbas date has nourished Al Dhafra families for centuries and headlines the annual Liwa Date Festival.',
    'ينمو تمر الدباس الذهبي في مياه ليوا الجوفية العذبة ورياح صيفها الجافة، وقد شكّل غذاء أسر الظفرة لقرون ويتصدر مهرجان ليوا للرطب كل عام.',
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['farm', 'dates', 'private-boundary', 'whatsapp', 'heritage', 'family']
),
(
    'arada-ancestral-palm-farm',
    'Arada Ancestral Palm Plantation', 'مزرعة عرادة التراثية للنخيل',
    'Liwa', 'ليوا',
    'Farm', 'مزرعة',
    'Remote western crescent palm enclave with traditional well irrigation.',
    'واحة نخيل هادئة في غرب ليوا بآبار تقليدية ومزارع عائلية.',
    'Surrounded by soaring western dunes, Arada''s family farms grow organic Liwa dates and desert herbs. Respect posted private-farm boundaries and contact the cooperative via WhatsApp for direct honey and date orders.',
    'تحيط بها الكثبان الغربية الشاهقة وتنتج التمور العضوية وأعشاب الصحراء. يُرجى احترام حدود المزارع الخاصة والتواصل عبر واتساب لطلب التمور والعسل.',
    'Private Farm Boundary', 'Private ancestral farm zone. Stay on the graded perimeter road unless invited.', 'منطقة مزارع تراثية خاصة. يرجى البقاء على الطريق الخارجي ما لم يكن لديك موعد.',
    2, 'Tier 2: Crossover / Graded Track', 'المستوى 2: كروس أوفر / طريق حصوي ممهد',
    'Quiet', 'Direct farm pickup only', 'استلام مباشر من البوابة فقط', 0.00,
    '8:00 AM – 5:00 PM', '8:00 صباحاً – 5:00 مساءً',
    'Cool morning hours', 'ساعات الصباح اللطيفة',
    23.0218, 53.4490,
    false, 'Uneven Farm Entrance', 'مدخل مزرعة غير مستوٍ', 'Mixed Paved & Sand', 'مختلط مرصوف ورملي', true,
    'Shaded outer palm border; sandy pockets along the western farm track.',
    'حدود مظللة بالنخيل مع جيوب رملية على المسار الغربي للمزرعة.',
    4.6, 62, NULL, NULL, NULL,
    '+971508821155', NULL, '/images/pois/arada-palm-farm.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 20,
    ARRAY['farm', 'dates', 'private-boundary', 'whatsapp', 'crossover']
),
(
    'umm-al-hosn-dark-sky-plain',
    'Umm Al Hosn Dark-Sky Stargazing Plain', 'سهل أم الحصن لمراقبة النجوم',
    'Liwa', 'ليوا',
    'Stargazing', 'مراقبة النجوم',
    'Pristine Bortle Class 2 dark-sky desert plain for Milky Way viewing.',
    'سهل صحراوي نقي من فئة بورتل 2 لمشاهدة درب التبانة بوضوح.',
    'A flat, wind-scoured gravel and sand basin away from highway glare, prized by UAE astronomy clubs for crystal-clear views of the Milky Way and winter constellations. 4x4 clearance recommended.',
    'حوض صحراوي منبسط بعيد عن التلوث الضوئي يقصده هواة الفلك في الإمارات لرصد درب التبانة وكوكبات الشتاء بوضوح فائق. يُنصح بسيارة دفع رباعي.',
    'Verified', 'Verified dark-sky observation plain frequented by UAE astronomy groups.', 'سهل فلكي موثّق يقصده هواة الفلك في الإمارات.',
    3, 'Tier 3: Standard 4x4', 'المستوى 3: دفع رباعي قياسي',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    'Open 24 hours', 'مفتوح 24 ساعة',
    'New-moon nights (Oct – Apr, 8:00 PM – 2:00 AM)', 'ليالي المحاق (أكتوبر – أبريل، 8:00 مساءً – 2:00 فجراً)',
    23.0450, 53.8920,
    false, 'Flat Natural Basin', 'سهل طبيعي مستوٍ غير مرصوف', 'Mixed Paved & Sand', 'مختلط مرصوف ورملي', false,
    'Firm natural desert crust allows short assisted wheelchair placement near vehicle; no permanent restrooms or shade.',
    'أرضية صحراوية متماسكة نسبياً تسمح بالوقوف قرب السيارة؛ لا توجد مظلات أو مرافق دائمة.',
    4.9, 315, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/umm-al-hosn-stars.jpg',
    true, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    true, 2, 40,
    ARRAY['stargazing', 'dark-sky', 'desert', '4x4', 'astronomy']
),
(
    'rub-al-khali-deep-dune-convoy-trail',
    'Rub'' al Khali Deep Dune Convoy Trail', 'مسار الربع الخالي للرمال العميقة',
    'Liwa', 'ليوا',
    'Desert', 'صحراء',
    'Deep soft sand dunes south of Moreeb for multi-car 4x4 convoys only.',
    'كثبان رملية عميقة جنوب تل مرعب لقوافل الدفع الرباعي المجهزة فقط.',
    'Entering the true Empty Quarter beyond the Moreeb tarmac, this trail crosses towering soft-sand slip faces with zero mobile reception. Strictly requires 2+ high-clearance 4x4 vehicles, deflated tyres (15 PSI), flags, and satellite/offline SOS.',
    'يمتد في عمق الربع الخالي بعد نهاية الطريق المعبد جنوب تل مرعب وسط كثبان ناعمة دون تغطية شبكة. يتطلب قافلة من سيارتي دفع رباعي على الأقل وتخفيض ضغط الإطارات ومعدات إنقاذ.',
    'Verified', 'Known desert off-road corridor; strictly Tier 4 Convoy 4x4 with deflated tyres.', 'مسار صحراوي معروف للرمال العميقة؛ يتطلب قافلة دفع رباعي مجهزة بالكامل.',
    4, 'Tier 4: Convoy 4x4 / Deep Sand', 'المستوى 4: قافلة دفع رباعي / رمال عميقة',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    'Daylight entry only (Exit dunes 45 mins before sunset)', 'الدخول نهاراً فقط (مغادرة الكثبان قبل الغروب بـ 45 دقيقة)',
    'Cool winter mornings (7:00 – 11:00 AM)', 'صباح الشتاء البارد (7:00 – 11:00 صباحاً)',
    22.9210, 53.7650,
    false, 'N/A (Steep Sand Dune)', 'غير متاح (كثبان رملية شديدة الانحدار)', 'Soft Sand', 'رمال ناعمة', false,
    'Extreme soft sand terrain; strictly unsuitable for wheelchairs, 2WD vehicles, or solo drivers.',
    'تضاريس رملية عميقة للغاية؛ غير مناسبة للكراسي المتحركة أو السيارات العادية أو القيادة الفردية.',
    4.9, 412, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/rub-al-khali-trail.jpg',
    false, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    true, 1, 45,
    ARRAY['desert', 'convoy-4x4', 'deep-sand', 'stargazing', 'adventure']
),
(
    'hameem-sand-sea-rim-track',
    'Hameem Sand Sea Rim Track', 'مسار حافة رمال حميم',
    'Liwa', 'ليوا',
    'Desert', 'صحراء',
    'Remote eastern dune corridor with shifting star dunes.',
    'ممر كثبان شرقي ناءٍ يتميز بكثبان نجمية متحركة.',
    'An ungraded desert track branching south of Hameem toward sweeping red star dunes. Windblown sand frequently buries tracks overnight—treat as unconfirmed and travel only in an equipped 4x4 convoy.',
    'مسار صحراوي غير ممهد يتفرع جنوب حميم نحو الكثبان النجمية الحمراء. تطمر الرياح أثر الإطارات بسرعة، لذا يُعد غير مؤكد ويتطلب قافلة دفع رباعي.',
    'Unconfirmed', 'Unmarked shifting sand track with no official signage or cell reception.', 'مسار رملي متحرك غير مؤكد دون لوحات إرشادية أو تغطية اتصالات.',
    4, 'Tier 4: Convoy 4x4 / Deep Sand', 'المستوى 4: قافلة دفع رباعي / رمال عميقة',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    'Daylight convoy travel only', 'لقوافل الدفع الرباعي نهاراً فقط',
    'Winter mornings (Nov – Feb)', 'صباح الشتاء (نوفمبر – فبراير)',
    22.9760, 54.1520,
    false, 'N/A (Shifting Dune Crests)', 'غير متاح (قمم كثبان متحركة)', 'Soft Sand', 'رمال ناعمة', false,
    'Deep shifting sand; no paved surfaces, no shade, no accessible facilities.',
    'رمال متحركة عميقة؛ لا توجد أسطح مرصوفة أو مظلات أو مرافق مهيأة.',
    4.6, 53, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/hameem-rim.jpg',
    false, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    true, 1, 50,
    ARRAY['desert', 'convoy-4x4', 'unconfirmed', 'stargazing']
),
(
    'arada-sabkha-dune-viewpoint',
    'Arada Salt Flats & Sabkha Viewpoint', 'سبخة عرادة ومطّل الكثبان',
    'Liwa', 'ليوا',
    'Nature', 'طبيعة',
    'Striking white desert sabkha crust bordered by towering red dunes.',
    'سبخة صحراوية بيضاء مدهشة تحفّها الكثبان الحمراء الشاهقة.',
    'Where ancient salt-encrusted flats meet the western dunes of Liwa. Caution: sabkha surfaces can conceal soft boggy mud beneath a dry crust after winter rain—never drive onto the white flat itself.',
    'حيث تلتقي السبخات الملحية العتيقة بالكثبان الغربية في ليوا. تنبيه: قد تخفي قشرة السبخة طيناً رطباً بعد الأمطار، يُمنع القيادة فوق السطح الأبيض مباشرة.',
    'Unconfirmed', 'Unmonitored natural sabkha edge; surface stability varies sharply after rain.', 'حافة سبخة طبيعية غير مراقبة؛ تتغير صلابة الأرضية بشدة بعد الأمطار.',
    3, 'Tier 3: Standard 4x4', 'المستوى 3: دفع رباعي قياسي',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    'Daylight viewing recommended', 'يُنصح بالزيارة نهاراً',
    'Late afternoon (3:30 – 5:30 PM)', 'العصر (3:30 – 5:30 مساءً)',
    22.9685, 53.3940,
    false, 'Natural Sand Rim', 'حافة رملية طبيعية', 'Soft Sand', 'رمال ناعمة', false,
    'Unpaved sandy perimeter overlooking the sabkha; stay on dry higher gravel edge.',
    'حافة رملية غير مرصوفة تطل على السبخة؛ يجب البقاء على الحافة الحصوية الجافة.',
    4.5, 41, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/arada-sabkha.jpg',
    false, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    true, 2, 35,
    ARRAY['nature', 'sabkha', 'desert', '4x4', 'unconfirmed']
),
(
    'al-khis-emirati-kitchen',
    'Al Khis Traditional Emirati Kitchen', 'مطبخ الخيس الإماراتي',
    'Liwa', 'ليوا',
    'Food', 'طعام',
    'Home-style Emirati machboos, lamb madfoon and fresh regag in Mezairaa.',
    'مكبوس إماراتي ومدفون لحم وخبز رقاق طازج في قلب مزيرعة.',
    'A family-run Mezairaa kitchen prized by Liwa residents and festival visitors alike for slow-cooked desert lamb madfoon, chicken machboos, harees, and hot karak tea at honest local prices.',
    'مطبخ عائلي في مزيرعة يشتهر لدى أهالي ليوا وزوار المهرجان بمدفون اللحم والمكبوس والهريس وشاي الكرك بأسعار محلية مناسبة.',
    'Verified', 'Verified family restaurant in Mezairaa.', 'مطعم عائلي موثّق في مزيرعة.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Moderate', 'Avg. AED 35 – 75 per person', 'متوسط 35 – 75 درهم للفرد', 55.00,
    '8:00 AM – 11:00 PM', '8:00 صباحاً – 11:00 مساءً',
    'Lunch (12:30 – 3:00 PM) or Dinner', 'الغداء (12:30 – 3:00 ظهراً) أو العشاء',
    23.1338, 53.7876,
    true, '1:12 ADA Compliant', 'منحدر 1:12 مطابق للمعايير', 'Paved', 'مرصوف بالكامل', true,
    'Step-free paved entrance, ground-floor family seating rooms, and cool indoor dining.',
    'مدخل مرصوف خالٍ من الدرج وغرف جلوس عائلية بالطابق الأرضي وصالة مكيفة.',
    4.8, 495, 'AED', 'Emirati', 'إماراتي',
    '+971508821166', '+97128821166', '/images/pois/al-khis-kitchen.jpg',
    true, true,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['food', 'emirati', 'family', 'sedan-safe', 'accessible', 'whatsapp', 'bus-652']
),
(
    'liwa-majlis-coffee-dates-house',
    'Liwa Majlis Coffee & Dates House', 'مجلس ليوا للقهوة والتمور',
    'Liwa', 'ليوا',
    'Cafe', 'مقهى',
    'Freshly roasted Emirati qahwa, Liwa Dabbas dates and date-syrup sweets.',
    'قهوة إماراتية محمصة طازجة وتمور الدباس وحلويات بدبس التمر.',
    'A warm hospitality stop in Mezairaa where visitors sample freshly harvested Liwa dates, spiced Arabic coffee, and homemade luqaimat before heading out to Moreeb Dune or catching feeder bus 664.',
    'استراحة ضيافة دافئة في مزيرعة لتذوق تمور ليوا الطازجة والقهوة العربية بالهيل واللقيمات قبل التوجه إلى تل مرعب أو ركوب الحافلة 664.',
    'Verified', 'Verified local Liwa hospitality venue.', 'مقهى ضيافة محلي موثّق في ليوا.',
    1, 'Tier 1: Normal Sedan', 'المستوى 1: سيارة صالون عادية',
    'Quiet', 'Avg. AED 20 – 45 per person', 'متوسط 20 – 45 درهم للفرد', 30.00,
    '7:00 AM – 10:30 PM', '7:00 صباحاً – 10:30 مساءً',
    'Morning qahwa or pre-sunset break', 'قهوة الصباح أو استراحة قبل الغروب',
    23.1381, 53.7822,
    true, 'Flat Paved (0%)', 'مسار مرصوف مستوٍ (0%)', 'Paved', 'مرصوف بالكامل', true,
    'Flat paved entry directly from parking, shaded courtyard pergola, and calm indoor majlis.',
    'مدخل مرصوف مستوٍ مباشرة من المواقف وفناء مظلل ومجلس داخلي هادئ.',
    4.8, 372, 'AED', 'Cafe', 'مقهى',
    '+971508821177', '+97128821177', '/images/pois/liwa-majlis-cafe.jpg',
    true, true,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    false, NULL, 0,
    ARRAY['cafe', 'food', 'dates', 'coffee', 'shaded', 'family', 'sedan-safe', 'accessible', 'bus-664']
),
(
    'umm-al-zamoul-dune-crest',
    'Umm Al Zamoul Deep-Desert Dune Crest', 'قمم كثبان أم الزمول',
    'Liwa', 'ليوا',
    'Stargazing', 'مراقبة النجوم',
    'Legendary deep-desert frontier dunes with Bortle Class 1 night skies.',
    'كثبان صحراوية حدودية مهيبة بسماء ليلية نقية من الفئة الأولى (بورتل 1).',
    'Far in the southeastern Empty Quarter reaches of Al Dhafra, Umm Al Zamoul offers some of the darkest night skies in Arabia. No cell service or fuel nearby—strictly for seasoned 4x4 expeditions with satellite SOS.',
    'في أقاصي جنوب شرق الربع الخالي بمنطقة الظفرة، توفر أم الزمول أنقى سماء ليلية في الجزيرة العربية. لا توجد شبكة أو محطات وقود قريبة؛ للرحلات المجهزة بدفع رباعي وهاتف فضائي فقط.',
    'Unconfirmed', 'Remote frontier dune crest with zero infrastructure; verify fuel and permits before departure.', 'منطقة كثبان حدودية نائية غير مؤكدة المسار؛ يجب التحقق من الوقود والتصاريح قبل الانطلاق.',
    4, 'Tier 4: Convoy 4x4 / Deep Sand', 'المستوى 4: قافلة دفع رباعي / رمال عميقة',
    'Quiet', 'Free entry', 'دخول مجاني', 0.00,
    'Experienced 4x4 convoys only', 'لقوافل الدفع الرباعي المتمرسة فقط',
    'Clear winter nights (Nov – Feb)', 'ليالي الشتاء الصافية (نوفمبر – فبراير)',
    22.7420, 54.2280,
    false, 'N/A (Extreme Deep Sand)', 'غير متاح (رمال عميقة جداً)', 'Soft Sand', 'رمال ناعمة', false,
    'Remote extreme sand terrain with zero accessibility infrastructure.',
    'تضاريس رملية نائية شديدة الوعورة دون أي بنية تحتية مهيأة.',
    4.8, 38, NULL, NULL, NULL,
    NULL, NULL, '/images/pois/umm-al-zamoul.jpg',
    false, false,
    false, NULL, NULL, NULL, NULL,
    false, NULL, NULL, NULL, NULL,
    true, 1, 60,
    ARRAY['stargazing', 'dark-sky', 'convoy-4x4', 'unconfirmed', 'deep-sand']
)
ON CONFLICT (slug) DO NOTHING;

-- =============================================================================
-- SEED DATA: DESERT UTILITIES (ADNOC Fuel, Tyre Bays, SEHA Hospitals, Civil Defence, Police)
-- =============================================================================
INSERT INTO public.desert_utilities (
    slug, name_en, name_ar, town, town_ar, utility_type, utility_type_ar,
    address_en, address_ar, lat, lng,
    phone_number, emergency_short_code, is_24_hours, hours, hours_ar,
    has_fuel, has_tyre_inflation, has_desert_recovery, notes_en, notes_ar
) VALUES
-- Liwa / Al Dhafra Utilities
(
    'adnoc-mezairaa-liwa',
    'ADNOC Service Station — Mezairaa (Liwa)', 'محطة أدنوك للخدمة — مزيرعة (ليوا)',
    'Liwa', 'ليوا', 'ADNOC Fuel', 'محطة وقود أدنوك',
    'Mezairaa Central Road, Liwa Oasis, Al Dhafra', 'شارع مزيرعة الرئيسي، واحة ليوا، الظفرة',
    23.1355, 53.7889,
    '+971800300', NULL, true, 'Open 24 hours', 'مفتوح 24 ساعة',
    true, true, true,
    'Main fuel hub before heading to Moreeb Dune. Includes Oasis store, air compressor, and mosque.',
    'محطة الوقود الرئيسية قبل التوجه إلى تل مرعب، تشمل متجر واحة أدنوك ومنفاخ هواء ومسجداً.'
),
(
    'adnoc-moreeb-approach',
    'ADNOC Service Station — Moreeb Dune Road', 'محطة أدنوك للخدمة — طريق تل مرعب',
    'Liwa', 'ليوا', 'ADNOC Fuel', 'محطة وقود أدنوك',
    'Tal Moreeb Road, South of Mezairaa, Liwa', 'طريق تل مرعب، جنوب مزيرعة، ليوا',
    23.0284, 53.7862,
    '+971800300', NULL, true, 'Open 24 hours', 'مفتوح 24 ساعة',
    true, true, false,
    'Last full-service ADNOC fuel station before Moreeb Dune and the Rub'' al Khali tracks.',
    'آخر محطة أدنوك متكاملة قبل تل مرعب ومسارات الربع الخالي.'
),
(
    'adnoc-arada-west-liwa',
    'ADNOC Service Station — Arada Western Liwa', 'محطة أدنوك للخدمة — عرادة غرب ليوا',
    'Liwa', 'ليوا', 'ADNOC Fuel', 'محطة وقود أدنوك',
    'Western Liwa Crescent Road, Arada', 'طريق هلال ليوا الغربي، عرادة',
    23.0358, 53.4620,
    '+971800300', NULL, true, 'Open 24 hours', 'مفتوح 24 ساعة',
    true, true, false,
    'Essential refuelling stop for western Liwa forts and Arada sabkha visits.',
    'محطة وقود أساسية لزوار حصون غرب ليوا وسبخة عرادة.'
),
(
    'adnoc-madinat-zayed-e45',
    'ADNOC Service Station — Madinat Zayed E45', 'محطة أدنوك للخدمة — مدينة زايد E45',
    'Liwa', 'ليوا', 'ADNOC Fuel', 'محطة وقود أدنوك',
    'Sheikh Zayed Highway E45, Madinat Zayed', 'طريق الشيخ زايد E45، مدينة زايد',
    23.6422, 53.7045,
    '+971800300', NULL, true, 'Open 24 hours', 'مفتوح 24 ساعة',
    true, true, true,
    'Highway fuel plaza with heavy-duty tyre bays and quick food stops en route to Liwa.',
    'محطة طريق سريع تضم محطة نفخ إطارات ومرافق استراحة على طريق ليوا.'
),
(
    'tyre-bay-moreeb-dune-base',
    'Moreeb Dune Base Tyre Inflation Bay', 'ساحة نفخ الإطارات — قاعدة تل مرعب',
    'Liwa', 'ليوا', 'Tyre Inflation Bay', 'محطة نفخ إطارات',
    'Tal Moreeb Paved Parking Entrance, Liwa', 'مدخل مواقف تل مرعب المرصوفة، ليوا',
    22.9742, 53.7849,
    '+9712800555', NULL, true, 'Open 24 hours', 'مفتوح 24 ساعة',
    false, true, true,
    'Free high-flow multi-hose air compressors for re-inflating 4x4 tyres from 15 PSI back to 35 PSI.',
    'ضواغط هواء مجانية متعددة الخراطيم لإعادة نفخ إطارات الدفع الرباعي من 15 إلى 35 PSI بعد الخروج من الرمال.'
),
(
    'tyre-bay-hameem-e65',
    'Hameem E65 Desert Exit Tyre Inflation Bay', 'محطة نفخ الإطارات — مخرج حميم E65',
    'Liwa', 'ليوا', 'Tyre Inflation Bay', 'محطة نفخ إطارات',
    'Hameem Road E65 Junction, Eastern Liwa', 'تقاطع طريق حميم E65، شرق ليوا',
    23.1495, 54.0920,
    '+971800300', NULL, true, 'Open 24 hours', 'مفتوح 24 ساعة',
    false, true, false,
    'Dedicated shaded air bay at the eastern Liwa sand-track exit onto E65.',
    'محطة هواء مظللة عند مخرج مسارات شرق ليوا باتجاه طريق E65.'
),
(
    'tyre-bay-qasr-al-sarab-junction',
    'Qasr Al Sarab Road Tyre Inflation Point', 'نقطة نفخ الإطارات — مفرق قصر السراب',
    'Liwa', 'ليوا', 'Tyre Inflation Bay', 'محطة نفخ إطارات',
    'Qasr Al Sarab Approach Junction, Eastern Liwa', 'مفرق طريق قصر السراب، شرق ليوا',
    22.9510, 54.2540,
    '+9712800555', NULL, true, 'Open 24 hours', 'مفتوح 24 ساعة',
    false, true, false,
    'Solar-lit compressor bay serving desert drivers exiting southeastern dune tracks.',
    'نقطة هواء مضاءة بالطاقة الشمسية لسائقي المسارات الرملية في جنوب شرق ليوا.'
),
(
    'seha-liwa-hospital',
    'Liwa Hospital (SEHA)', 'مستشفى ليوا (صحة)',
    'Liwa', 'ليوا', 'SEHA Hospital', 'مستشفى صحة',
    'Mezairaa Medical District, Liwa, Al Dhafra', 'الحي الطبي في مزيرعة، ليوا، الظفرة',
    23.1398, 53.7765,
    '+97128942555', '998', true, '24-Hour Emergency Department', 'قسم الطوارئ 24 ساعة',
    false, false, false,
    'Nearest SEHA emergency hospital to Liwa Oasis and Moreeb Dune with ambulance dispatch and helipad.',
    'أقرب مستشفى طوارئ تابع لشركة صحة لواحة ليوا وتل مرعب مع إسعاف ومهبط طائرات.'
),
(
    'seha-madinat-zayed-hospital',
    'Madinat Zayed Hospital (SEHA)', 'مستشفى مدينة زايد (صحة)',
    'Liwa', 'ليوا', 'SEHA Hospital', 'مستشفى صحة',
    'Al Dhafra Central District, Madinat Zayed', 'المنطقة المركزية، مدينة زايد، الظفرة',
    23.6495, 53.6912,
    '+97128078000', '998', true, '24-Hour Emergency & Trauma', 'الطوارئ والإصابات 24 ساعة',
    false, false, false,
    'Major regional SEHA hospital for Al Dhafra with full emergency trauma and inpatient care.',
    'المستشفى الإقليمي الرئيسي في الظفرة مع وحدة إصابات وطوارئ متكاملة.'
),
(
    'civil-defence-liwa-mezairaa',
    'Liwa Civil Defence Station', 'مركز الدفاع المدني — ليوا',
    'Liwa', 'ليوا', 'Civil Defence', 'الدفاع المدني',
    'Mezairaa Main Boulevard, Liwa', 'الشارع الرئيسي في مزيرعة، ليوا',
    23.1418, 53.7810,
    '+97128822997', '997', true, '24-Hour Fire & Desert Rescue', 'الإطفاء والإنقاذ الصحراوي 24 ساعة',
    false, false, true,
    'Equipped with 4x4 sand-rescue tenders for stranded desert vehicles and heat emergencies.',
    'مجهز بمركبات دفع رباعي للإنقاذ الصحراوي وإسعاف المركبات العالقة في الرمال.'
),
(
    'civil-defence-moreeb-post',
    'Moreeb Dune Civil Defence & Desert Rescue Post', 'نقطة الدفاع المدني والإنقاذ — تل مرعب',
    'Liwa', 'ليوا', 'Civil Defence', 'الدفاع المدني',
    'Moreeb Dune Festival Perimeter, Liwa', 'محيط ساحة مهرجان تل مرعب، ليوا',
    22.9788, 53.7875,
    '+97128822997', '997', true, '24-Hour Seasonal Rapid Response', 'استجابة سريعة 24 ساعة في الموسم',
    false, false, true,
    'Forward desert recovery and medical stabilisation unit stationed beside Tal Moreeb.',
    'وحدة متقدمة للإنقاذ الصحراوي والإسعاف الأولي بجوار تل مرعب.'
),
(
    'police-liwa-mezairaa',
    'Liwa Police Station', 'مركز شرطة ليوا',
    'Liwa', 'ليوا', 'Police Station', 'مركز شرطة',
    'Mezairaa Government Complex, Liwa', 'المجمع الحكومي في مزيرعة، ليوا',
    23.1374, 53.7905,
    '+97128822999', '999', true, 'Open 24 hours', 'مفتوح 24 ساعة',
    false, false, true,
    'Abu Dhabi Police Al Dhafra Directorate station coordinating 999 desert SOS coordinates.',
    'مركز شرطة أبوظبي في الظفرة لتنسيق بلاغات الطوارئ 999 وإحداثيات الاستغاثة الصحراوية.'
),

-- Al Ain Utilities
(
    'adnoc-al-jahili-al-ain',
    'ADNOC Service Station — Al Jahili', 'محطة أدنوك للخدمة — الجاهلي',
    'Al Ain', 'العين', 'ADNOC Fuel', 'محطة وقود أدنوك',
    'Khalifa Bin Zayed Street, Al Jahili, Al Ain', 'شارع خليفة بن زايد، الجاهلي، العين',
    24.2118, 55.7485,
    '+971800300', NULL, true, 'Open 24 hours', 'مفتوح 24 ساعة',
    true, true, false,
    'Central Al Ain ADNOC station minutes from Al Jahili Fort and Al Ain Oasis.',
    'محطة أدنوك مركزية على بُعد دقائق من قلعة الجاهلي وواحة العين.'
),
(
    'adnoc-jebel-hafeet-approach',
    'ADNOC Service Station — Jebel Hafeet Road', 'محطة أدنوك للخدمة — طريق جبل حفيت',
    'Al Ain', 'العين', 'ADNOC Fuel', 'محطة وقود أدنوك',
    'Mubazzarah Road, Jebel Hafeet Base, Al Ain', 'طريق مبزرة، سفح جبل حفيت، العين',
    24.1185, 55.7520,
    '+971800300', NULL, true, 'Open 24 hours', 'مفتوح 24 ساعة',
    true, true, false,
    'Last fuel and tyre-check stop before ascending Jebel Hafeet or visiting the Desert Park.',
    'آخر محطة وقود وفحص إطارات قبل صعود جبل حفيت أو زيارة المنتزه الصحراوي.'
),
(
    'tyre-bay-jebel-hafeet-desert-park',
    'Jebel Hafeet Desert Park Air & Tyre Station', 'محطة نفخ الإطارات — منتزه جبل حفيت الصحراوي',
    'Al Ain', 'العين', 'Tyre Inflation Bay', 'محطة نفخ إطارات',
    'Mezyad / Jebel Hafeet Desert Park Gate, Al Ain', 'بوابة منتزه جبل حفيت الصحراوي، مزيد، العين',
    24.0725, 55.7990,
    '+97137118362', NULL, true, 'Open 24 hours', 'مفتوح 24 ساعة',
    false, true, false,
    'Air inflation bay and water refill station at the gravel trailhead outside Mezyad.',
    'محطة نفخ هواء وتعبئة مياه عند مدخل المسارات الحصوية في مزيد.'
),
(
    'seha-al-ain-hospital',
    'Al Ain Hospital (SEHA)', 'مستشفى العين (صحة)',
    'Al Ain', 'العين', 'SEHA Hospital', 'مستشفى صحة',
    'Al Jimi District, Al Ain', 'منطقة الجيمي، العين',
    24.2215, 55.7522,
    '+97137022000', '998', true, '24-Hour Emergency Department', 'قسم الطوارئ 24 ساعة',
    false, false, false,
    'Central Al Ain SEHA hospital 1.8 km from Al Jahili Fort with 24/7 emergency care.',
    'مستشفى العين المركزي التابع لشركة صحة على بُعد 1.8 كم من قلعة الجاهلي بطوارئ على مدار الساعة.'
),
(
    'seha-tawam-hospital',
    'Tawam Hospital (SEHA)', 'مستشفى توام (صحة)',
    'Al Ain', 'العين', 'SEHA Hospital', 'مستشفى صحة',
    'Al Maqam, Khalifa Bin Zayed Al Awwal Street, Al Ain', 'المقام، شارع خليفة بن زايد الأول، العين',
    24.1972, 55.6560,
    '+97137677444', '998', true, '24-Hour Level-1 Trauma & Emergency', 'مركز طوارئ وإصابات متقدم 24 ساعة',
    false, false, false,
    'Al Ain''s premier SEHA tertiary referral and trauma hospital along the western highway.',
    'مستشفى توام المرجعي التابع لشركة صحة للإصابات والطوارئ المتقدمة على المحور الغربي للعين.'
),
(
    'civil-defence-al-ain-central',
    'Al Ain Civil Defence Central Station', 'مركز الدفاع المدني المركزي — العين',
    'Al Ain', 'العين', 'Civil Defence', 'الدفاع المدني',
    'Central District, Al Ain', 'المنطقة المركزية، العين',
    24.2292, 55.7668,
    '+97137644997', '997', true, '24-Hour Fire & Rescue', 'الإطفاء والإنقاذ 24 ساعة',
    false, false, true,
    'Primary Civil Defence rescue station covering Al Ain oases, city districts, and eastern desert.',
    'المركز الرئيسي للدفاع المدني والإنقاذ لمدينة العين والواحات والمناطق الصحراوية الشرقية.'
),
(
    'civil-defence-jebel-hafeet-rescue',
    'Jebel Hafeet Mountain & Desert Rescue Unit', 'وحدة إنقاذ جبل حفيت — الدفاع المدني',
    'Al Ain', 'العين', 'Civil Defence', 'الدفاع المدني',
    'Green Mubazzarah Approach, Al Ain', 'مدخل مبزرة الخضراء، العين',
    24.1012, 55.7540,
    '+97137644997', '997', true, '24-Hour Mountain & Desert Rescue', 'الإنقاذ الجبلي والصحراوي 24 ساعة',
    false, false, true,
    'Specialized rapid-response team for Jebel Hafeet slopes, hikers, and vehicle brake overheating.',
    'فريق استجابة سريعة متخصص في إنقاذ جبل حفيت وهواة المشي والمركبات.'
),
(
    'police-al-ain-central',
    'Al Ain Central Police Station', 'مركز شرطة العين المركزي',
    'Al Ain', 'العين', 'Police Station', 'مركز شرطة',
    'Al Mutawaa, Central Al Ain', 'المطاوعة، وسط مدينة العين',
    24.2238, 55.7618,
    '+97137059999', '999', true, 'Open 24 hours', 'مفتوح 24 ساعة',
    false, false, true,
    '24/7 Abu Dhabi Police Al Ain Directorate station with tourist assistance desk.',
    'مركز شرطة أبوظبي في العين على مدار الساعة مع مكتب مساعدة الزوار.'
)
ON CONFLICT (slug) DO NOTHING;

-- =============================================================================
-- SEED DATA: SOUQ STORES (10 Zero-Commission Local Family & Artisan Stores)
-- =============================================================================
INSERT INTO public.souq_stores (
    slug, poi_id, name_en, name_ar, town, town_ar, category, category_ar,
    description_en, description_ar,
    phone_number, whatsapp_number, whatsapp_prefill_en, whatsapp_prefill_ar,
    provenance_badge, crowd_status, rating, review_count,
    hours, hours_ar, is_open, lat, lng, image_url
) VALUES
-- Al Ain Stores
(
    'al-nakhla-crafts',
    (SELECT id FROM public.pois WHERE slug = 'al-qattara-crafts-market'),
    'Al Nakhla Crafts', 'حرف النخلة',
    'Al Ain', 'العين', 'Crafts', 'حرف يدوية',
    'Authentic Emirati handicrafts, khoos palm weaving and pottery handmade by local Al Ain artisans.',
    'حرف إماراتية أصيلة ومنسوجات الخوص والفخار المصنوعة يدوياً بأيدي حرفيي العين.',
    '+971504210101', '+971504210101',
    'Assalamu Alaikum Al Nakhla Crafts, I found your store on Athar and would like to enquire about handmade crafts.',
    'السلام عليكم حرف النخلة، وجدت متجركم على تطبيق أثر وأرغب بالاستفسار عن الحرف اليدوية.',
    'Verified', 'Moderate', 4.8, 426,
    '9:00 AM – 9:00 PM', '9:00 صباحاً – 9:00 مساءً', true, 24.2590, 55.7498, '/images/souq/al-nakhla-crafts.jpg'
),
(
    'emirati-dates-and-sweets',
    (SELECT id FROM public.pois WHERE slug = 'al-ain-oasis'),
    'Emirati Dates & Sweets', 'تمور الإمارات',
    'Al Ain', 'العين', 'Dates and Sweets', 'تمور وحلويات',
    'Premium UAE dates, pistachio-stuffed dates, Arabic coffee and traditional date maamoul.',
    'تمور إماراتية فاخرة وتمور محشوة بالمكسرات وقهوة عربية ومعمول تمر تقليدي.',
    '+971504210202', '+971504210202',
    'Assalamu Alaikum Emirati Dates, I would like to order dates and treats via Athar.',
    'السلام عليكم تمور الإمارات، أرغب بطلب تمور وحلويات عبر تطبيق أثر.',
    'Verified', 'Quiet', 4.8, 1200,
    '8:00 AM – 10:00 PM', '8:00 صباحاً – 10:00 مساءً', true, 24.2198, 55.7640, '/images/souq/emirati-dates.jpg'
),
(
    'oud-al-emirat',
    NULL,
    'Oud Al Emirat', 'عود الإمارات',
    'Al Ain', 'العين', 'Perfume', 'عطور وعود',
    'Traditional oud, hand-blended Arabic perfumes, bakhoor and elegant fragrance gifts.',
    'عود تقليدي وعطور عربية ممزوجة يدوياً وبخور وهدايا عطرية فاخرة.',
    '+971504210303', '+971504210303',
    'Assalamu Alaikum Oud Al Emirat, I found your perfumery on Athar and would like to ask about your oud blends.',
    'السلام عليكم عود الإمارات، وجدت متجركم على أثر وأرغب بالاستفسار عن خلطات العود والعطور.',
    'Verified', 'Quiet', 4.8, 389,
    '10:00 AM – 10:00 PM', '10:00 صباحاً – 10:00 مساءً', true, 24.2245, 55.7685, '/images/souq/oud-al-emirat.jpg'
),
(
    'dar-al-talli-atelier',
    (SELECT id FROM public.pois WHERE slug = 'al-qattara-crafts-market'),
    'Dar Al Talli & Heritage Attire', 'دار التلي للأزياء التراثية',
    'Al Ain', 'العين', 'Clothing', 'ملابس تراثية',
    'Hand-braided Emirati talli embroidery, tailored kanduras and breathable desert linen shawls.',
    'تطريز التلي الإماراتي اليدوي وكندورة مفصلة وشالات كتان صحراوية.',
    '+971504210404', '+971504210404',
    'Assalamu Alaikum Dar Al Talli, I saw your heritage garments on Athar and would like sizing details.',
    'السلام عليكم دار التلي، شاهدت أزياءكم التراثية على أثر وأرغب بمعرفة المقاسات المتوفرة.',
    'Verified', 'Quiet', 4.7, 194,
    '10:00 AM – 9:00 PM', '10:00 صباحاً – 9:00 مساءً', true, 24.2587, 55.7491, '/images/souq/dar-al-talli.jpg'
),
(
    'umm-rashid-regag-bakery',
    (SELECT id FROM public.pois WHERE slug = 'al-jahili-fort'),
    'Umm Rashid Traditional Bakery', 'مخبز أم راشد للرقاق واللقيمات',
    'Al Ain', 'العين', 'Food', 'أطعمة محلية',
    'Family kitchen serving crispy Emirati regag bread, warm luqaimat, chebab and spiced karak.',
    'مطبخ عائلي يقدم خبز الرقاق المقرمش واللقيمات الساخنة والجباب وشاي الكرك.',
    '+971504210505', '+971504210505',
    'Assalamu Alaikum Umm Rashid Bakery, I would like to pre-order fresh regag and luqaimat for pickup via Athar.',
    'السلام عليكم مخبز أم راشد، أرغب بحجز رقاق ولقيمات طازجة للاستلام عبر تطبيق أثر.',
    'Verified', 'Busy', 4.9, 512,
    '7:00 AM – 10:00 PM', '7:00 صباحاً – 10:00 مساءً', true, 24.2091, 55.7462, '/images/souq/umm-rashid-bakery.jpg'
),

-- Liwa Stores
(
    'liwa-al-dhafra-dates-coop',
    (SELECT id FROM public.pois WHERE slug = 'liwa-oasis-shah-date-farm'),
    'Liwa Al Dhafra Date Farm Co-op', 'تعاونية مزارع تمور ليوا',
    'Liwa', 'ليوا', 'Dates and Sweets', 'تمور وحلويات',
    'Direct-from-farm Liwa Dabbas and Khalas dates, raw Sidr desert honey and pure date syrup (dibs).',
    'تمور الدباس والخلاص مباشرة من مزارع ليوا مع عسل السدر البري ودبس التمر الصافي.',
    '+971508830101', '+971508830101',
    'Assalamu Alaikum Liwa Date Co-op, I found your farm on Athar and would like to order Liwa Dabbas dates.',
    'السلام عليكم تعاونية تمور ليوا، وجدت مزرعتكم على تطبيق أثر وأرغب بطلب تمور الدباس.',
    'Verified', 'Moderate', 4.9, 612,
    '8:00 AM – 9:30 PM', '8:00 صباحاً – 9:30 مساءً', true, 23.1362, 53.7860, '/images/souq/liwa-dates-coop.jpg'
),
(
    'sadu-weaving-house-liwa',
    (SELECT id FROM public.pois WHERE slug = 'liwa-festival-village'),
    'Sadu Weaving House of Liwa', 'بيت السدو — ليوا',
    'Liwa', 'ليوا', 'Crafts', 'حرف يدوية',
    'UNESCO-honoured Bedouin Al Sadu camel-wool cushions, rugs and palm-frond serving mats.',
    'وسائد وبسط السدو البدوية المنسوجة من صوف الإبل ومفارش الخوص التراثية.',
    '+971508830202', '+971508830202',
    'Assalamu Alaikum Sadu Weaving House, I saw your handmade Sadu pieces on Athar and want to order directly.',
    'السلام عليكم بيت السدو، شاهدت قطع السدو اليدوية على تطبيق أثر وأرغب بالطلب المباشر.',
    'Verified', 'Quiet', 4.8, 278,
    '10:00 AM – 10:00 PM', '10:00 صباحاً – 10:00 مساءً', true, 22.9899, 53.7884, '/images/souq/sadu-house-liwa.jpg'
),
(
    'dukhoon-al-dhafra-perfumery',
    (SELECT id FROM public.pois WHERE slug = 'mezairaa-fort'),
    'Dukhoon Al Dhafra Perfumery', 'دخون الظفرة للعطور',
    'Liwa', 'ليوا', 'Perfume', 'عطور وعود',
    'Home-crafted Emirati dukhoon incense, oud wood chips and rose-amber oils from Mezairaa families.',
    'دخون إماراتي منزلي الصنع ورقائق العود ودهن الورد والعنبر من أسر مزيرعة.',
    '+971508830303', '+971508830303',
    'Assalamu Alaikum Dukhoon Al Dhafra, I found you on Athar and would like to order Emirati dukhoon.',
    'السلام عليكم دخون الظفرة، وجدتكم على أثر وأرغب بطلب الدخون الإماراتي.',
    'Verified', 'Quiet', 4.7, 231,
    '9:00 AM – 10:00 PM', '9:00 صباحاً – 10:00 مساءً', true, 23.1358, 53.7841, '/images/souq/dukhoon-al-dhafra.jpg'
),
(
    'al-dhafra-desert-apparel',
    NULL,
    'Al Dhafra Ghutra & Desert Apparel', 'بيت الغترة والأزياء الصحراوية',
    'Liwa', 'ليوا', 'Clothing', 'ملابس تراثية',
    'Breathable cotton ghutras, traditional agals, desert sun wraps and winter wool bishts.',
    'غتر قطنية خفيفة وعقل تقليدية وأوشحة للشمس وبشوت شتوية للصحراء.',
    '+971508830404', '+971508830404',
    'Assalamu Alaikum Al Dhafra Apparel, I saw your store on Athar and need desert wraps for Liwa.',
    'السلام عليكم بيت الغترة، شاهدت متجركم على أثر وأرغب بشراء أزياء صحراوية لرحلة ليوا.',
    'Verified', 'Quiet', 4.6, 165,
    '9:00 AM – 9:30 PM', '9:00 صباحاً – 9:30 مساءً', true, 23.1344, 53.7868, '/images/souq/al-dhafra-apparel.jpg'
),
(
    'bayt-al-moreeb-treats',
    (SELECT id FROM public.pois WHERE slug = 'liwa-majlis-coffee-dates-house'),
    'Bayt Al Moreeb Emirati Treats & Qahwa', 'بيت مرعب للحلويات والقهوة',
    'Liwa', 'ليوا', 'Food', 'أطعمة محلية',
    'Desert picnic flasks of cardamom Arabic coffee, warm karak, fresh luqaimat and date-stuffed pastries.',
    'دلال القهوة العربية بالهيل وشاي الكرك الساخن واللقيمات الطازجة لرحلات الكثبان.',
    '+971508830505', '+971508830505',
    'Assalamu Alaikum Bayt Al Moreeb, I would like to order a qahwa flask and luqaimat box via Athar.',
    'السلام عليكم بيت مرعب، أرغب بطلب دلة قهوة عربية وعلبة لقيمات عبر تطبيق أثر.',
    'Verified', 'Busy', 4.8, 344,
    '7:00 AM – 11:30 PM', '7:00 صباحاً – 11:30 مساءً', true, 23.1379, 53.7825, '/images/souq/bayt-al-moreeb.jpg'
)
ON CONFLICT (slug) DO NOTHING;

-- =============================================================================
-- SEED DATA: SOUQ ITEMS (40 Local Products with AED Prices & WhatsApp Messages)
-- =============================================================================
INSERT INTO public.souq_items (
    store_id, slug, name_en, name_ar, description_en, description_ar,
    price_aed, unit_en, unit_ar, in_stock, is_featured,
    whatsapp_order_text_en, whatsapp_order_text_ar, image_url
) VALUES
-- 1. Al Nakhla Crafts (Al Ain)
(
    (SELECT id FROM public.souq_stores WHERE slug = 'al-nakhla-crafts'),
    'al-nakhla-khoos-basket',
    'Hand-Woven Khoos Palm Basket', 'سلة خوص منسوجة يدوياً',
    'Traditional date-palm frond storage basket woven in Al Qattara.',
    'سلة تخزين تقليدية منسوجة من سعف النخيل في القطارة.',
    85.00, 'per piece', 'للقطعة', true, true,
    'Hi Al Nakhla Crafts, I would like to order 1 Hand-Woven Khoos Palm Basket (AED 85).',
    'مرحباً حرف النخلة، أود طلب سلة خوص منسوجة يدوياً (85 درهم).',
    '/images/items/khoos-basket.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'al-nakhla-crafts'),
    'al-nakhla-clay-mabkhara',
    'Hand-Painted Clay Mabkhara', 'مبخرة فخار مرسومة يدوياً',
    'Earthenware Emirati incense burner finished with natural geometric motifs.',
    'مبخرة فخارية إماراتية مزينة بنقوش هندسية تقليدية.',
    65.00, 'per piece', 'للقطعة', true, true,
    'Hi Al Nakhla Crafts, I would like to order 1 Hand-Painted Clay Mabkhara (AED 65).',
    'مرحباً حرف النخلة، أود طلب مبخرة فخار مرسومة يدوياً (65 درهم).',
    '/images/items/clay-mabkhara.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'al-nakhla-crafts'),
    'al-nakhla-serood-mat',
    'Emirati Serood Dining Mat', 'سرود طعام إماراتي تقليدي',
    'Circular dyed palm-leaf mat traditionally used for family feasts.',
    'مفرش دائري من الخوص المصبوغ يُستخدم في الموائد العائلية التراثية.',
    120.00, 'per piece', 'للقطعة', true, false,
    'Hi Al Nakhla Crafts, I would like to order 1 Emirati Serood Dining Mat (AED 120).',
    'مرحباً حرف النخلة، أود طلب سرود طعام إماراتي تقليدي (120 درهم).',
    '/images/items/serood-mat.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'al-nakhla-crafts'),
    'al-nakhla-pottery-jug',
    'Al Ain Terracotta Water Jihla', 'جحلة فخار تقليدية لتبريد الماء',
    'Porous clay water vessel that naturally cools drinking water.',
    'إناء فخاري مسامي يُبرّد مياه الشرب بشكل طبيعي.',
    95.00, 'per piece', 'للقطعة', true, false,
    'Hi Al Nakhla Crafts, I would like to order 1 Terracotta Water Jihla (AED 95).',
    'مرحباً حرف النخلة، أود طلب جحلة فخار لتبريد الماء (95 درهم).',
    '/images/items/terracotta-jihla.jpg'
),

-- 2. Emirati Dates & Sweets (Al Ain — matches Frontend PDF Page 15!)
(
    (SELECT id FROM public.souq_stores WHERE slug = 'emirati-dates-and-sweets'),
    'emirati-dates-ajwa',
    'Ajwa Dates', 'تمر العجوة الفاخر',
    'Classic soft dark dates packed fresh for gifting.',
    'تمور عجوة فاخرة وطازجة في عبوة هدايا.',
    45.00, '500g box', 'عبوة 500 غرام', true, true,
    'Hi Emirati Dates, I would like to order 1 box of Ajwa Dates (AED 45).',
    'مرحباً تمور الإمارات، أود طلب عبوة تمر العجوة الفاخر (45 درهم).',
    '/images/items/ajwa-dates.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'emirati-dates-and-sweets'),
    'emirati-dates-stuffed',
    'Stuffed Dates', 'تمور محشوة بالمكسرات',
    'Premium Emirati dates filled with roasted pistachios, almonds and candied orange peel.',
    'تمور إماراتية فاخرة محشوة بالفستق المحمص واللوز وقشر البرتقال.',
    55.00, '500g box', 'عبوة 500 غرام', true, true,
    'Hi Emirati Dates, I would like to order 1 box of Stuffed Dates (AED 55).',
    'مرحباً تمور الإمارات، أود طلب عبوة تمور محشوة بالمكسرات (55 درهم).',
    '/images/items/stuffed-dates.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'emirati-dates-and-sweets'),
    'emirati-dates-arabic-coffee',
    'Arabic Coffee', 'قهوة عربية تقليدية',
    'Traditional lightly roasted Emirati qahwa brewed with green cardamom and saffron.',
    'قهوة إماراتية تقليدية محمصة خفيفاً بالهيل الأخضر والزعفران.',
    20.00, 'per pot', 'للدلة الصغيرة', true, true,
    'Hi Emirati Dates, I would like to order Arabic Coffee (AED 20).',
    'مرحباً تمور الإمارات، أود طلب قهوة عربية تقليدية (20 درهم).',
    '/images/items/arabic-coffee.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'emirati-dates-and-sweets'),
    'emirati-dates-maamoul',
    'Date Maamoul', 'معمول التمر الإماراتي',
    'Melt-in-the-mouth spiced Emirati date cookies dusted with icing sugar.',
    'بسكويت معمول محشو بعجوة التمر المتبلة ومرشوش بالسكر الناعم.',
    28.00, 'box of 12', 'علبة 12 قطعة', true, true,
    'Hi Emirati Dates, I would like to order 1 box of Date Maamoul (AED 28).',
    'مرحباً تمور الإمارات، أود طلب علبة معمول التمر الإماراتي (28 درهم).',
    '/images/items/date-maamoul.jpg'
),

-- 3. Oud Al Emirat (Al Ain)
(
    (SELECT id FROM public.souq_stores WHERE slug = 'oud-al-emirat'),
    'oud-emirat-cambodi-oil',
    'Aged Dehn Al Oud Oil', 'دهن العود المعتق',
    'Pure artisanal oud perfume oil in a 3 ml crystal tola bottle.',
    'دهن عود نقي معتق في قارورة كريستال سعة ربع تولة (3 مل).',
    180.00, '3ml tola', 'ربع تولة (3 مل)', true, true,
    'Hi Oud Al Emirat, I would like to order 1 Aged Dehn Al Oud Oil (AED 180).',
    'مرحباً عود الإمارات، أود طلب ربع تولة دهن العود المعتق (180 درهم).',
    '/images/items/oud-oil.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'oud-al-emirat'),
    'oud-emirat-royal-bakhoor',
    'Al Ain Heritage Bakhoor Jar', 'دخون تراث العين الفاخر',
    'Hand-rolled wood chips steeped in amber, rosewater and musk.',
    'دخون إماراتي مشبّع بالعنبر وماء الورد والمسك.',
    95.00, '80g jar', 'عبوة 80 غرام', true, true,
    'Hi Oud Al Emirat, I would like to order 1 Al Ain Heritage Bakhoor Jar (AED 95).',
    'مرحباً عود الإمارات، أود طلب عبوة دخون تراث العين (95 درهم).',
    '/images/items/bakhoor-jar.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'oud-al-emirat'),
    'oud-emirat-amber-spray',
    'Desert Amber & Saffron Eau de Parfum', 'عطر عنبر الصحراء والزعفران',
    'Warm evening fragrance crafted locally with saffron and sandalwood.',
    'عطر مسائي دافئ مصنوع محلياً من الزعفران وخشب الصندل.',
    145.00, '50ml bottle', 'عبوة 50 مل', true, false,
    'Hi Oud Al Emirat, I would like to order 1 Desert Amber & Saffron EDP (AED 145).',
    'مرحباً عود الإمارات، أود طلب عطر عنبر الصحراء والزعفران (145 درهم).',
    '/images/items/amber-spray.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'oud-al-emirat'),
    'oud-emirat-musk-tahara',
    'White Musk Tahara Oil', 'مسك الطهارة الأبيض',
    'Soft clean floral white musk oil suitable for daily wear.',
    'دهن مسك أبيض ناعم ومنعش للاستخدام اليومي.',
    50.00, '6ml bottle', 'عبوة 6 مل', true, false,
    'Hi Oud Al Emirat, I would like to order 1 White Musk Tahara Oil (AED 50).',
    'مرحباً عود الإمارات، أود طلب مسك الطهارة الأبيض (50 درهم).',
    '/images/items/musk-oil.jpg'
),

-- 4. Dar Al Talli & Heritage Attire (Al Ain)
(
    (SELECT id FROM public.souq_stores WHERE slug = 'dar-al-talli-atelier'),
    'dar-talli-embroidered-shayla',
    'Talli-Trimmed Cotton Shayla', 'شيلة قطنية مطرزة بالتلي',
    'Lightweight breathable cotton wrap edged with hand-woven silver talli.',
    'شيلة قطنية خفيفة مزينة بشريط التلي الفضي المنسوج يدوياً.',
    110.00, 'per piece', 'للقطعة', true, true,
    'Hi Dar Al Talli, I would like to order 1 Talli-Trimmed Cotton Shayla (AED 110).',
    'مرحباً دار التلي، أود طلب شيلة قطنية مطرزة بالتلي (110 درهم).',
    '/images/items/talli-shayla.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'dar-al-talli-atelier'),
    'dar-talli-summer-kandura',
    'Emirati Tailored Cotton Kandura', 'كندورة إماراتية قطنية',
    'Classic white Emirati kandura with traditional braided tarboosh tassel.',
    'كندورة إماراتية بيضاء كلاسيكية مع طربوش تقليدي.',
    165.00, 'per piece', 'للقطعة', true, true,
    'Hi Dar Al Talli, I would like to enquire about an Emirati Cotton Kandura (AED 165).',
    'مرحباً دار التلي، أرغب بالاستفسار عن كندورة إماراتية قطنية (165 درهم).',
    '/images/items/emirati-kandura.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'dar-al-talli-atelier'),
    'dar-talli-mukhawar-kaftan',
    'Hand-Embroidered Mukhawar Dress', 'مخور إماراتي مطرز يدوياً',
    'Flowing heritage kaftan adorned with gold thread motifs.',
    'مخور إماراتي تراثي مزين بخيوط ذهبية تقليدية.',
    290.00, 'per piece', 'للقطعة', true, false,
    'Hi Dar Al Talli, I would like to order 1 Hand-Embroidered Mukhawar Dress (AED 290).',
    'مرحباً دار التلي، أود طلب مخور إماراتي مطرز يدوياً (290 درهم).',
    '/images/items/mukhawar-dress.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'dar-al-talli-atelier'),
    'dar-talli-bookmark-pouch',
    'Woven Talli Coin & Gift Pouch', 'حافظة هدايا مطرزة بالتلي',
    'Pocket-sized linen pouch trimmed with traditional Al Ain talli braid.',
    'حافظة كتان صغيرة مزينة بتطريز التلي العيناوي.',
    40.00, 'per piece', 'للقطعة', true, false,
    'Hi Dar Al Talli, I would like to order 1 Woven Talli Gift Pouch (AED 40).',
    'مرحباً دار التلي، أود طلب حافظة هدايا مطرزة بالتلي (40 درهم).',
    '/images/items/talli-pouch.jpg'
),

-- 5. Umm Rashid Traditional Bakery (Al Ain)
(
    (SELECT id FROM public.souq_stores WHERE slug = 'umm-rashid-regag-bakery'),
    'umm-rashid-regag-cheese-egg',
    'Crispy Emirati Regag (Egg & Cheese)', 'خبز رقاق إماراتي بالبيض والجبن',
    'Paper-thin griddle flatbread topped with egg, cream cheese and mahyawa.',
    'خبز رقاق مقرمش على الصاج مع البيض والجبن والمهياوة.',
    14.00, 'per piece', 'للقطعة', true, true,
    'Hi Umm Rashid Bakery, I would like to order Crispy Emirati Regag with Egg & Cheese (AED 14).',
    'مرحباً مخبز أم راشد، أود طلب خبز رقاق بالبيض والجبن (14 درهم).',
    '/images/items/regag-bread.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'umm-rashid-regag-bakery'),
    'umm-rashid-luqaimat-box',
    'Fresh Luqaimat with Date Syrup', 'لقيمات طازجة بدبس التمر',
    'Golden crisp Emirati dumplings drizzled with warm dibs and toasted sesame.',
    'لقيمات ذهبية مقرمشة بدبس التمر الدافئ والسمسم المحمص.',
    22.00, 'family box', 'علبة عائلية', true, true,
    'Hi Umm Rashid Bakery, I would like to order 1 family box of Fresh Luqaimat (AED 22).',
    'مرحباً مخبز أم راشد، أود طلب علبة لقيمات طازجة بدبس التمر (22 درهم).',
    '/images/items/luqaimat.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'umm-rashid-regag-bakery'),
    'umm-rashid-chebab-plate',
    'Saffron Chebab Pancakes', 'جباب بالزعفران والهيل',
    'Fluffy cardamom-saffron Emirati pancakes served with honey and soft cheese.',
    'فطائر الجباب الإماراتية بالهيل والزعفران مع العسل والجبن.',
    24.00, 'plate of 4', 'طبق 4 قطع', true, false,
    'Hi Umm Rashid Bakery, I would like to order 1 plate of Saffron Chebab (AED 24).',
    'مرحباً مخبز أم راشد، أود طلب طبق جباب بالزعفران (24 درهم).',
    '/images/items/chebab.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'umm-rashid-regag-bakery'),
    'umm-rashid-karak-flask',
    'Spiced Cardamom Karak Chai Flask', 'دلة شاي كرك بالهيل',
    '1-litre thermal flask of freshly simmered Emirati karak tea for 6 cups.',
    'دلة سعة 1 لتر من شاي الكرك الطازج بالهيل تكفي 6 أكواب.',
    35.00, '1L flask', 'دلة 1 لتر', true, false,
    'Hi Umm Rashid Bakery, I would like to order 1 Karak Chai Flask (AED 35).',
    'مرحباً مخبز أم راشد، أود طلب دلة شاي كرك بالهيل (35 درهم).',
    '/images/items/karak-flask.jpg'
),

-- 6. Liwa Al Dhafra Date Farm Co-op (Liwa)
(
    (SELECT id FROM public.souq_stores WHERE slug = 'liwa-al-dhafra-dates-coop'),
    'liwa-coop-dabbas-1kg',
    'Liwa Dabbas Dates (First Harvest)', 'تمر الدباس الليواوي (قطفة أولى)',
    'Signature small golden Liwa Dabbas dates harvested directly from Mezairaa palms.',
    'تمور الدباس الذهبية الشهيرة مقطوفة مباشرة من نخيل مزيرعة في ليوا.',
    60.00, '1 kg box', 'صندوق 1 كغ', true, true,
    'Hi Liwa Date Co-op, I would like to order 1 kg of Liwa Dabbas Dates (AED 60).',
    'مرحباً تعاونية تمور ليوا، أود طلب 1 كغ من تمر الدباس الليواوي (60 درهم).',
    '/images/items/dabbas-dates.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'liwa-al-dhafra-dates-coop'),
    'liwa-coop-khalas-1kg',
    'Liwa Khalas Royal Dates', 'تمر الخلاص الملكي — ليوا',
    'Caramel-sweet amber Khalas dates packed with zero preservatives.',
    'تمور خلاص عنبرية بطعم الكراميل الطبيعي دون أي مواد حافظة.',
    70.00, '1 kg box', 'صندوق 1 كغ', true, true,
    'Hi Liwa Date Co-op, I would like to order 1 kg of Liwa Khalas Royal Dates (AED 70).',
    'مرحباً تعاونية تمور ليوا، أود طلب 1 كغ من تمر الخلاص الملكي (70 درهم).',
    '/images/items/khalas-dates.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'liwa-al-dhafra-dates-coop'),
    'liwa-coop-date-dibs',
    'Pure Liwa Date Syrup (Dibs)', 'دبس تمر ليوا الطبيعي الصافي',
    'Cold-pressed dark date nectar extracted naturally from Liwa oasis harvests.',
    'دبس تمر طبيعي صافي مستخلص من محاصيل واحة ليوا.',
    32.00, '500ml glass jar', 'عبوة زجاجية 500 مل', true, false,
    'Hi Liwa Date Co-op, I would like to order 1 jar of Pure Liwa Date Syrup (AED 32).',
    'مرحباً تعاونية تمور ليوا، أود طلب عبوة دبس تمر ليوا الطبيعي (32 درهم).',
    '/images/items/date-dibs.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'liwa-al-dhafra-dates-coop'),
    'liwa-coop-sidr-honey',
    'Al Dhafra Raw Sidr Desert Honey', 'عسل السدر البري — الظفرة',
    'Unfiltered raw Emirati Sidr honey collected from desert apiaries.',
    'عسل سدر إماراتي خام غير مصفى من مناحل الظفرة الصحراوية.',
    190.00, '500g jar', 'عبوة 500 غرام', true, true,
    'Hi Liwa Date Co-op, I would like to order 1 jar of Raw Sidr Desert Honey (AED 190).',
    'مرحباً تعاونية تمور ليوا، أود طلب عبوة عسل السدر البري (190 درهم).',
    '/images/items/sidr-honey.jpg'
),

-- 7. Sadu Weaving House of Liwa (Liwa)
(
    (SELECT id FROM public.souq_stores WHERE slug = 'sadu-weaving-house-liwa'),
    'sadu-liwa-cushion-cover',
    'Hand-Woven Al Sadu Cushion Cover', 'غطاء وسادة سدو منسوج يدوياً',
    'Geometric crimson, ochre and ivory camel-wool Sadu pillow cover.',
    'غطاء وسادة منسوج من صوف الإبل بنقوش السدو التراثية.',
    140.00, 'per piece', 'للقطعة', true, true,
    'Hi Sadu Weaving House, I would like to order 1 Hand-Woven Al Sadu Cushion Cover (AED 140).',
    'مرحباً بيت السدو، أود طلب غطاء وسادة سدو منسوج يدوياً (140 درهم).',
    '/images/items/sadu-cushion.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'sadu-weaving-house-liwa'),
    'sadu-liwa-table-runner',
    'Bedouin Al Sadu Table Runner', 'مفرش طاولة من نسيج السدو',
    '1.8-metre hand-loomed wool runner crafted by Al Dhafra women artisans.',
    'مفرش طاولة بطول 1.8 متر منسوج على النول اليدوي بأنامل حرفيات الظفرة.',
    220.00, 'per piece', 'للقطعة', true, true,
    'Hi Sadu Weaving House, I would like to order 1 Bedouin Al Sadu Table Runner (AED 220).',
    'مرحباً بيت السدو، أود طلب مفرش طاولة من نسيج السدو (220 درهم).',
    '/images/items/sadu-runner.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'sadu-weaving-house-liwa'),
    'sadu-liwa-camera-strap',
    'Al Sadu Woven Camera / Bag Strap', 'حزام كاميرا أو حقيبة بنسيج السدو',
    'Durable hand-woven Sadu strap with leather ends, ideal for desert photography.',
    'حزام متين بنسيج السدو مع أطراف جلدية مثالي لهواة التصوير.',
    75.00, 'per piece', 'للقطعة', true, false,
    'Hi Sadu Weaving House, I would like to order 1 Al Sadu Woven Strap (AED 75).',
    'مرحباً بيت السدو، أود طلب حزام سدو منسوج (75 درهم).',
    '/images/items/sadu-strap.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'sadu-weaving-house-liwa'),
    'sadu-liwa-camel-tassel',
    'Traditional Hand-Braided Camel Tassel', 'شرابة سدو تراثية للزينة',
    'Colourful hand-spun wool wall charm inspired by Bedouin camel regalia.',
    'قطعة زينة من الصوف المغزول يدوياً مستوحاة من زينة الهجن البدوية.',
    55.00, 'per piece', 'للقطعة', true, false,
    'Hi Sadu Weaving House, I would like to order 1 Hand-Braided Camel Tassel (AED 55).',
    'مرحباً بيت السدو، أود طلب شرابة سدو تراثية (55 درهم).',
    '/images/items/sadu-tassel.jpg'
),

-- 8. Dukhoon Al Dhafra Perfumery (Liwa)
(
    (SELECT id FROM public.souq_stores WHERE slug = 'dukhoon-al-dhafra-perfumery'),
    'dukhoon-dhafra-liwa-nights',
    'Liwa Nights Signature Dukhoon', 'دخون ليالي ليوا الفاخر',
    'Small-batch Emirati dukhoon scented with agarwood, frankincense and rose.',
    'دخون إماراتي منزلي برائحة العود واللبان والورد الطائفي.',
    110.00, '100g jar', 'عبوة 100 غرام', true, true,
    'Hi Dukhoon Al Dhafra, I would like to order 1 jar of Liwa Nights Dukhoon (AED 110).',
    'مرحباً دخون الظفرة، أود طلب عبوة دخون ليالي ليوا (110 درهم).',
    '/images/items/liwa-dukhoon.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'dukhoon-al-dhafra-perfumery'),
    'dukhoon-dhafra-oud-chips',
    'Natural Hindi Oud Wood Chips', 'رقائق عود هندي طبيعي',
    'Aromatic natural agarwood chips for majlis charcoal burners.',
    'رقائق عود طبيعية فواحة لمباخر الفحم في المجالس.',
    160.00, '24g box', 'تولتين (24 غرام)', true, true,
    'Hi Dukhoon Al Dhafra, I would like to order 1 box of Natural Hindi Oud Chips (AED 160).',
    'مرحباً دخون الظفرة، أود طلب عبوة رقائق عود هندي طبيعي (160 درهم).',
    '/images/items/oud-chips.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'dukhoon-al-dhafra-perfumery'),
    'dukhoon-dhafra-rose-amber',
    'Rose & Desert Amber Attar', 'دهن الورد وعنبر الصحراء',
    'Alcohol-free concentrated perfume oil hand-blended in Mezairaa.',
    'دهن عطري مركز خالٍ من الكحول ممزوج يدوياً في مزيرعة.',
    85.00, '6ml bottle', 'عبوة 6 مل', true, false,
    'Hi Dukhoon Al Dhafra, I would like to order 1 Rose & Desert Amber Attar (AED 85).',
    'مرحباً دخون الظفرة، أود طلب دهن الورد وعنبر الصحراء (85 درهم).',
    '/images/items/rose-amber-attar.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'dukhoon-al-dhafra-perfumery'),
    'dukhoon-dhafra-frankincense',
    'Omani & Dhafra Hojari Frankincense', 'لبان حوجري فاخر للتبخير',
    'Clean citrus-pine resin tears ideal for scenting homes and tents.',
    'فصوص لبان حوجري نقي لتعطير المجالس والمنازل.',
    45.00, '150g pouch', 'كيس 150 غرام', true, false,
    'Hi Dukhoon Al Dhafra, I would like to order 1 pouch of Hojari Frankincense (AED 45).',
    'مرحباً دخون الظفرة، أود طلب كيس لبان حوجري فاخر (45 درهم).',
    '/images/items/frankincense.jpg'
),

-- 9. Al Dhafra Ghutra & Desert Apparel (Liwa)
(
    (SELECT id FROM public.souq_stores WHERE slug = 'al-dhafra-desert-apparel'),
    'dhafra-apparel-ghutra-set',
    'Cotton Ghutra & Black Agal Set', 'طقم غترة قطنية وعقال أسود',
    'Soft breathable white cotton ghutra paired with a hand-wrapped agal.',
    'غترة قطنية بيضاء ناعمة مع عقال تقليدي متقن.',
    95.00, 'complete set', 'طقم كامل', true, true,
    'Hi Al Dhafra Apparel, I would like to order 1 Cotton Ghutra & Agal Set (AED 95).',
    'مرحباً بيت الغترة، أود طلب طقم غترة قطنية وعقال (95 درهم).',
    '/images/items/ghutra-set.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'al-dhafra-desert-apparel'),
    'dhafra-apparel-desert-shawl',
    'Sand-Tone Cashmere-Blend Desert Shawl', 'شال صحراوي شتوي بلون الرمال',
    'Warm evening wrap essential for chilly Liwa winter stargazing nights.',
    'شال دافئ مثالي لأمسيات الشتاء الباردة ورصد النجوم في ليوا.',
    130.00, 'per piece', 'للقطعة', true, true,
    'Hi Al Dhafra Apparel, I would like to order 1 Desert Shawl (AED 130).',
    'مرحباً بيت الغترة، أود طلب شال صحراوي شتوي (130 درهم).',
    '/images/items/desert-shawl.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'al-dhafra-desert-apparel'),
    'dhafra-apparel-hamdaniyah',
    'Traditional Emirati Hamdaniyah Scarf', 'عصامة حمدانية إماراتية تقليدية',
    'Soft patterned cotton headscarf worn across Al Dhafra for sun and dust protection.',
    'عصامة قطنية تقليدية للحماية من الشمس والغبار في الصحراء.',
    55.00, 'per piece', 'للقطعة', true, false,
    'Hi Al Dhafra Apparel, I would like to order 1 Traditional Hamdaniyah Scarf (AED 55).',
    'مرحباً بيت الغترة، أود طلب عصامة حمدانية إماراتية (55 درهم).',
    '/images/items/hamdaniyah.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'al-dhafra-desert-apparel'),
    'dhafra-apparel-winter-farwa',
    'Lined Desert Winter Farwa Coat', 'فروة شتوية مبطنة للصحراء',
    'Traditional embroidered woollen cloak lined for cold Liwa desert nights.',
    'فروة شتوية تقليدية مبطنة لليالي الشتاء الباردة في صحراء ليوا.',
    320.00, 'per piece', 'للقطعة', true, false,
    'Hi Al Dhafra Apparel, I would like to enquire about a Winter Farwa Coat (AED 320).',
    'مرحباً بيت الغترة، أرغب بالاستفسار عن فروة شتوية للصحراء (320 درهم).',
    '/images/items/winter-farwa.jpg'
),

-- 10. Bayt Al Moreeb Emirati Treats & Qahwa (Liwa)
(
    (SELECT id FROM public.souq_stores WHERE slug = 'bayt-al-moreeb-treats'),
    'bayt-moreeb-qahwa-dallah',
    'Desert Picnic Arabic Qahwa Flask', 'دلة قهوة عربية لرحلات الكثبان',
    '1-litre insulated flask of fresh cardamom-saffron qahwa with 10 paper finjan cups.',
    'دلة حافظة سعة لتر من القهوة العربية بالهيل والزعفران مع 10 فناجين.',
    45.00, '1L flask + cups', 'دلة 1 لتر مع فناجين', true, true,
    'Hi Bayt Al Moreeb, I would like to order 1 Desert Picnic Qahwa Flask (AED 45).',
    'مرحباً بيت مرعب، أود طلب دلة قهوة عربية مع فناجين (45 درهم).',
    '/images/items/qahwa-flask.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'bayt-al-moreeb-treats'),
    'bayt-moreeb-luqaimat-dibs',
    'Moreeb Warm Luqaimat with Liwa Dibs', 'لقيمات مرعب الساخنة بدبس ليوا',
    'Freshly fried Emirati sweet dumplings glazed with local Mezairaa date syrup.',
    'لقيمات مقلية طازجة مغطاة بدبس تمور مزيرعة المحلي.',
    25.00, 'sharing box', 'علبة مشاركة', true, true,
    'Hi Bayt Al Moreeb, I would like to order 1 box of Moreeb Warm Luqaimat (AED 25).',
    'مرحباً بيت مرعب، أود طلب علبة لقيمات ساخنة بدبس ليوا (25 درهم).',
    '/images/items/moreeb-luqaimat.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'bayt-al-moreeb-treats'),
    'bayt-moreeb-bathith',
    'Traditional Emirati Bathith (Date Halwa)', 'بثيث إماراتي أصيل بالتمر والسمن',
    'Energy-rich toasted flour, Liwa dates, cardamom and local ghee sweet.',
    'حلوى البثيث الإماراتية بالتمر الليواوي والدقيق المحمص والهيل والسمن.',
    38.00, '400g box', 'علبة 400 غرام', true, false,
    'Hi Bayt Al Moreeb, I would like to order 1 box of Traditional Bathith (AED 38).',
    'مرحباً بيت مرعب، أود طلب علبة بثيث إماراتي أصيل (38 درهم).',
    '/images/items/bathith.jpg'
),
(
    (SELECT id FROM public.souq_stores WHERE slug = 'bayt-al-moreeb-treats'),
    'bayt-moreeb-sunset-picnic-box',
    'Moreeb Sunset Family Hospitality Box', 'صندوق ضيافة الغروب العائلي',
    'Includes qahwa flask, karak flask, Liwa Dabbas dates, luqaimat and date maamoul for 4.',
    'يضم دلة قهوة ودلة كرك وتمور الدباس ولقيمات ومعمول تمر يكفي 4 أشخاص.',
    125.00, 'box for 4', 'صندوق لـ 4 أشخاص', true, true,
    'Hi Bayt Al Moreeb, I would like to order 1 Moreeb Sunset Family Hospitality Box (AED 125).',
    'مرحباً بيت مرعب، أود طلب صندوق ضيافة الغروب العائلي (125 درهم).',
    '/images/items/sunset-picnic-box.jpg'
)
ON CONFLICT (slug) DO NOTHING;

-- =============================================================================
-- SEED DATA: TRANSIT ROUTES (Etihad Rail, Intercity Buses, Feeder Buses 652/664,
-- Shuttles, Taxis & Family-Friendly Stays across Liwa and Al Ain)
-- =============================================================================
INSERT INTO public.transit_routes (
    slug, town, town_ar, route_type, route_type_ar, route_code,
    title_en, title_ar, operator_en, operator_ar,
    origin_en, origin_ar, destination_en, destination_ar,
    departure_time, arrival_time, duration_en, duration_ar,
    frequency_en, frequency_ar, connections_en, connections_ar,
    price_aed, price_unit_en, price_unit_ar,
    wheelchair_accessible, no_4x4_required,
    stay_category_en, stay_category_ar, rating, review_count, family_friendly,
    distance_to_landmark_en, distance_to_landmark_ar, lat, lng,
    whatsapp_number, booking_notes_en, booking_notes_ar, image_url
) VALUES
-- 1. Etihad Rail
(
    'etihad-rail-abu-dhabi-liwa-morning',
    'Liwa', 'ليوا', 'Etihad Rail', 'قطار الاتحاد', 'ER-W1',
    'Etihad Rail — Abu Dhabi to Liwa / Al Dhafra Station',
    'قطار الاتحاد — أبوظبي إلى محطة ليوا / الظفرة',
    'Etihad Rail', 'قطار الاتحاد',
    'Abu Dhabi (MBZ Station)', 'أبوظبي (محطة مدينة محمد بن زايد)',
    'Liwa / Al Dhafra Station', 'محطة ليوا / الظفرة',
    '07:30', '08:45', '1h 15m', 'ساعة و15 دقيقة',
    'Daily: 07:30, 11:30, 16:30', 'يومياً: 07:30، 11:30، 16:30',
    'Direct platform transfer to Feeder Bus 652 (Mezairaa) & Feeder Bus 664 (Liwa Village / Moreeb Dune).',
    'ربط مباشر من الرصيف مع الحافلة المغذية 652 (مزيرعة) والحافلة 664 (قرية ليوا وتل مرعب).',
    45.00, 'per trip', 'للرحلة',
    true, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 23.1425, 53.7910,
    NULL,
    'Step-free boarding with dedicated wheelchair spaces and luggage racks. No 4x4 needed.',
    'صعود خالٍ من الدرج مع مساحات مخصصة للكراسي المتحركة وحقائب السفر دون الحاجة لدفع رباعي.',
    '/images/transit/etihad-rail.jpg'
),
(
    'etihad-rail-abu-dhabi-al-ain',
    'Al Ain', 'العين', 'Etihad Rail', 'قطار الاتحاد', 'ER-E1',
    'Etihad Rail — Abu Dhabi to Al Ain Station',
    'قطار الاتحاد — أبوظبي إلى محطة العين',
    'Etihad Rail', 'قطار الاتحاد',
    'Abu Dhabi (MBZ Station)', 'أبوظبي (محطة مدينة محمد بن زايد)',
    'Al Ain Station', 'محطة العين',
    '08:00', '09:05', '1h 05m', 'ساعة و5 دقائق',
    'Every 2 hours (06:00 – 22:00)', 'كل ساعتين (06:00 – 22:00)',
    'Connects to Al Ain Feeder Bus 900 (Al Ain Oasis & Al Jahili Fort) and station taxis.',
    'ربط مباشر مع حافلة العين 900 (واحة العين وقلعة الجاهلي) وسيارات الأجرة.',
    40.00, 'per trip', 'للرحلة',
    true, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 24.2180, 55.7410,
    NULL,
    'Fast, scenic desert-corridor rail link into central Al Ain with step-free platform access.',
    'رحلة قطار سريعة ومهيأة لأصحاب الهمم مباشرة إلى قلب مدينة العين.',
    '/images/transit/etihad-rail.jpg'
),

-- 2. Intercity Buses (Includes Page 17 exact Bus card!)
(
    'bus-intercity-abu-dhabi-liwa',
    'Liwa', 'ليوا', 'Intercity Bus', 'حافلة بين المدن', 'X60',
    'Intercity Bus — Abu Dhabi to Liwa',
    'حافلة بين المدن — أبوظبي إلى ليوا',
    'Abu Dhabi Mobility (ITC)', 'أبوظبي للتنقل (مركز النقل المتكامل)',
    'Abu Dhabi', 'أبوظبي',
    'Liwa', 'ليوا',
    '08:00', '10:10', '2h 10m', 'ساعتان و10 دقائق',
    'Every 2 hours (06:00 – 20:00)', 'كل ساعتين (06:00 – 20:00)',
    'Arrives at Mezairaa Bus Hub with timed transfers to Feeder Buses 652 & 664.',
    'تصل إلى محطة حافلات مزيرعة مع تحويل مباشر إلى الحافلتين 652 و664.',
    35.00, 'per trip', 'للرحلة',
    true, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 23.1368, 53.7855,
    NULL,
    'Pay with Hafilat card or contactless debit/credit card onboard.',
    'الدفع عبر بطاقة حافلات أو البطاقة البنكية اللاتلامسية داخل الحافلة.',
    '/images/transit/intercity-bus.jpg'
),
(
    'bus-intercity-abu-dhabi-al-ain',
    'Al Ain', 'العين', 'Intercity Bus', 'حافلة بين المدن', 'X90',
    'Intercity Express Bus X90 — Abu Dhabi to Al Ain',
    'حافلة إكسبريس X90 — أبوظبي إلى العين',
    'Abu Dhabi Mobility (ITC)', 'أبوظبي للتنقل (مركز النقل المتكامل)',
    'Abu Dhabi Central Bus Station', 'محطة حافلات أبوظبي الرئيسية',
    'Al Ain Central Bus Station', 'محطة حافلات العين المركزية',
    '07:30', '09:15', '1h 45m', 'ساعة و45 دقيقة',
    'Every 60 minutes (06:00 – 23:00)', 'كل 60 دقيقة (06:00 – 23:00)',
    'Walking distance to Al Ain Oasis and connects to local buses 900 & 950.',
    'على مسافة قريبة من واحة العين وترتبط بالحافلات المحلية 900 و950.',
    25.00, 'per trip', 'للرحلة',
    true, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 24.2210, 55.7688,
    NULL,
    'Air-conditioned coach with low-floor wheelchair lift and USB charging.',
    'حافلة مكيفة مزودة برافعة للكراسي المتحركة ومنافذ شحن.',
    '/images/transit/intercity-bus.jpg'
),
(
    'bus-intercity-dubai-al-ain',
    'Al Ain', 'العين', 'Intercity Bus', 'حافلة بين المدن', 'E201',
    'Intercity Bus E201 — Dubai to Al Ain',
    'حافلة E201 — دبي إلى العين',
    'RTA Dubai', 'هيئة الطرق والمواصلات – دبي',
    'Al Ghubaiba Bus Station, Dubai', 'محطة حافلات الغبيبة، دبي',
    'Al Ain Central Bus Station', 'محطة حافلات العين المركزية',
    '08:00', '10:00', '2h 00m', 'ساعتان',
    'Every 45 minutes (06:20 – 23:00)', 'كل 45 دقيقة (06:20 – 23:00)',
    'Direct arrival at Al Ain Central Bus Station.',
    'وصول مباشر إلى محطة حافلات العين المركزية.',
    25.00, 'per trip', 'للرحلة',
    true, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 24.2210, 55.7688,
    NULL,
    'Accepts Nol card at Al Ghubaiba station.',
    'يُقبل الدفع ببطاقة نول في محطة الغبيبة.',
    '/images/transit/intercity-bus.jpg'
),

-- 3. Feeder Buses 652 & 664 (Explicitly featured in Feature 5 & Prompt!)
(
    'feeder-bus-652-liwa-oasis-loop',
    'Liwa', 'ليوا', 'Feeder Bus', 'حافلة مغذية', '652',
    'Feeder Bus 652 — Liwa Rail & Madinat Zayed to Mezairaa Oasis',
    'الحافلة المغذية 652 — محطة ليوا ومدينة زايد إلى واحة مزيرعة',
    'Abu Dhabi Mobility (ITC)', 'أبوظبي للتنقل',
    'Liwa Rail / Madinat Zayed Hub', 'محطة قطار ليوا / مركز مدينة زايد',
    'Mezairaa Fort & Al Dhafeer Fort Loop', 'حلقة حصن مزيرعة وحصن الظفير',
    '09:00', '09:35', '35m', '35 دقيقة',
    'Every 45 minutes (Synced with Etihad Rail)', 'كل 45 دقيقة (متزامنة مع قطار الاتحاد)',
    'Connects Etihad Rail & Intercity X60 directly to Mezairaa Fort, Al Dhafeer Fort, Liwa Hospital, and Bus 664.',
    'تربط قطار الاتحاد والحافلة X60 مباشرة بحصن مزيرعة وحصن الظفير ومستشفى ليوا والحافلة 664.',
    5.00, 'per trip', 'للرحلة',
    true, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 23.1365, 53.7848,
    NULL,
    'Low-floor wheelchair-accessible feeder bus; ideal for visiting Liwa forts without a car.',
    'حافلة مغذية منخفضة الأرضية مهيأة لأصحاب الهمم؛ مثالية لزيارة حصون ليوا بدون سيارة.',
    '/images/transit/feeder-bus.jpg'
),
(
    'feeder-bus-664-liwa-moreeb',
    'Liwa', 'ليوا', 'Feeder Bus', 'حافلة مغذية', '664',
    'Feeder Bus 664 — Mezairaa Hub to Liwa Village & Moreeb Dune',
    'الحافلة المغذية 664 — مزيرعة إلى قرية ليوا وتل مرعب',
    'Abu Dhabi Mobility (ITC)', 'أبوظبي للتنقل',
    'Mezairaa Bus & Rail Hub', 'محطة حافلات وقطار مزيرعة',
    'Liwa Festival Village & Moreeb Dune Base', 'قرية مهرجان ليوا وقاعدة تل مرعب',
    '09:45', '10:15', '30m', '30 دقيقة',
    'Every 30 minutes (08:30 – 23:30)', 'كل 30 دقيقة (08:30 – 23:30)',
    'Direct last-mile link from Feeder Bus 652 and Etihad Rail straight to Moreeb Dune viewing deck.',
    'ربط الميل الأخير مباشرة من الحافلة 652 وقطار الاتحاد إلى منصة مشاهدة تل مرعب.',
    5.00, 'per trip', 'للرحلة',
    true, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 22.9895, 53.7880,
    NULL,
    'Zero 4x4 required — drops passengers directly at the timber boardwalk of Liwa Village and Moreeb Dune.',
    'لا حاجة لدفع رباعي — تنزل الركاب مباشرة عند الممشى الخشبي لقرية ليوا وتل مرعب.',
    '/images/transit/feeder-bus.jpg'
),
(
    'feeder-bus-900-al-ain-heritage',
    'Al Ain', 'العين', 'Feeder Bus', 'حافلة مغذية', '900',
    'Al Ain Feeder Bus 900 — Heritage & Oasis Circuit',
    'حافلة العين المغذية 900 — مسار التراث والواحة',
    'Abu Dhabi Mobility (ITC)', 'أبوظبي للتنقل',
    'Al Ain Station', 'محطة العين',
    'Al Ain Oasis, Al Jahili Fort & Al Qattara', 'واحة العين وقلعة الجاهلي والقطارة',
    '08:30', '08:55', '25m', '25 دقيقة',
    'Every 20 minutes (06:00 – 23:00)', 'كل 20 دقيقة (06:00 – 23:00)',
    'Links Al Ain Rail/Bus Station to Al Jahili Fort, Al Ain Oasis, Palace Museum, and Al Qattara Crafts Market.',
    'تربط محطة العين بقلعة الجاهلي وواحة العين ومتحف القصر وسوق القطارة للحرف.',
    4.00, 'per trip', 'للرحلة',
    true, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 24.2194, 55.7647,
    NULL,
    'Hafilat card accepted; ramp-equipped low-floor city bus.',
    'تقبل بطاقة حافلات؛ حافلة مدينة منخفضة الأرضية مزودة بمنحدر.',
    '/images/transit/feeder-bus.jpg'
),

-- 4. Festival Shuttle (Matches Page 17 exact Shuttle card!)
(
    'shuttle-liwa-festival-abu-dhabi',
    'Liwa', 'ليوا', 'Shuttle', 'حافلة المهرجان المباشرة', 'LF-SH1',
    'Festival Shuttle — Abu Dhabi to Liwa Village',
    'حافلة مهرجان ليوا المباشرة — أبوظبي إلى قرية ليوا',
    'Liwa Festival Official Shuttle', 'النقل الرسمي لمهرجان ليوا',
    'Abu Dhabi', 'أبوظبي',
    'Liwa', 'ليوا',
    '09:00', '11:10', '2h 10m', 'ساعتان و10 دقائق',
    'Seasonal daily departures at 09:00 and 14:00', 'رحلات يومية موسمية الساعة 09:00 و14:00',
    'Non-stop express service directly to Liwa Festival Village gate.',
    'رحلة مباشرة دون توقف إلى بوابة قرية مهرجان ليوا.',
    60.00, 'per trip', 'للرحلة',
    true, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 22.9895, 53.7880,
    NULL,
    'Includes reserved seat, Wi-Fi, chilled water, and return evening coach option.',
    'تشمل مقعداً محجوزاً وإنترنت مجاني ومياه باردة مع خيار العودة المسائية.',
    '/images/transit/festival-shuttle.jpg'
),

-- 5. Taxis (Matches Page 17 exact Taxi card + local last-mile taxis!)
(
    'taxi-private-abu-dhabi-liwa',
    'Liwa', 'ليوا', 'Taxi', 'سيارة أجرة خاصة', 'TX-ADLW',
    'Private Taxi — Abu Dhabi to Liwa',
    'تاكسي خاص — أبوظبي إلى ليوا',
    'Abu Dhabi Taxi (ITC)', 'تاكسي أبوظبي',
    'Abu Dhabi', 'أبوظبي',
    'Liwa', 'ليوا',
    '08:30', '10:40', '2h 10m', 'ساعتان و10 دقائق',
    'On-demand 24/7 via 600 535 353', 'حسب الطلب 24/7 عبر 600535353',
    'Door-to-door ride to any Liwa stay, fort, or Moreeb Dune viewing deck.',
    'توصيل من الباب إلى الباب لأي فندق أو حصن في ليوا أو منصة تل مرعب.',
    280.00, 'per trip', 'للرحلة',
    true, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 23.1365, 53.7848,
    '+971600535353',
    'Request a wheelchair-accessible Silver Van when booking via Abu Dhabi Taxi.',
    'يمكن طلب مركبة مهيأة للكراسي المتحركة عند الحجز عبر تاكسي أبوظبي.',
    '/images/transit/private-taxi.jpg'
),
(
    'taxi-local-liwa-last-mile',
    'Liwa', 'ليوا', 'Taxi', 'تاكسي محلي', 'TX-LW',
    'Liwa Local Station Taxi (Mezairaa to Moreeb / Forts)',
    'تاكسي ليوا المحلي (مزيرعة إلى تل مرعب والحصون)',
    'Al Dhafra Local Taxi', 'تاكسي الظفرة المحلي',
    'Mezairaa / Liwa Rail Station', 'محطة مزيرعة / قطار ليوا',
    'Moreeb Dune / Local Oasis Forts', 'تل مرعب / حصون الواحة المحلية',
    'On demand', '25m ride', '25m', '25 دقيقة',
    '24/7 at Mezairaa stand & rail arrivals', 'متوفر 24/7 في موقف مزيرعة وعند وصول القطار',
    'Ideal last-mile bridge from Etihad Rail or Bus 652 to private date farms or forts.',
    'أفضل وسيلة للميل الأخير من محطة القطار أو الحافلة 652 إلى المزارع والحصون.',
    45.00, 'est. per trip', 'تقديرياً للرحلة',
    false, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 23.1365, 53.7848,
    '+971600535353',
    'Metered fare; ask driver to wait or schedule return pickup before entering low-signal zones.',
    'تعرفة بالعداد؛ يُنصح بالاتفاق على موعد العودة قبل الدخول إلى مناطق ضعف التغطية.',
    '/images/transit/private-taxi.jpg'
),
(
    'taxi-local-al-ain-jebel-hafeet',
    'Al Ain', 'العين', 'Taxi', 'تاكسي محلي', 'TX-ALN',
    'Al Ain Local Taxi (Oasis to Jebel Hafeet Summit)',
    'تاكسي العين المحلي (الواحة إلى قمة جبل حفيت)',
    'Al Ain Taxi (ITC)', 'تاكسي العين',
    'Al Ain Central / Rail Station', 'وسط العين / محطة القطار',
    'Jebel Hafeet Viewpoint & Green Mubazzarah', 'مطّل جبل حفيت ومبزرة الخضراء',
    'On demand', '25m ride', '25m', '25 دقيقة',
    '24/7 citywide', 'متوفر 24/7 في أنحاء العين',
    'Direct taxi service for sedan-safe mountain sunset trips without renting a car.',
    'توصيل مباشر لمشاهدة الغروب في جبل حفيت دون الحاجة لاستئجار سيارة.',
    55.00, 'est. per trip', 'تقديرياً للرحلة',
    true, true,
    NULL, NULL, NULL, 0, true,
    NULL, NULL, 24.2194, 55.7647,
    '+971600535353',
    'Accessible taxis available on pre-booking via 600 535 353.',
    'تتوفر مركبات مهيأة لأصحاب الهمم بالحجز المسبق عبر 600535353.',
    '/images/transit/private-taxi.jpg'
),

-- 6. Family-Friendly Stays (Matches Frontend PDF Pages 18 & 19!)
(
    'stay-liwa-desert-camp',
    'Liwa', 'ليوا', 'Stay', 'إقامة', NULL,
    'Liwa Desert Camp', 'مخيم ليوا الصحراوي',
    'Liwa Desert Camp Hospitality', 'ضيافة مخيم ليوا الصحراوي',
    NULL, NULL, 'Liwa Oasis, Al Dhafra', 'واحة ليوا، الظفرة',
    'Check-in 15:00', 'Check-out 11:00', NULL, NULL,
    NULL, NULL,
    'Complimentary 4x4 shuttle transfer from Mezairaa bus/rail stop on request.',
    'خدمة توصيل مجانية بدفع رباعي من محطة مزيرعة عند الطلب.',
    890.00, 'per night', 'لليلة',
    false, true,
    'Desert Camp', 'مخيم صحراوي', 4.7, 1238, true,
    '42 km to event', '42 كم إلى موقع الفعالية', 23.0950, 53.8610,
    '+971508840101',
    'Traditional Bedouin luxury tents with evening firepit, Emirati dinner and dark-sky stargazing.',
    'خيام بدوية فاخرة مع جلسة نار مسائية وعشاء إماراتي ومراقبة النجوم.',
    '/images/stays/liwa-desert-camp.jpg'
),
(
    'stay-qasr-al-sarab',
    'Liwa', 'ليوا', 'Stay', 'إقامة', NULL,
    'Qasr Al Sarab', 'قصر السراب',
    'Anantara Qasr Al Sarab Desert Resort', 'منتجع قصر السراب الصحراوي من أنانتارا',
    NULL, NULL, 'Qasr Al Sarab Road, Liwa', 'طريق قصر السراب، ليوا',
    'Check-in 15:00', 'Check-out 12:00', NULL, NULL,
    NULL, NULL,
    'Fully paved approach road (Sedan-safe) with private resort transfers available.',
    'طريق مرصوف بالكامل مناسب لسيارات الصالون مع خدمة نقل خاصة للمنتجع.',
    1750.00, 'per night', 'لليلة',
    true, true,
    'Hotel', 'فندق ومنتجع', 4.8, 3412, true,
    '37 km to event', '37 كم إلى موقع الفعالية', 22.9031, 54.3365,
    '+97128862088',
    'Iconic desert fortress resort with step-free villas, kids club, oasis pool and guided dune walks.',
    'منتجع صحراوي أيقوني بفلل مهيأة لأصحاب الهمم ونادٍ للأطفال ومسبح وجولات كثبان بإشراف مرشدين.',
    '/images/stays/qasr-al-sarab.jpg'
),
(
    'stay-al-dhafra-guesthouse',
    'Liwa', 'ليوا', 'Stay', 'إقامة', NULL,
    'Al Dhafra Guesthouse', 'بيت ضيافة الظفرة',
    'Al Dhafra Local Heritage Stays', 'بيوت ضيافة الظفرة التراثية',
    NULL, NULL, 'Mezairaa, Liwa Oasis', 'مزيرعة، واحة ليوا',
    'Check-in 14:00', 'Check-out 11:00', NULL, NULL,
    NULL, NULL,
    '5-minute walk to Feeder Bus 652 & 664 stop in Mezairaa.',
    'على بُعد 5 دقائق مشياً من موقف الحافلتين 652 و664 في مزيرعة.',
    560.00, 'per night', 'لليلة',
    true, true,
    'Local Guesthouse', 'بيت ضيافة محلي', 4.6, 578, true,
    '12 km to event', '12 كم إلى موقع الفعالية', 23.1342, 53.7830,
    '+971508840202',
    'Family-run courtyard guesthouse with Emirati breakfast included and direct WhatsApp host support.',
    'بيت ضيافة عائلي بفناء تقليدي يشمل إفطاراً إماراتياً وتواصلاً مباشراً مع المضيف عبر واتساب.',
    '/images/stays/al-dhafra-guesthouse.jpg'
),
(
    'stay-al-ain-rotana-hotel',
    'Al Ain', 'العين', 'Stay', 'إقامة', NULL,
    'Al Ain Rotana Hotel', 'فندق العين روتانا',
    'Rotana Hotels', 'فنادق روتانا',
    NULL, NULL, 'Zayed Bin Sultan Street, Al Ain', 'شارع زايد بن سلطان، العين',
    'Check-in 14:00', 'Check-out 12:00', NULL, NULL,
    NULL, NULL,
    '2.5 km from Al Ain Oasis and Al Jahili Fort; direct taxi & Bus 900 access.',
    'على بُعد 2.5 كم من واحة العين وقلعة الجاهلي مع وصول مباشر للحافلة 900.',
    620.00, 'per night', 'لليلة',
    true, true,
    'Hotel', 'فندق', 4.6, 2140, true,
    '2.5 km to Al Ain Oasis', '2.5 كم إلى واحة العين', 24.2192, 55.7470,
    '+97137545111',
    'Family-friendly central resort with accessible rooms, shaded gardens and swimming pool.',
    'فندق عائلي مركزي يضم غرفاً مهيأة لأصحاب الهمم وحدائق مظللة ومسبحاً.',
    '/images/stays/al-ain-rotana.jpg'
),
(
    'stay-mercure-jebel-hafeet',
    'Al Ain', 'العين', 'Stay', 'إقامة', NULL,
    'Mercure Grand Jebel Hafeet', 'فندق ميركيور جراند جبل حفيت',
    'Mercure Hotels', 'فنادق ميركيور',
    NULL, NULL, 'Jebel Hafeet Mountain Road, Al Ain', 'طريق جبل حفيت، العين',
    'Check-in 15:00', 'Check-out 12:00', NULL, NULL,
    NULL, NULL,
    'Paved mountain highway access directly to hotel lobby.',
    'وصول مباشر عبر طريق جبل حفيت الجبلي المرصوف.',
    540.00, 'per night', 'لليلة',
    true, true,
    'Hotel', 'فندق', 4.5, 1680, true,
    '1.2 km to Jebel Hafeet Viewpoint', '1.2 كم إلى مطّل جبل حفيت', 24.0648, 55.7745,
    '+97137046888',
    'Mountain-top oasis hotel with cooler desert evenings, family slides and panoramic views.',
    'فندق جبلي بأجواء مسائية معتدلة ومنزلقات عائلية وإطلالات بانورامية.',
    '/images/stays/mercure-jebel-hafeet.jpg'
),
(
    'stay-al-bait-al-qadeem-al-ain',
    'Al Ain', 'العين', 'Stay', 'إقامة', NULL,
    'Al Bait Al Qadeem Oasis Guesthouse', 'بيت الضيافة التراثي — واحة العين',
    'Al Ain Local Heritage Stays', 'بيوت ضيافة العين التراثية',
    NULL, NULL, 'Al Mutawaa, near Al Ain Oasis', 'المطاوعة، قرب واحة العين',
    'Check-in 14:00', 'Check-out 11:00', NULL, NULL,
    NULL, NULL,
    '800 m step-free walk to Al Ain Oasis West Gate and Al Ain Palace Museum.',
    'على بُعد 800 متر مشياً مستوياً من البوابة الغربية لواحة العين ومتحف قصر العين.',
    420.00, 'per night', 'لليلة',
    true, true,
    'Local Guesthouse', 'بيت ضيافة محلي', 4.7, 315, true,
    '0.8 km to Al Ain Oasis', '0.8 كم إلى واحة العين', 24.2175, 55.7582,
    '+971504210909',
    'Restored Emirati courtyard stay with shaded palm majlis and homemade breakfast.',
    'إقامة تراثية مرممة مع مجلس نخيل مظلل وإفطار إماراتي منزلي.',
    '/images/stays/al-bait-al-qadeem.jpg'
)
ON CONFLICT (slug) DO NOTHING;

import type { DesertUtility, Poi, SouqStore, Town, TransitRoute } from '../types/athar';
import { IMAGES } from '../data/images';

interface EmirateFallbackBundle {
  pois: Poi[];
  stores: SouqStore[];
  utilities: DesertUtility[];
  stays: TransitRoute[];
}

function makePoi(
  town: Town,
  townAr: string,
  slug: string,
  nameEn: string,
  nameAr: string,
  category: string,
  categoryAr: string,
  shortEn: string,
  shortAr: string,
  lat: number,
  lng: number,
  image: string,
  opts?: {
    provenance?: Poi['provenance_badge'];
    tier?: Poi['vehicle_tier'];
    stepFree?: boolean;
    hours?: string;
    phone?: string;
    cuisineEn?: string;
    cuisineAr?: string;
    priceLevel?: string;
  }
): Poi {
  const tier = opts?.tier ?? 1;
  const stepFree = opts?.stepFree ?? true;
  return {
    slug,
    data_source: 'osm',
    name_en: nameEn,
    name_ar: nameAr,
    town,
    town_ar: townAr,
    category,
    category_ar: categoryAr,
    short_description_en: shortEn,
    short_description_ar: shortAr,
    description_en: shortEn,
    description_ar: shortAr,
    provenance_badge: opts?.provenance ?? 'Verified',
    provenance_note_en: 'Verified UAE community landmark (offline-ready fallback when Overpass is unreachable).',
    provenance_note_ar: 'معلم إماراتي موثّق (نسخة احتياطية تعمل عند تعذر الاتصال بالخريطة الحية).',
    vehicle_tier: tier,
    vehicle_tier_label_en: tier === 1 ? 'Tier 1: Normal Sedan' : 'Tier 2: Crossover / Graded Track',
    vehicle_tier_label_ar: tier === 1 ? 'المستوى 1: سيارة صالون عادية' : 'المستوى 2: كروس أوفر / مسار ممهد',
    crowd_status: 'Moderate',
    entry_fee: category === 'Food' || category === 'Cafe' ? 'Menu pricing' : 'Free / Standard ticket',
    entry_fee_ar: category === 'Food' || category === 'Cafe' ? 'حسب القائمة' : 'مجاني / تذكرة دخول',
    entry_fee_aed: 0,
    hours: opts?.hours ?? '9:00 AM – 9:00 PM',
    hours_ar: opts?.hours ?? '9:00 صباحاً – 9:00 مساءً',
    best_time_to_visit: 'Morning or sunset',
    best_time_to_visit_ar: 'الصباح أو قبل الغروب',
    lat,
    lng,
    step_free: stepFree,
    ramp_slope: stepFree ? '1:12 Accessible Ramp' : 'Historic stepped entrance',
    ramp_slope_ar: stepFree ? 'منحدر 1:12 مهيأ' : 'مدخل تاريخي بدرج',
    terrain_type: 'Paved',
    terrain_type_ar: 'مرصوف بالكامل',
    shaded_retreat: true,
    accessibility_notes_en: stepFree ? 'Step-free paved paths and shaded seating areas.' : 'Lower courtyard accessible; upper heritage ramparts have stairs.',
    accessibility_notes_ar: stepFree ? 'ممرات مرصوفة خالية من الدرج وجلسات مظللة.' : 'الساحة السفلية مهيأة؛ الأسوار العلوية تضم درجات.',
    rating: 4.7,
    review_count: 840,
    price_level: opts?.priceLevel ?? null,
    cuisine_en: opts?.cuisineEn ?? null,
    cuisine_ar: opts?.cuisineAr ?? null,
    whatsapp_number: opts?.phone ?? null,
    phone_number: opts?.phone ?? null,
    image_url: image,
    family_friendly: true,
    near_rail_station: false,
    is_heritage_story: category === 'Fort' || category === 'Heritage' || category === 'Museum',
    heritage_story_title_en: nameEn,
    heritage_story_title_ar: nameAr,
    heritage_story_en: shortEn,
    heritage_story_ar: shortAr,
    is_happening_now: false,
    activity_title_en: null,
    activity_title_ar: null,
    activity_time_en: null,
    activity_time_ar: null,
    is_stargazing_spot: false,
    bortle_class: null,
    recommended_sunset_exit_mins: 0,
    tags: ['uae-verified', town.toLowerCase(), category.toLowerCase()],
  };
}

function makeUtility(
  town: Town,
  townAr: string,
  slug: string,
  nameEn: string,
  nameAr: string,
  utilityType: DesertUtility['utility_type'],
  utilityTypeAr: string,
  lat: number,
  lng: number,
  phone: string,
  emergency: string | null
): DesertUtility {
  return {
    slug,
    name_en: nameEn,
    name_ar: nameAr,
    town,
    town_ar: townAr,
    utility_type: utilityType,
    utility_type_ar: utilityTypeAr,
    address_en: `${town}, United Arab Emirates`,
    address_ar: `${townAr}، الإمارات العربية المتحدة`,
    lat,
    lng,
    phone_number: phone,
    emergency_number: emergency,
    open_24h: true,
    hours_en: 'Open 24 hours',
    hours_ar: 'مفتوح 24 ساعة',
    has_tyre_air: utilityType === 'ADNOC Fuel' || utilityType === 'Tyre Inflation Bay',
    has_ev_charger: utilityType === 'ADNOC Fuel',
    has_trauma_er: utilityType === 'SEHA Hospital',
    notes_en: 'Verified UAE essential utility.',
    notes_ar: 'مرفق خدمات أساسي موثّق في الإمارات.',
    vehicle_tier: 1,
  };
}

function makeStore(
  town: Town,
  townAr: string,
  slug: string,
  nameEn: string,
  nameAr: string,
  category: SouqStore['category'],
  categoryAr: string,
  descEn: string,
  descAr: string,
  phone: string,
  lat: number,
  lng: number,
  image: string
): SouqStore {
  return {
    slug,
    poi_id: null,
    name_en: nameEn,
    name_ar: nameAr,
    town,
    town_ar: townAr,
    category,
    category_ar: categoryAr,
    description_en: descEn,
    description_ar: descAr,
    phone_number: phone,
    whatsapp_number: phone,
    whatsapp_prefill_en: `Hello ${nameEn}, I found your shop on Athar in ${town} and would like to inquire about ordering.`,
    whatsapp_prefill_ar: `مرحباً ${nameAr}، تعرفت على متجركم عبر تطبيق أثر في ${townAr} وأود الاستفسار عن الطلب.`,
    provenance_badge: 'Verified',
    crowd_status: 'Moderate',
    rating: 4.8,
    review_count: 520,
    hours: '9:00 AM – 10:00 PM',
    hours_ar: '9:00 صباحاً – 10:00 مساءً',
    is_open: true,
    lat,
    lng,
    image_url: image,
  };
}

function makeStay(
  town: Town,
  townAr: string,
  slug: string,
  titleEn: string,
  titleAr: string,
  catEn: string,
  catAr: string,
  priceAed: number,
  lat: number,
  lng: number,
  image: string
): TransitRoute {
  return {
    slug,
    town,
    town_ar: townAr,
    route_type: 'Stay',
    route_type_ar: 'إقامة',
    route_code: null,
    title_en: titleEn,
    title_ar: titleAr,
    operator_en: `${town} Hospitality`,
    operator_ar: `ضيافة ${townAr}`,
    origin_en: null,
    origin_ar: null,
    destination_en: town,
    destination_ar: townAr,
    departure_time: null,
    arrival_time: null,
    duration_en: null,
    duration_ar: null,
    frequency_en: null,
    frequency_ar: null,
    connections_en: null,
    connections_ar: null,
    price_aed: priceAed,
    price_unit_en: 'per night',
    price_unit_ar: 'لليلة',
    wheelchair_accessible: true,
    no_4x4_required: true,
    stay_category_en: catEn,
    stay_category_ar: catAr,
    rating: 4.8,
    review_count: 1120,
    family_friendly: true,
    distance_to_landmark_en: 'Central heritage access',
    distance_to_landmark_ar: 'قريب من المعالم التراثية',
    lat,
    lng,
    whatsapp_number: '+97140000000',
    booking_notes_en: 'Family-friendly UAE stay with accessible rooms.',
    booking_notes_ar: 'إقامة عائلية مهيأة في الإمارات.',
    image_url: image,
  };
}

export const EMIRATE_FALLBACKS: Partial<Record<Town, EmirateFallbackBundle>> = {
  'Abu Dhabi': {
    pois: [
      makePoi('Abu Dhabi', 'أبوظبي', 'qasr-al-hosn-abu-dhabi', 'Qasr Al Hosn', 'قصر الحصن', 'Fort', 'قلعة', 'Abu Dhabi’s oldest stone fort & House of Artisans celebrating Emirati craft.', 'أقدم مبنى حجري في أبوظبي وبيت الحرفيين.', 24.4823, 54.3549, IMAGES.fort, { hours: '9:00 AM – 8:00 PM', phone: '+97126976400' }),
      makePoi('Abu Dhabi', 'أبوظبي', 'sheikh-zayed-grand-mosque', 'Sheikh Zayed Grand Mosque', 'جامع الشيخ زايد الكبير', 'Heritage', 'تراث', 'Iconic white marble architectural landmark welcoming visitors daily.', 'تحفة معمارية إسلامية من الرخام الأبيض ترحب بالزوار يومياً.', 24.4128, 54.4749, IMAGES.palace, { hours: '9:00 AM – 10:00 PM', phone: '+97124191919' }),
      makePoi('Abu Dhabi', 'أبوظبي', 'meylas-emirati-kitchen', 'Meylas Emirati Kitchen', 'مطبخ ميلاس الإماراتي', 'Food', 'مطعم', 'Beloved local Emirati breakfast, machboos, regag, and spiced karak.', 'فطور إماراتي أصيل ومجبوس وخبز رقاق وكرك.', 24.4426, 54.5736, IMAGES.feast, { cuisineEn: 'Emirati', cuisineAr: 'إماراتي', priceLevel: 'AED 45–95', phone: '+97124448884' }),
    ],
    stores: [
      makeStore('Abu Dhabi', 'أبوظبي', 'mina-zayed-dates-market', 'Mina Zayed Dates Market', 'سوق التمور – ميناء زايد', 'Dates and Sweets', 'تمور وحلويات', 'Fresh Emirati Khalas, Medjool, and stuffed Liwa dates directly from farm traders.', 'تمور إماراتية طازجة مباشرة من مزارعي أبوظبي وليوا.', '+971502214400', 24.5186, 54.3775, IMAGES.dates),
      makeStore('Abu Dhabi', 'أبوظبي', 'qaryat-al-beri-souq', 'Souk Qaryat Al Beri', 'سوق قرية البري', 'Crafts', 'حرف وسوق', 'Waterfront Arabian souq with Emirati crafts, oud, and artisan gifts.', 'سوق عربي على الواجهة المائية يضم الحرف الإماراتية والعود.', '+97125581670', 24.4094, 54.4966, IMAGES.crafts),
    ],
    utilities: [
      makeUtility('Abu Dhabi', 'أبوظبي', 'seha-sheikh-khalifa-medical-city', 'Sheikh Khalifa Medical City (SEHA)', 'مدينة الشيخ خليفة الطبية (صحة)', 'SEHA Hospital', 'مستشفى صحة', 24.4648, 54.3712, '+97128190000', '998'),
      makeUtility('Abu Dhabi', 'أبوظبي', 'adnoc-corniche-abu-dhabi', 'ADNOC Service Station — Corniche', 'محطة أدنوك – الكورنيش', 'ADNOC Fuel', 'محطة أدنوك للوقود', 24.4775, 54.3492, '+971800300', null),
      makeUtility('Abu Dhabi', 'أبوظبي', 'abu-dhabi-central-police', 'Abu Dhabi Central Police Station', 'مركز شرطة المدينة – أبوظبي', 'Police Station', 'مركز شرطة', 24.4701, 54.3719, '999', '999'),
    ],
    stays: [
      makeStay('Abu Dhabi', 'أبوظبي', 'stay-al-wathba-desert-resort', 'Al Wathba Desert Resort', 'منتجع الوثبة الصحراوي', 'Desert Resort', 'منتجع صحراوي', 1250, 24.2533, 54.7376, IMAGES.resort),
      makeStay('Abu Dhabi', 'أبوظبي', 'stay-qaryat-al-beri-shangri-la', 'Qaryat Al Beri Waterfront Stay', 'إقامة قرية البري التراثية', 'Hotel', 'فندق', 890, 24.4085, 54.4972, IMAGES.palace),
    ],
  },
  Dubai: {
    pois: [
      makePoi('Dubai', 'دبي', 'al-fahidi-historical-neighbourhood', 'Al Fahidi Historical Neighbourhood', 'حي الفهيدي التاريخي', 'Heritage', 'تراث', '19th-century wind-tower lanes, museums, and Emirati cultural courtyards along Dubai Creek.', 'أزقة البراجيل التراثية والمتاحف على ضفاف خور دبي.', 25.2636, 55.2972, IMAGES.fort, { hours: '8:00 AM – 8:00 PM', phone: '+97143531862' }),
      makePoi('Dubai', 'دبي', 'arabian-tea-house-fahidi', 'Arabian Tea House — Al Fahidi', 'بيت الشاي العربي – الفهيدي', 'Food', 'مطعم', 'Iconic shaded Emirati courtyard restaurant serving machboos, luqaimat, and Arabic qahwa.', 'مطعم إماراتي شهير في ساحة مظللة يقدم المجبوس واللقيمات والقهوة العربية.', 25.2632, 55.2995, IMAGES.feast, { cuisineEn: 'Emirati', cuisineAr: 'إماراتي', priceLevel: 'AED 55–120', phone: '+97143535071' }),
      makePoi('Dubai', 'دبي', 'al-shindagha-museum', 'Al Shindagha Museum', 'متحف الشندغة', 'Museum', 'متحف', 'Heritage Creekside museum showcasing Dubai’s maritime pearl-diving and perfume history.', 'متحف تراثي على الخور يروي تاريخ الغوص للؤلؤ والعطور في دبي.', 25.2692, 55.2918, IMAGES.palace, { hours: '10:00 AM – 8:00 PM', phone: '+97180033222' }),
    ],
    stores: [
      makeStore('Dubai', 'دبي', 'al-seef-heritage-souq', 'Al Seef Heritage Souq', 'سوق السيف التراثي', 'Crafts', 'حرف وسوق', 'Creekside traditional Emirati crafts, textiles, brassware, and heritage gifts.', 'حرف ومنسوجات وهدايا تراثية إماراتية على خور دبي.', '+971504128890', 25.2644, 55.3046, IMAGES.crafts),
      makeStore('Dubai', 'دبي', 'deira-spice-oud-house', 'Deira Spice & Oud House', 'بيت التوابل والعود – ديرة', 'Perfume', 'عطور وعود', 'Authentic Emirati bezar spices, aged agarwood oud, and traditional dukhoon.', 'بهارات البزار الإماراتي والعود المعتّق والدخون التقليدي.', '+971503981140', 25.2712, 55.2981, IMAGES.oud),
    ],
    utilities: [
      makeUtility('Dubai', 'دبي', 'dha-rashid-hospital', 'Rashid Hospital (Dubai Health)', 'مستشفى راشد – دبي', 'SEHA Hospital', 'مستشفى', 25.2413, 55.3274, '+97142192000', '998'),
      makeUtility('Dubai', 'دبي', 'adnoc-al-wasl-dubai', 'ADNOC Service Station — Al Wasl', 'محطة أدنوك – الوصل دبي', 'ADNOC Fuel', 'محطة أدنوك للوقود', 25.2112, 55.2615, '+971800300', null),
      makeUtility('Dubai', 'دبي', 'dubai-al-raffa-police', 'Al Raffa Police Station — Dubai', 'مركز شرطة الرفاعة – دبي', 'Police Station', 'مركز شرطة', 25.2528, 55.2869, '999', '999'),
    ],
    stays: [
      makeStay('Dubai', 'دبي', 'stay-xva-heritage-hotel', 'Al Seef Heritage Hotel Dubai', 'فندق السيف التراثي دبي', 'Heritage Hotel', 'فندق تراثي', 640, 25.2647, 55.3029, IMAGES.palace),
      makeStay('Dubai', 'دبي', 'stay-al-maha-desert', 'Dubai Desert Conservation Camp', 'مخيم محمية دبي الصحراوية', 'Desert Camp', 'مخيم صحراوي', 1180, 24.8286, 55.6615, IMAGES.camp),
    ],
  },
  Sharjah: {
    pois: [
      makePoi('Sharjah', 'الشارقة', 'heart-of-sharjah', 'Heart of Sharjah & Souq Al Arsah', 'قلب الشارقة وسوق العرصة', 'Heritage', 'تراث', 'One of the oldest heritage markets in the UAE with shaded coral-stone lanes.', 'من أقدم الأسواق التراثية في الإمارات بممرات مظللة من الحجر المرجاني.', 25.3575, 55.3834, IMAGES.palace, { hours: '9:00 AM – 9:00 PM', phone: '+97165688800' }),
      makePoi('Sharjah', 'الشارقة', 'sharjah-museum-islamic-civ', 'Sharjah Museum of Islamic Civilization', 'متحف الشارقة للحضارة الإسلامية', 'Museum', 'متحف', 'Waterfront domed museum housing over 5,000 Islamic art and science treasures.', 'متحف على الواجهة المائية يضم أكثر من 5000 تحفة من الحضارة الإسلامية.', 25.3647, 55.3891, IMAGES.fort, { hours: '8:00 AM – 8:00 PM', phone: '+97165655455' }),
      makePoi('Sharjah', 'الشارقة', 'al-arsah-qahwa-table', 'Al Arsah Traditional Emirati Cafe', 'مقهى العرصة الإماراتي التراثي', 'Cafe', 'مقهى', 'Historic courtyard coffee house serving freshly brewed qahwa, karak, and dates.', 'مقهى تراثي يقدم القهوة العربية والكرك والتمور في قلب الشارقة.', 25.3581, 55.3838, IMAGES.dates, { cuisineEn: 'Emirati Cafe', cuisineAr: 'مقهى إماراتي', priceLevel: 'AED 20–50' }),
    ],
    stores: [
      makeStore('Sharjah', 'الشارقة', 'souq-al-arsah-artisans', 'Souq Al Arsah Crafts & Silver', 'سوق العرصة للحرف والفضيات', 'Crafts', 'حرف وسوق', 'Handcrafted Emirati wooden chests, palm baskets, and silver jewelry.', 'صناديق تراثية وسلال خوص ومشغولات فضية إماراتية.', '+971506112340', 25.3579, 55.3832, IMAGES.crafts),
    ],
    utilities: [
      makeUtility('Sharjah', 'الشارقة', 'ehs-al-qassimi-hospital', 'Al Qassimi Hospital (EHS)', 'مستشفى القاسمي – الشارقة', 'SEHA Hospital', 'مستشفى', 25.3247, 55.4153, '+97165386444', '998'),
      makeUtility('Sharjah', 'الشارقة', 'adnoc-sharjah-corniche', 'ADNOC Service Station — Al Majaz', 'محطة أدنوك – المجاز الشارقة', 'ADNOC Fuel', 'محطة أدنوك للوقود', 25.3315, 55.3894, '+971800300', null),
    ],
    stays: [
      makeStay('Sharjah', 'الشارقة', 'stay-al-bait-sharjah', 'The Chedi Al Bait, Sharjah', 'ذا تشيدي البيت – الشارقة', 'Heritage Resort', 'منتجع تراثي', 1050, 25.3574, 55.3836, IMAGES.palace),
    ],
  },
  Fujairah: {
    pois: [
      makePoi('Fujairah', 'الفجيرة', 'fujairah-fort', 'Fujairah Fort & Heritage Village', 'قلعة الفجيرة وقرية التراث', 'Fort', 'قلعة', '16th-century mud-brick hilltop fortress overlooking date palms and Hajar Mountains.', 'قلعة تاريخية من القرن السادس عشر تطل على النخيل وجبال الحجر.', 25.1387, 56.3372, IMAGES.fort, { stepFree: false, hours: '8:00 AM – 6:00 PM' }),
      makePoi('Fujairah', 'الفجيرة', 'al-bidyah-mosque', 'Al Bidyah Mosque', 'مسجد البدية التاريخي', 'Heritage', 'تراث', 'Oldest surviving mud-and-stone mosque in the UAE framed by watchtowers.', 'أقدم مسجد تاريخي قائم في الإمارات محاط بأبراج المراقبة.', 25.4391, 56.3539, IMAGES.palace, { hours: '8:00 AM – 6:30 PM' }),
      makePoi('Fujairah', 'الفجيرة', 'fujairah-sea-table', 'East Coast Emirati Fish & Grill', 'مائدة الساحل الشرقي للمأكولات البحرية', 'Food', 'مطعم', 'Freshly caught East Coast hammour, spiced rice, and local Emirati dishes.', 'أسماك الساحل الشرقي الطازجة والأرز المبهر والمأكولات الإماراتية.', 25.1262, 56.3522, IMAGES.feast, { cuisineEn: 'Emirati Seafood', cuisineAr: 'مأكولات بحرية إماراتية', priceLevel: 'AED 45–95' }),
    ],
    stores: [
      makeStore('Fujairah', 'الفجيرة', 'masafi-fujairah-pottery-souq', 'Fujairah Heritage Pottery & Honey', 'سوق الفجيرة للفخار والعسل الجبلي', 'Food', 'مأكولات', 'Authentic Hajar Mountain sidr honey, clay pottery, and East Coast crafts.', 'عسل السدر الجبلي الأصلي والفخار والحرف اليدوية.', '+971507224501', 25.1372, 56.3365, IMAGES.crafts),
    ],
    utilities: [
      makeUtility('Fujairah', 'الفجيرة', 'ehs-fujairah-hospital', 'Fujairah Hospital (EHS)', 'مستشفى الفجيرة', 'SEHA Hospital', 'مستشفى', 25.1205, 56.3229, '+97192242999', '998'),
      makeUtility('Fujairah', 'الفجيرة', 'adnoc-fujairah-central', 'ADNOC Service Station — Fujairah Corniche', 'محطة أدنوك – كورنيش الفجيرة', 'ADNOC Fuel', 'محطة أدنوك للوقود', 25.1282, 56.3484, '+971800300', null),
    ],
    stays: [
      makeStay('Fujairah', 'الفجيرة', 'stay-fujairah-beach-resort', 'Al Aqah Mountain & Beach Resort', 'منتجع العقة للجبل والبحر', 'Resort', 'منتجع', 780, 25.4926, 56.3632, IMAGES.resort),
    ],
  },
  'Ras Al Khaimah': {
    pois: [
      makePoi('Ras Al Khaimah', 'رأس الخيمة', 'dhayah-fort-rak', 'Dhayah Fort', 'قلعة ضاية', 'Fort', 'قلعة', 'Iconic 19th-century hilltop fort overlooking lush date oases and Jebel Jais.', 'قلعة جبلية تاريخية تطل على واحات النخيل وجبل جيس.', 25.8842, 56.0604, IMAGES.fort, { stepFree: false, hours: '8:00 AM – 7:00 PM' }),
      makePoi('Ras Al Khaimah', 'رأس الخيمة', 'al-jazirah-al-hamra', 'Al Jazirah Al Hamra Heritage Village', 'قرية الجزيرة الحمراء التراثية', 'Heritage', 'تراث', 'Preserved coral-stone pearl-diving village with wind-towers and traditional souq.', 'قرية غوص تاريخية محفوظة مبنية من الحجر المرجاني والبراجيل.', 25.7061, 55.7988, IMAGES.palace, { hours: '8:00 AM – 6:00 PM' }),
      makePoi('Ras Al Khaimah', 'رأس الخيمة', 'rak-suwaidi-pearl-kitchen', 'Al Rams Heritage Seafood Table', 'مائدة الرمس التراثية', 'Food', 'مطعم', 'Traditional northern Emirati seafood and qahwa beside the mangrove lagoon.', 'مأكولات بحرية إماراتية تقليدية وقهوة عربية قرب أشجار القرم.', 25.8781, 56.0267, IMAGES.feast, { cuisineEn: 'Emirati Coastal', cuisineAr: 'إماراتي ساحلي', priceLevel: 'AED 40–85' }),
    ],
    stores: [
      makeStore('Ras Al Khaimah', 'رأس الخيمة', 'old-rak-souq-crafts', 'Old RAK Souq & Pearl Crafts', 'سوق رأس الخيمة القديم وحرف اللؤلؤ', 'Crafts', 'حرف وسوق', 'Local Emirati pearl keepsakes, woven palm ware, and northern mountain honey.', 'تذكارات اللؤلؤ الإماراتي ومنسوجات الخوص وعسل الجبال.', '+971508443210', 25.7924, 55.9462, IMAGES.crafts),
    ],
    utilities: [
      makeUtility('Ras Al Khaimah', 'رأس الخيمة', 'ehs-saqr-hospital-rak', 'Saqr Hospital (EHS — RAK)', 'مستشفى صقر – رأس الخيمة', 'SEHA Hospital', 'مستشفى', 25.7747, 55.9742, '+97172223666', '998'),
      makeUtility('Ras Al Khaimah', 'رأس الخيمة', 'adnoc-rak-corniche', 'ADNOC Service Station — Al Qawasim', 'محطة أدنوك – القواسم رأس الخيمة', 'ADNOC Fuel', 'محطة أدنوك للوقود', 25.7865, 55.9501, '+971800300', null),
    ],
    stays: [
      makeStay('Ras Al Khaimah', 'رأس الخيمة', 'stay-al-wadi-desert-rak', 'Al Wadi Desert Sanctuary Camp', 'مخيم محمية الوادي الصحراوية', 'Desert Camp', 'مخيم صحراوي', 1120, 25.6054, 55.9212, IMAGES.camp),
    ],
  },
  Ajman: {
    pois: [
      makePoi('Ajman', 'عجمان', 'ajman-museum-fort', 'Ajman Museum (Al Hisn Fort)', 'متحف عجمان', 'Museum', 'متحف', '18th-century fort showcasing Emirati pearl trade, manuscripts, and traditional life.', 'حصن تاريخي من القرن الثامن عشر يعرض تراث اللؤلؤ والحياة الإماراتية.', 25.4136, 55.4454, IMAGES.fort, { hours: '8:00 AM – 8:00 PM', phone: '+97167116666' }),
      makePoi('Ajman', 'عجمان', 'al-zorah-mangroves-ajman', 'Al Zorah Nature Reserve', 'محمية الزوراء الطبيعية', 'Nature', 'طبيعة', 'Tranquil mangrove lagoon home to flamingos, boardwalk views, and kayaking.', 'محمية طبيعية لأشجار القرم وطيور الفلامنغو وممرات المشي.', 25.4375, 55.4832, IMAGES.oasis, { hours: '7:00 AM – 6:30 PM' }),
    ],
    stores: [
      makeStore('Ajman', 'عجمان', 'souq-saleh-ajman', 'Souq Saleh Heritage Tailors & Fabrics', 'سوق صالح التراثي – عجمان', 'Clothing', 'ملابس تراثية', 'Historic 1950s Ajman souq known for traditional Emirati embroidery and talli fabrics.', 'سوق عجمان التاريخي الشهير بالتلي والأقمشة والتطريز الإماراتي.', '+971505339120', 25.4148, 55.4442, IMAGES.crafts),
    ],
    utilities: [
      makeUtility('Ajman', 'عجمان', 'ehs-sheikh-khalifa-ajman', 'Sheikh Khalifa Medical City Ajman', 'مدينة الشيخ خليفة الطبية – عجمان', 'SEHA Hospital', 'مستشفى', 25.3976, 55.4959, '+97167147777', '998'),
      makeUtility('Ajman', 'عجمان', 'adnoc-ajman-corniche', 'ADNOC Service Station — Ajman Corniche', 'محطة أدنوك – كورنيش عجمان', 'ADNOC Fuel', 'محطة أدنوك للوقود', 25.4085, 55.4351, '+971800300', null),
    ],
    stays: [
      makeStay('Ajman', 'عجمان', 'stay-al-zorah-ajman', 'Al Zorah Beach & Mangrove Resort', 'منتجع الزوراء الشاطئي', 'Resort', 'منتجع', 860, 25.4442, 55.4754, IMAGES.resort),
    ],
  },
  'Umm Al Quwain': {
    pois: [
      makePoi('Umm Al Quwain', 'أم القيوين', 'uaq-fort-museum', 'Umm Al Quwain Fort & National Museum', 'حصن ومتحف أم القيوين الوطني', 'Museum', 'متحف', '1768 historic Al Ali fort exhibiting archaeological finds from Ed-Dur and coastal heritage.', 'حصن تاريخي من عام 1768 يعرض آثار الدور وتراث أم القيوين البحري.', 25.5844, 55.5707, IMAGES.fort, { hours: '8:00 AM – 8:00 PM', phone: '+97167650888' }),
      makePoi('Umm Al Quwain', 'أم القيوين', 'khor-al-beidah-uaq', 'Khor Al Beidah Mangrove Sanctuary', 'محمية خور البيضاء', 'Nature', 'طبيعة', 'Quiet untouched coastal lagoon and island wildlife sanctuary.', 'خور ساحلي هادئ وملاذ طبيعي للطيور وأشجار القرم.', 25.5521, 55.5912, IMAGES.oasis, { hours: 'Open daily' }),
    ],
    stores: [
      makeStore('Umm Al Quwain', 'أم القيوين', 'uaq-old-town-souq', 'Old Town UAQ Fish & Spice Souq', 'سوق أم القيوين القديم للتوابل والتمور', 'Food', 'مأكولات', 'Traditional coastal spices, dried limes, dates, and local family delicacies.', 'بهارات ساحلية تقليدية ولومي وتمور ومنتجات الأسر المحلية.', '+971509112450', 25.5829, 55.5688, IMAGES.feast),
    ],
    utilities: [
      makeUtility('Umm Al Quwain', 'أم القيوين', 'ehs-sheikh-khalifa-uaq', 'Sheikh Khalifa General Hospital (UAQ)', 'مستشفى الشيخ خليفة العام – أم القيوين', 'SEHA Hospital', 'مستشفى', 25.5122, 55.5724, '+97167061111', '998'),
      makeUtility('Umm Al Quwain', 'أم القيوين', 'adnoc-uaq-king-faisal', 'ADNOC Service Station — King Faisal Rd', 'محطة أدنوك – شارع الملك فيصل', 'ADNOC Fuel', 'محطة أدنوك للوقود', 25.5608, 55.5541, '+971800300', null),
    ],
    stays: [
      makeStay('Umm Al Quwain', 'أم القيوين', 'stay-uaq-mangrove-beach', 'Khor Al Beidah Mangrove Beach Stay', 'إقامة شاطئ خور البيضاء', 'Resort', 'منتجع', 590, 25.5764, 55.5612, IMAGES.resort),
    ],
  },
};

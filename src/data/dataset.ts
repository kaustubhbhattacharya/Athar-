import seedRaw from './atharSeed.json';
import { resolveImage } from './images';
import type {
  DesertUtility,
  Poi,
  SouqItem,
  SouqStore,
  Town,
  TransitRoute,
} from '../types/athar';

interface SeedBundle {
  pois: Poi[];
  desert_utilities: DesertUtility[];
  souq_stores: SouqStore[];
  souq_items: SouqItem[];
  transit_routes: TransitRoute[];
}

const seed = seedRaw as unknown as SeedBundle;

export const POIS: Poi[] = seed.pois.map((p) => ({ ...p, image_url: resolveImage(p.image_url) }));
export const DESERT_UTILITIES: DesertUtility[] = seed.desert_utilities;
export const SOUQ_STORES: SouqStore[] = seed.souq_stores.map((s) => ({
  ...s,
  image_url: resolveImage(s.image_url),
}));
export const SOUQ_ITEMS: SouqItem[] = seed.souq_items.map((i) => ({
  ...i,
  image_url: resolveImage(i.image_url),
}));
export const TRANSIT_ROUTES: TransitRoute[] = seed.transit_routes.map((r) => ({
  ...r,
  image_url: resolveImage(r.image_url),
}));

export const TOWN_COORDS: Record<Town, { lat: number; lng: number; zoom: number; label_ar: string }> = {
  Liwa: { lat: 23.1333, lng: 53.7833, zoom: 9.8, label_ar: 'ليوا' },
  'Al Ain': { lat: 24.212, lng: 55.755, zoom: 11.4, label_ar: 'العين' },
};

export interface TownWeather {
  tempC: number;
  feelsLikeC: number;
  condition_en: string;
  condition_ar: string;
  skyCoverPct: number;
  rainChancePct: number;
  visibilityKm: number;
  humidityPct: number;
  uvIndex: number;
  uvLabel_en: string;
  uvLabel_ar: string;
  windKmh: number;
  dustAlert_en: string | null;
  dustAlert_ar: string | null;
  bestOutdoors_en: string;
  bestOutdoors_ar: string;
  sunsetTime: string;
  safeExitMinutesLeft: number;
  stargazingScore: number;
  stargazingLabel_en: string;
  stargazingLabel_ar: string;
  bortleClass: number;
  hourly: { label_en: string; label_ar: string; tempC: number; icon: 'sun' | 'partly' | 'moon' }[];
}

export const TOWN_WEATHER: Record<Town, TownWeather> = {
  Liwa: {
    tempC: 29,
    feelsLikeC: 31,
    condition_en: 'Clear Desert Sky',
    condition_ar: 'سماء صحراوية صافية',
    skyCoverPct: 6,
    rainChancePct: 0,
    visibilityKm: 12,
    humidityPct: 28,
    uvIndex: 7,
    uvLabel_en: 'High',
    uvLabel_ar: 'مرتفع',
    windKmh: 16,
    dustAlert_en: 'Light sand drift near Moreeb Dune after 4 PM',
    dustAlert_ar: 'انجراف خفيف للرمال قرب تل مرعب بعد 4 عصراً',
    bestOutdoors_en: 'Best time outdoors: after 4:30 PM',
    bestOutdoors_ar: 'أفضل وقت للخروج: بعد 4:30 مساءً',
    sunsetTime: '5:42 PM',
    safeExitMinutesLeft: 48,
    stargazingScore: 9.6,
    stargazingLabel_en: 'Exceptional Dark Sky',
    stargazingLabel_ar: 'سماء مظلمة استثنائية',
    bortleClass: 2,
    hourly: [
      { label_en: 'Now', label_ar: 'الآن', tempC: 29, icon: 'sun' },
      { label_en: '3 PM', label_ar: '3 م', tempC: 30, icon: 'sun' },
      { label_en: '4 PM', label_ar: '4 م', tempC: 28, icon: 'sun' },
      { label_en: '5 PM', label_ar: '5 م', tempC: 25, icon: 'partly' },
      { label_en: '6 PM', label_ar: '6 م', tempC: 22, icon: 'moon' },
      { label_en: '7 PM', label_ar: '7 م', tempC: 19, icon: 'moon' },
    ],
  },
  'Al Ain': {
    tempC: 34,
    feelsLikeC: 37,
    condition_en: 'Clear',
    condition_ar: 'صافٍ',
    skyCoverPct: 12,
    rainChancePct: 0,
    visibilityKm: 10,
    humidityPct: 41,
    uvIndex: 9,
    uvLabel_en: 'High',
    uvLabel_ar: 'مرتفع',
    windKmh: 14,
    dustAlert_en: null,
    dustAlert_ar: null,
    bestOutdoors_en: 'Best time outdoors: after 5:30 PM',
    bestOutdoors_ar: 'أفضل وقت للخروج: بعد 5:30 مساءً',
    sunsetTime: '5:34 PM',
    safeExitMinutesLeft: 62,
    stargazingScore: 8.4,
    stargazingLabel_en: 'Clear Mountain Sky',
    stargazingLabel_ar: 'سماء جبلية صافية',
    bortleClass: 3,
    hourly: [
      { label_en: 'Now', label_ar: 'الآن', tempC: 34, icon: 'sun' },
      { label_en: '3 PM', label_ar: '3 م', tempC: 34, icon: 'sun' },
      { label_en: '4 PM', label_ar: '4 م', tempC: 34, icon: 'sun' },
      { label_en: '5 PM', label_ar: '5 م', tempC: 33, icon: 'sun' },
      { label_en: '6 PM', label_ar: '6 م', tempC: 31, icon: 'partly' },
      { label_en: '7 PM', label_ar: '7 م', tempC: 29, icon: 'moon' },
    ],
  },
};

export function haversineKm(lat1: number, lng1: number, lat2: number, lng2: number): number {
  const R = 6371;
  const dLat = ((lat2 - lat1) * Math.PI) / 180;
  const dLng = ((lng2 - lng1) * Math.PI) / 180;
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos((lat1 * Math.PI) / 180) *
      Math.cos((lat2 * Math.PI) / 180) *
      Math.sin(dLng / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

export function googleMapsUrl(lat: number, lng: number): string {
  return `https://www.google.com/maps/search/?api=1&query=${lat.toFixed(5)},${lng.toFixed(5)}`;
}

export function whatsappUrl(phone: string, text: string): string {
  const digits = phone.replace(/[^0-9]/g, '');
  return `https://wa.me/${digits}?text=${encodeURIComponent(text)}`;
}

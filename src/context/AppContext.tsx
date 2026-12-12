import React, { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import { resolveImage } from '../data/images';
import {
  fetchAtharLiveData,
  getCachedBundle,
  getSeedBundle,
  saveCrowdOverride,
  type AtharLiveBundle,
  type DataSourceMode,
} from '../services/atharDataService';
import {
  fetchLiveDesertWeather,
  getInitialWeather,
  type LiveTownWeather,
} from '../services/weatherService';
import type {
  CrowdStatus,
  DesertUtility,
  ExploreSubView,
  Language,
  Poi,
  SavedItem,
  SouqItem,
  SouqStore,
  TabId,
  Town,
  TransitRoute,
  TripBooking,
} from '../types/athar';

const SAVED_KEY = 'athar_saved_items_v2';
const LANG_KEY = 'athar_lang_v1';
const TOWN_KEY = 'athar_town_v1';
const BOOKINGS_KEY = 'athar_bookings_v1';

const CROWD_ORDER: CrowdStatus[] = ['Quiet', 'Moderate', 'Busy'];

function nextCrowdStatus(current: CrowdStatus): CrowdStatus {
  const idx = CROWD_ORDER.indexOf(current);
  return CROWD_ORDER[(idx + 1) % CROWD_ORDER.length];
}

function buildInitialSaved(bundle: AtharLiveBundle): SavedItem[] {
  const defaultStore =
    bundle.stores.find((s) => s.slug === 'liwa-al-dhafra-dates-coop') ||
    bundle.stores[5] ||
    bundle.stores[0];
  const defaultStore2 =
    bundle.stores.find((s) => s.slug === 'al-nakhla-crafts') || bundle.stores[1];
  const defaultPlace = bundle.pois.find((p) => p.slug === 'al-jahili-fort') || bundle.pois[0];
  const defaultRest =
    bundle.pois.find((p) => p.category === 'Food' || p.category === 'Cafe') || bundle.pois[2];

  const items: SavedItem[] = [];
  if (defaultStore) {
    items.push({
      id: `store:${defaultStore.slug}`,
      kind: 'store',
      slug: defaultStore.slug,
      title_en: defaultStore.name_en,
      title_ar: defaultStore.name_ar,
      subtitle_en: defaultStore.description_en,
      subtitle_ar: defaultStore.description_ar,
      location_en: `${defaultStore.town}, Abu Dhabi`,
      location_ar: `${defaultStore.town_ar}، أبوظبي`,
      image_url: resolveImage(defaultStore.image_url),
      whatsapp_number: defaultStore.whatsapp_number,
      lat: defaultStore.lat,
      lng: defaultStore.lng,
      savedAt: Date.now() - 120000,
    });
  }
  if (defaultStore2 && defaultStore2.slug !== defaultStore?.slug) {
    items.push({
      id: `store:${defaultStore2.slug}`,
      kind: 'store',
      slug: defaultStore2.slug,
      title_en: defaultStore2.name_en,
      title_ar: defaultStore2.name_ar,
      subtitle_en: defaultStore2.description_en,
      subtitle_ar: defaultStore2.description_ar,
      location_en: `${defaultStore2.town}, Abu Dhabi`,
      location_ar: `${defaultStore2.town_ar}، أبوظبي`,
      image_url: resolveImage(defaultStore2.image_url),
      whatsapp_number: defaultStore2.whatsapp_number,
      lat: defaultStore2.lat,
      lng: defaultStore2.lng,
      savedAt: Date.now() - 240000,
    });
  }
  if (defaultPlace) {
    items.push({
      id: `place:${defaultPlace.slug}`,
      kind: 'place',
      slug: defaultPlace.slug,
      title_en: defaultPlace.name_en,
      title_ar: defaultPlace.name_ar,
      subtitle_en: defaultPlace.short_description_en,
      subtitle_ar: defaultPlace.short_description_ar,
      location_en: `${defaultPlace.town}, Abu Dhabi`,
      location_ar: `${defaultPlace.town_ar}، أبوظبي`,
      image_url: resolveImage(defaultPlace.image_url),
      whatsapp_number: defaultPlace.whatsapp_number,
      lat: defaultPlace.lat,
      lng: defaultPlace.lng,
      savedAt: Date.now() - 360000,
    });
  }
  if (defaultRest) {
    items.push({
      id: `restaurant:${defaultRest.slug}`,
      kind: 'restaurant',
      slug: defaultRest.slug,
      title_en: defaultRest.name_en,
      title_ar: defaultRest.name_ar,
      subtitle_en: defaultRest.short_description_en,
      subtitle_ar: defaultRest.short_description_ar,
      location_en: `${defaultRest.town}, Abu Dhabi`,
      location_ar: `${defaultRest.town_ar}، أبوظبي`,
      image_url: resolveImage(defaultRest.image_url),
      whatsapp_number: defaultRest.whatsapp_number,
      lat: defaultRest.lat,
      lng: defaultRest.lng,
      savedAt: Date.now() - 480000,
    });
  }
  return items;
}

interface AppContextValue {
  lang: Language;
  setLang: (l: Language) => void;
  toggleLang: () => void;
  isRtl: boolean;
  town: Town;
  setTown: (t: Town) => void;
  activeTab: TabId;
  setActiveTab: (t: TabId) => void;
  exploreView: ExploreSubView;
  setExploreView: (v: ExploreSubView) => void;
  selectedPoi: Poi | null;
  setSelectedPoi: (p: Poi | null) => void;
  selectedStore: SouqStore | null;
  setSelectedStore: (s: SouqStore | null) => void;
  savedDrawerOpen: boolean;
  setSavedDrawerOpen: (open: boolean) => void;
  savedItems: SavedItem[];
  isSaved: (id: string) => boolean;
  toggleSavePoi: (poi: Poi) => void;
  toggleSaveStore: (store: SouqStore) => void;
  removeSavedItem: (id: string) => void;
  guideSeedPrompt: string | null;
  askAthar: (prompt: string) => void;
  clearGuideSeedPrompt: () => void;
  bookings: TripBooking[];
  addBooking: (booking: TripBooking) => void;
  podOnly: boolean;
  setPodOnly: (v: boolean | ((prev: boolean) => boolean)) => void;
  // Live Supabase + Offline-Fallback Data
  dataBundle: AtharLiveBundle;
  pois: Poi[];
  utilities: DesertUtility[];
  stores: SouqStore[];
  souqItems: SouqItem[];
  transitRoutes: TransitRoute[];
  dataSource: DataSourceMode;
  isOnline: boolean;
  refreshLiveData: () => Promise<void>;
  cyclePoiCrowdStatus: (slug: string) => void;
  cycleStoreCrowdStatus: (slug: string) => void;
  // Live Open-Meteo Weather
  weather: LiveTownWeather;
  refreshWeather: (targetTown?: Town) => Promise<void>;
}

const AppContext = createContext<AppContextValue | null>(null);

export const AppProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [dataBundle, setDataBundle] = useState<AtharLiveBundle>(
    () => getCachedBundle() || getSeedBundle()
  );

  const [isOnline, setIsOnline] = useState<boolean>(() =>
    typeof navigator !== 'undefined' ? navigator.onLine : true
  );

  const [lang, setLangState] = useState<Language>(() => {
    try {
      const saved = localStorage.getItem(LANG_KEY);
      return saved === 'ar' ? 'ar' : 'en';
    } catch {
      return 'en';
    }
  });

  const [town, setTownState] = useState<Town>(() => {
    try {
      const saved = localStorage.getItem(TOWN_KEY);
      return saved === 'Al Ain' || saved === 'Liwa' ? saved : 'Liwa';
    } catch {
      return 'Liwa';
    }
  });

  const [weatherByTown, setWeatherByTown] = useState<Record<Town, LiveTownWeather>>(() => ({
    Liwa: getInitialWeather('Liwa'),
    'Al Ain': getInitialWeather('Al Ain'),
  }));

  const [activeTab, setActiveTab] = useState<TabId>('explore');
  const [exploreView, setExploreView] = useState<ExploreSubView>('overview');
  const [selectedPoiSlug, setSelectedPoiSlug] = useState<string | null>(null);
  const [selectedStoreSlug, setSelectedStoreSlug] = useState<string | null>(null);
  const [savedDrawerOpen, setSavedDrawerOpen] = useState(false);
  const [guideSeedPrompt, setGuideSeedPrompt] = useState<string | null>(null);
  const [podOnly, setPodOnly] = useState(false);

  const [savedItems, setSavedItems] = useState<SavedItem[]>(() => {
    try {
      const raw = localStorage.getItem(SAVED_KEY);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (Array.isArray(parsed)) {
          return parsed.map((item: SavedItem) => ({
            ...item,
            image_url: resolveImage(item.image_url),
          }));
        }
      }
    } catch {
      // ignore storage errors
    }
    return buildInitialSaved(getCachedBundle() || getSeedBundle());
  });

  const [bookings, setBookings] = useState<TripBooking[]>(() => {
    try {
      const raw = localStorage.getItem(BOOKINGS_KEY);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (Array.isArray(parsed)) return parsed;
      }
    } catch {
      // ignore
    }
    return [];
  });

  const refreshLiveData = useCallback(async () => {
    const fresh = await fetchAtharLiveData();
    setDataBundle(fresh);
  }, []);

  const refreshWeather = useCallback(async (targetTown?: Town) => {
    const townsToFetch: Town[] = targetTown ? [targetTown] : ['Liwa', 'Al Ain'];
    const results = await Promise.all(
      townsToFetch.map(async (t) => [t, await fetchLiveDesertWeather(t)] as const)
    );
    setWeatherByTown((prev) => {
      const next = { ...prev };
      results.forEach(([t, w]) => {
        next[t] = w;
      });
      return next;
    });
  }, []);

  // Initial sync with live Supabase + Open-Meteo API
  useEffect(() => {
    void refreshLiveData();
    void refreshWeather();
  }, [refreshLiveData, refreshWeather]);

  // Listen to browser online/offline transitions
  useEffect(() => {
    const onOnline = () => {
      setIsOnline(true);
      void refreshLiveData();
      void refreshWeather();
    };
    const onOffline = () => setIsOnline(false);
    window.addEventListener('online', onOnline);
    window.addEventListener('offline', onOffline);
    return () => {
      window.removeEventListener('online', onOnline);
      window.removeEventListener('offline', onOffline);
    };
  }, [refreshLiveData, refreshWeather]);

  useEffect(() => {
    document.documentElement.lang = lang;
    document.documentElement.dir = lang === 'ar' ? 'rtl' : 'ltr';
    try {
      localStorage.setItem(LANG_KEY, lang);
    } catch {
      // ignore
    }
  }, [lang]);

  useEffect(() => {
    try {
      localStorage.setItem(TOWN_KEY, town);
    } catch {
      // ignore
    }
  }, [town]);

  useEffect(() => {
    try {
      localStorage.setItem(SAVED_KEY, JSON.stringify(savedItems));
    } catch {
      // ignore
    }
  }, [savedItems]);

  useEffect(() => {
    try {
      localStorage.setItem(BOOKINGS_KEY, JSON.stringify(bookings));
    } catch {
      // ignore
    }
  }, [bookings]);

  const setLang = (l: Language) => setLangState(l);
  const toggleLang = () => setLangState((prev) => (prev === 'en' ? 'ar' : 'en'));
  const setTown = (t: Town) => {
    setTownState(t);
    void refreshWeather(t);
  };

  const selectedPoi = useMemo(
    () => (selectedPoiSlug ? dataBundle.pois.find((p) => p.slug === selectedPoiSlug) || null : null),
    [selectedPoiSlug, dataBundle.pois]
  );

  const selectedStore = useMemo(
    () =>
      selectedStoreSlug
        ? dataBundle.stores.find((s) => s.slug === selectedStoreSlug) || null
        : null,
    [selectedStoreSlug, dataBundle.stores]
  );

  const setSelectedPoi = useCallback((p: Poi | null) => setSelectedPoiSlug(p ? p.slug : null), []);
  const setSelectedStore = useCallback(
    (s: SouqStore | null) => setSelectedStoreSlug(s ? s.slug : null),
    []
  );

  const cyclePoiCrowdStatus = useCallback((slug: string) => {
    setDataBundle((prev) => {
      const target = prev.pois.find((p) => p.slug === slug);
      if (!target) return prev;
      const next = nextCrowdStatus(target.crowd_status);
      saveCrowdOverride('pois', slug, next);
      return {
        ...prev,
        pois: prev.pois.map((p) => (p.slug === slug ? { ...p, crowd_status: next } : p)),
      };
    });
  }, []);

  const cycleStoreCrowdStatus = useCallback((slug: string) => {
    setDataBundle((prev) => {
      const target = prev.stores.find((s) => s.slug === slug);
      if (!target) return prev;
      const next = nextCrowdStatus(target.crowd_status);
      saveCrowdOverride('stores', slug, next);
      return {
        ...prev,
        stores: prev.stores.map((s) => (s.slug === slug ? { ...s, crowd_status: next } : s)),
      };
    });
  }, []);

  const isSaved = (id: string) => savedItems.some((item) => item.id === id);

  const toggleSavePoi = (poi: Poi) => {
    const kind = poi.category === 'Food' || poi.category === 'Cafe' ? 'restaurant' : 'place';
    const id = `${kind}:${poi.slug}`;
    setSavedItems((prev) => {
      if (prev.some((item) => item.id === id)) {
        return prev.filter((item) => item.id !== id);
      }
      return [
        {
          id,
          kind,
          slug: poi.slug,
          title_en: poi.name_en,
          title_ar: poi.name_ar,
          subtitle_en: poi.short_description_en,
          subtitle_ar: poi.short_description_ar,
          location_en: `${poi.town}, Abu Dhabi`,
          location_ar: `${poi.town_ar}، أبوظبي`,
          image_url: resolveImage(poi.image_url),
          whatsapp_number: poi.whatsapp_number,
          lat: poi.lat,
          lng: poi.lng,
          savedAt: Date.now(),
        },
        ...prev,
      ];
    });
  };

  const toggleSaveStore = (store: SouqStore) => {
    const id = `store:${store.slug}`;
    setSavedItems((prev) => {
      if (prev.some((item) => item.id === id)) {
        return prev.filter((item) => item.id !== id);
      }
      return [
        {
          id,
          kind: 'store',
          slug: store.slug,
          title_en: store.name_en,
          title_ar: store.name_ar,
          subtitle_en: store.description_en,
          subtitle_ar: store.description_ar,
          location_en: `${store.town}, Abu Dhabi`,
          location_ar: `${store.town_ar}، أبوظبي`,
          image_url: resolveImage(store.image_url),
          whatsapp_number: store.whatsapp_number,
          lat: store.lat,
          lng: store.lng,
          savedAt: Date.now(),
        },
        ...prev,
      ];
    });
  };

  const removeSavedItem = (id: string) => {
    setSavedItems((prev) => prev.filter((item) => item.id !== id));
  };

  const askAthar = (prompt: string) => {
    setSelectedPoiSlug(null);
    setSelectedStoreSlug(null);
    setGuideSeedPrompt(prompt);
    setActiveTab('guide');
  };

  const clearGuideSeedPrompt = () => setGuideSeedPrompt(null);

  const addBooking = (booking: TripBooking) => {
    setBookings((prev) => [booking, ...prev]);
  };

  const value = useMemo<AppContextValue>(
    () => ({
      lang,
      setLang,
      toggleLang,
      isRtl: lang === 'ar',
      town,
      setTown,
      activeTab,
      setActiveTab,
      exploreView,
      setExploreView,
      selectedPoi,
      setSelectedPoi,
      selectedStore,
      setSelectedStore,
      savedDrawerOpen,
      setSavedDrawerOpen,
      savedItems,
      isSaved,
      toggleSavePoi,
      toggleSaveStore,
      removeSavedItem,
      guideSeedPrompt,
      askAthar,
      clearGuideSeedPrompt,
      bookings,
      addBooking,
      podOnly,
      setPodOnly,
      dataBundle,
      pois: dataBundle.pois,
      utilities: dataBundle.utilities,
      stores: dataBundle.stores,
      souqItems: dataBundle.items,
      transitRoutes: dataBundle.transit,
      dataSource: dataBundle.source,
      isOnline,
      refreshLiveData,
      cyclePoiCrowdStatus,
      cycleStoreCrowdStatus,
      weather: weatherByTown[town],
      refreshWeather,
    }),
    [
      lang,
      town,
      activeTab,
      exploreView,
      selectedPoi,
      setSelectedPoi,
      selectedStore,
      setSelectedStore,
      savedDrawerOpen,
      savedItems,
      guideSeedPrompt,
      bookings,
      podOnly,
      dataBundle,
      isOnline,
      refreshLiveData,
      cyclePoiCrowdStatus,
      cycleStoreCrowdStatus,
      weatherByTown,
      refreshWeather,
    ]
  );

  return <AppContext.Provider value={value}>{children}</AppContext.Provider>;
};

export function useApp() {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useApp must be used inside AppProvider');
  return ctx;
}

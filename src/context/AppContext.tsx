import React, { createContext, useContext, useEffect, useMemo, useState } from 'react';
import { POIS, SOUQ_STORES } from '../data/dataset';
import { resolveImage } from '../data/images';
import type {
  ExploreSubView,
  Language,
  Poi,
  SavedItem,
  SouqStore,
  TabId,
  Town,
  TripBooking,
} from '../types/athar';

const SAVED_KEY = 'athar_saved_items_v2';
const LANG_KEY = 'athar_lang_v1';
const TOWN_KEY = 'athar_town_v1';
const BOOKINGS_KEY = 'athar_bookings_v1';

function buildInitialSaved(): SavedItem[] {
  const defaultStore =
    SOUQ_STORES.find((s) => s.slug === 'liwa-al-dhafra-dates-coop') || SOUQ_STORES[5] || SOUQ_STORES[0];
  const defaultStore2 =
    SOUQ_STORES.find((s) => s.slug === 'al-nakhla-crafts') || SOUQ_STORES[1];
  const defaultPlace = POIS.find((p) => p.slug === 'al-jahili-fort') || POIS[0];
  const defaultRest = POIS.find((p) => p.category === 'Food' || p.category === 'Cafe') || POIS[2];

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
      image_url: defaultStore.image_url,
      whatsapp_number: defaultStore.whatsapp_number,
      lat: defaultStore.lat,
      lng: defaultStore.lng,
      savedAt: Date.now() - 120000,
    });
  }
  if (defaultStore2) {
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
      image_url: defaultStore2.image_url,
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
      image_url: defaultPlace.image_url,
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
      image_url: defaultRest.image_url,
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
}

const AppContext = createContext<AppContextValue | null>(null);

export const AppProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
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

  const [activeTab, setActiveTab] = useState<TabId>('explore');
  const [exploreView, setExploreView] = useState<ExploreSubView>('overview');
  const [selectedPoi, setSelectedPoi] = useState<Poi | null>(null);
  const [selectedStore, setSelectedStore] = useState<SouqStore | null>(null);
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
    return buildInitialSaved();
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
  const setTown = (t: Town) => setTownState(t);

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
          image_url: poi.image_url,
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
          image_url: store.image_url,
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
    setSelectedPoi(null);
    setSelectedStore(null);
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
    }),
    [
      lang,
      town,
      activeTab,
      exploreView,
      selectedPoi,
      selectedStore,
      savedDrawerOpen,
      savedItems,
      guideSeedPrompt,
      bookings,
      podOnly,
    ]
  );

  return <AppContext.Provider value={value}>{children}</AppContext.Provider>;
};

export function useApp() {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useApp must be used inside AppProvider');
  return ctx;
}

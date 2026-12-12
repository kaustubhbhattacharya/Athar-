import React, { useEffect, useMemo, useRef, useState } from 'react';
import maplibregl from 'maplibre-gl';
import {
  Accessibility,
  Crosshair,
  Droplets,
  ExternalLink,
  Fuel,
  HeartPulse,
  Info,
  Navigation,
  Shield,
  Sun,
  Wind,
  Wrench,
  X,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import { googleMapsUrl, haversineKm, TOWN_COORDS } from '../data/dataset';
import { getCopy } from '../i18n/translations';
import { CrowdPill, PodPill, ProvenancePill, TIER_COLORS, UTILITY_COLORS, VehicleTierPill } from './Badges';
import type { DesertUtility, VehicleTier } from '../types/athar';

interface ExploreMapProps {
  heightClass?: string;
}

type SelectedPin =
  | { kind: 'poi'; slug: string }
  | { kind: 'utility'; data: DesertUtility };

export const ExploreMap: React.FC<ExploreMapProps> = ({ heightClass = 'h-[320px]' }) => {
  const {
    lang,
    town,
    podOnly,
    setPodOnly,
    setSelectedPoi,
    pois,
    utilities,
    weather,
    cyclePoiCrowdStatus,
  } = useApp();
  const copy = getCopy(lang);
  const center = TOWN_COORDS[town];

  const containerRef = useRef<HTMLDivElement | null>(null);
  const mapRef = useRef<maplibregl.Map | null>(null);
  const markersRef = useRef<maplibregl.Marker[]>([]);

  const [tierFilter, setTierFilter] = useState<VehicleTier | 'all'>('all');
  const [showUtilities, setShowUtilities] = useState(true);
  const [activePin, setActivePin] = useState<SelectedPin | null>(null);
  const [mapError, setMapError] = useState(false);

  const activePoi = useMemo(() => {
    if (!activePin || activePin.kind !== 'poi') return null;
    return pois.find((p) => p.slug === activePin.slug) || null;
  }, [activePin, pois]);

  const townPois = useMemo(() => {
    return pois.filter((p) => {
      if (p.town !== town) return false;
      if (podOnly && !p.step_free) return false;
      if (tierFilter !== 'all' && p.vehicle_tier !== tierFilter) return false;
      return true;
    });
  }, [pois, town, podOnly, tierFilter]);

  const townUtilities = useMemo(() => {
    if (!showUtilities) return [];
    return utilities.filter((u) => u.town === town);
  }, [utilities, town, showUtilities]);

  // Initialize MapLibre GL with free keyless OpenStreetMap raster tiles (with WebGL safety guard)
  useEffect(() => {
    if (!containerRef.current || mapRef.current) return;

    let map: maplibregl.Map | null = null;
    try {
      map = new maplibregl.Map({
        container: containerRef.current,
        style: {
          version: 8,
          sources: {
            osm: {
              type: 'raster',
              tiles: ['https://tile.openstreetmap.org/{z}/{x}/{y}.png'],
              tileSize: 256,
              attribution: '© OpenStreetMap contributors',
            },
          },
          layers: [
            {
              id: 'osm-tiles',
              type: 'raster',
              source: 'osm',
              minzoom: 0,
              maxzoom: 19,
              paint: {
                'raster-saturation': -0.18,
                'raster-brightness-min': 0.04,
                'raster-contrast': -0.05,
              },
            },
          ],
        },
        center: [center.lng, center.lat],
        zoom: center.zoom,
        attributionControl: { compact: true },
      });

      map.on('error', () => {
        // Keep map interactive even if an individual tile fails offline
      });

      mapRef.current = map;
    } catch {
      setMapError(true);
    }

    return () => {
      markersRef.current.forEach((m) => m.remove());
      markersRef.current = [];
      map?.remove();
      mapRef.current = null;
    };
  }, []);

  // Fly to selected town when town changes
  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    setActivePin(null);
    map.flyTo({
      center: [center.lng, center.lat],
      zoom: center.zoom,
      duration: 750,
    });
  }, [town, center.lat, center.lng, center.zoom]);

  // Sync color-coded markers for Vehicle Tiers 1-4 and ADNOC / Tyre / SEHA utilities
  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;

    markersRef.current.forEach((m) => m.remove());
    markersRef.current = [];

    // POI markers color-coded by Vehicle Tier 1-4
    townPois.forEach((poi) => {
      const color = TIER_COLORS[poi.vehicle_tier].hex;
      const el = document.createElement('button');
      el.type = 'button';
      el.setAttribute('aria-label', `${poi.name_en} (Tier ${poi.vehicle_tier})`);
      el.className = 'group relative flex items-center justify-center cursor-pointer focus:outline-none';
      el.style.width = '30px';
      el.style.height = '30px';
      el.innerHTML = `
        <span style="
          display:flex;align-items:center;justify-content:center;
          width:26px;height:26px;border-radius:9999px;
          background:${color};color:#fff;font-weight:800;font-size:11px;
          border:2.5px solid #FCF8EF;
          box-shadow:0 4px 10px rgba(45,32,12,0.34);
          transition:transform 0.15s ease;
        ">T${poi.vehicle_tier}</span>
        ${
          poi.step_free
            ? `<span style="position:absolute;top:-2px;right:-2px;width:10px;height:10px;border-radius:9999px;background:#1D7A99;border:1.5px solid #fff;"></span>`
            : ''
        }
      `;
      el.addEventListener('click', (e) => {
        e.stopPropagation();
        setActivePin({ kind: 'poi', slug: poi.slug });
        map.easeTo({ center: [poi.lng, poi.lat], duration: 400 });
      });

      const marker = new maplibregl.Marker({ element: el })
        .setLngLat([poi.lng, poi.lat])
        .addTo(map);
      markersRef.current.push(marker);
    });

    // Utility markers (ADNOC fuel, Tyre inflation bays, SEHA hospitals, Civil Defence, Police)
    townUtilities.forEach((util) => {
      const meta = UTILITY_COLORS[util.utility_type] || { hex: '#1D5FD6', labelEn: 'Util' };
      const glyph =
        util.utility_type === 'ADNOC Fuel'
          ? '⛽'
          : util.utility_type === 'Tyre Inflation Bay'
            ? '🛞'
            : util.utility_type === 'SEHA Hospital'
              ? '✚'
              : util.utility_type === 'Civil Defence'
                ? '🚒'
                : '★';

      const el = document.createElement('button');
      el.type = 'button';
      el.setAttribute('aria-label', `${util.name_en} (${util.utility_type})`);
      el.className = 'cursor-pointer focus:outline-none';
      el.style.width = '26px';
      el.style.height = '26px';
      el.innerHTML = `
        <span style="
          display:flex;align-items:center;justify-content:center;
          width:24px;height:24px;border-radius:8px;
          background:${meta.hex};color:#fff;font-weight:700;font-size:11px;
          border:2px solid #FCF8EF;
          box-shadow:0 4px 10px rgba(25,20,12,0.32);
        ">${glyph}</span>
      `;
      el.addEventListener('click', (e) => {
        e.stopPropagation();
        setActivePin({ kind: 'utility', data: util });
        map.easeTo({ center: [util.lng, util.lat], duration: 400 });
      });

      const marker = new maplibregl.Marker({ element: el })
        .setLngLat([util.lng, util.lat])
        .addTo(map);
      markersRef.current.push(marker);
    });
  }, [townPois, townUtilities]);

  const handleRecentre = () => {
    setActivePin(null);
    mapRef.current?.flyTo({
      center: [center.lng, center.lat],
      zoom: center.zoom,
      duration: 600,
    });
  };

  return (
    <div className="space-y-2.5">
      {/* 1-tap PoD Accessibility filter + Vehicle Tiers 1-4 + Utilities filter strip */}
      <div className="flex items-center gap-1.5 overflow-x-auto no-scrollbar py-0.5">
        <button
          id="map-pod-filter-toggle"
          type="button"
          onClick={() => setPodOnly((prev) => !prev)}
          className={`shrink-0 flex items-center gap-1.5 rounded-full px-3 py-1.5 text-[11.5px] font-bold transition ${
            podOnly
              ? 'bg-[#1D6A87] text-white shadow-md border border-[#96D0E3]'
              : 'glass-tile text-[#2E4854]'
          }`}
        >
          <Accessibility className="w-3.5 h-3.5" />
          <span>{podOnly ? copy.explore.podFilterActive : copy.explore.podFilter}</span>
        </button>

        <button
          type="button"
          onClick={() => setTierFilter('all')}
          className={`shrink-0 rounded-full px-2.5 py-1.5 text-[11px] font-semibold transition ${
            tierFilter === 'all' ? 'gold-pill' : 'glass-tile text-[#4C3E2A]'
          }`}
        >
          {copy.explore.allTiers}
        </button>

        {([1, 2, 3, 4] as VehicleTier[]).map((t) => (
          <button
            key={t}
            type="button"
            onClick={() => setTierFilter((prev) => (prev === t ? 'all' : t))}
            className={`shrink-0 flex items-center gap-1 rounded-full px-2.5 py-1.5 text-[11px] font-semibold border transition ${
              tierFilter === t
                ? `${TIER_COLORS[t].bg} ${TIER_COLORS[t].text} ring-2 ring-[#E5B85B]/60`
                : 'glass-tile text-[#4C3E2A]'
            }`}
          >
            <span className={`w-2 h-2 rounded-full ${TIER_COLORS[t].dot}`} />
            <span>T{t}</span>
          </button>
        ))}

        <button
          type="button"
          onClick={() => setShowUtilities((prev) => !prev)}
          className={`shrink-0 flex items-center gap-1 rounded-full px-2.5 py-1.5 text-[11px] font-semibold transition ${
            showUtilities ? 'bg-[#2B4F8C] text-white border border-[#9EC0F7]' : 'glass-tile text-[#4C3E2A]'
          }`}
        >
          <Fuel className="w-3 h-3" />
          <span>{copy.explore.utilities}</span>
        </button>
      </div>

      {/* Rounded glass-framed MapLibre container matching Page 7 */}
      <div className={`relative w-full ${heightClass} rounded-[26px] overflow-hidden border-[1.5px] border-white/80 shadow-glass bg-[#E9DEC8]`}>
        <div ref={containerRef} className="w-full h-full" />
        {mapError && (
          <div className="absolute inset-0 z-10 p-4 pt-14 overflow-y-auto bg-[#EFE4D0]/95 flex flex-col gap-2">
            <p className="text-[11px] font-semibold text-[#6A5A42]">
              {lang === 'ar'
                ? 'وضع الخريطة التفاعلية الخفيفة (اختر أي معلم للاتجاهات):'
                : 'Lightweight map view (tap any pin for directions):'}
            </p>
            <div className="flex flex-wrap gap-1.5">
              {townPois.slice(0, 10).map((poi) => (
                <button
                  key={poi.slug}
                  type="button"
                  onClick={() => setActivePin({ kind: 'poi', slug: poi.slug })}
                  className="glass-tile rounded-full px-2.5 py-1 text-[11px] font-bold text-[#352B1D]"
                >
                  T{poi.vehicle_tier} · {lang === 'ar' ? poi.name_ar : poi.name_en}
                </button>
              ))}
            </div>
          </div>
        )}

        {/* Subtle warm sand vignette edge */}
        <div className="pointer-events-none absolute inset-0 rounded-[26px] ring-1 ring-inset ring-white/55" />

        {/* Floating Weather Chip (Page 7 top-right) */}
        <div className="pointer-events-none absolute top-3 end-3 z-10 glass-panel rounded-[20px] px-3 py-2 text-[#352B1D] max-w-[168px]">
          <div className="flex items-center gap-2">
            <Sun className="w-6 h-6 text-[#DF9F28] shrink-0" />
            <div>
              <div className="text-lg font-bold leading-none">{weather.tempC}°</div>
              <div className="text-[10.5px] text-[#6A5A42] font-medium">
                {lang === 'ar' ? weather.condition_ar : weather.condition_en}
              </div>
            </div>
          </div>
          <div className="mt-1.5 pt-1 border-t border-[#3C2F1C]/10 flex items-center gap-2 text-[9.5px] font-semibold text-[#5A4B34]">
            <span className="inline-flex items-center gap-0.5">
              <Droplets className="w-2.5 h-2.5 text-[#8A7149]" />
              {weather.humidityPct}%
            </span>
            <span className="inline-flex items-center gap-0.5">
              <Wind className="w-2.5 h-2.5 text-[#8A7149]" />
              {weather.windKmh}
            </span>
            <span>UV {weather.uvIndex}</span>
          </div>
        </div>

        {/* Pin Counter Chip (top-start) */}
        <div className="pointer-events-none absolute top-3 start-3 z-10 glass-tile rounded-full px-2.5 py-1 text-[10.5px] font-bold text-[#3D311E]">
          {townPois.length} {lang === 'ar' ? 'معلم' : 'spots'} · {townUtilities.length}{' '}
          {lang === 'ar' ? 'خدمة' : 'utilities'}
        </div>

        {/* Floating Recentre Button (Page 7 bottom-right, clear of OSM attribution) */}
        <button
          id="map-recentre-btn"
          type="button"
          onClick={handleRecentre}
          className="absolute bottom-9 end-3 z-10 glass-panel rounded-full px-3.5 py-1.5 text-xs font-semibold text-[#3C311F] flex items-center gap-1.5 transition hover:bg-white/90 active:scale-95"
        >
          <Crosshair className="w-3.5 h-3.5 text-[#8E6524]" />
          <span>{copy.explore.recentre}</span>
        </button>

        {/* Active Pin Glass Card Drawer (bottom overlay with Get Directions!) */}
        {activePin && (
          <div className="absolute bottom-3 inset-x-3 z-20 glass-panel rounded-[22px] p-3 animate-in fade-in">
            <button
              type="button"
              onClick={() => setActivePin(null)}
              className="absolute top-2.5 end-2.5 w-6 h-6 rounded-full bg-white/70 flex items-center justify-center text-[#5A4B34]"
              aria-label="Close pin details"
            >
              <X className="w-3.5 h-3.5" />
            </button>

            {activePin.kind === 'poi' && activePoi ? (
              <div className="pe-6">
                <div className="flex flex-wrap items-center gap-1.5 mb-1">
                  <VehicleTierPill tier={activePoi.vehicle_tier} lang={lang} />
                  <ProvenancePill badge={activePoi.provenance_badge} lang={lang} />
                  <CrowdPill
                    status={activePoi.crowd_status}
                    lang={lang}
                    onToggle={() => cyclePoiCrowdStatus(activePoi.slug)}
                  />
                  {activePoi.step_free && <PodPill lang={lang} />}
                </div>
                <h4 className="font-bold text-sm text-[#322718]">
                  {lang === 'ar' ? activePoi.name_ar : activePoi.name_en}
                </h4>
                <p className="text-[11.5px] text-[#64553F] line-clamp-1 mt-0.5">
                  {lang === 'ar' ? activePoi.short_description_ar : activePoi.short_description_en}
                </p>
                <div className="flex items-center gap-2 mt-2.5">
                  <a
                    href={googleMapsUrl(activePoi.lat, activePoi.lng)}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="gold-pill flex-1 rounded-full py-2 px-3 text-xs font-bold flex items-center justify-center gap-1.5"
                  >
                    <Navigation className="w-3.5 h-3.5" />
                    <span>{copy.explore.getDirections}</span>
                    <ExternalLink className="w-3 h-3 opacity-70" />
                  </a>
                  <button
                    type="button"
                    onClick={() => setSelectedPoi(activePoi)}
                    className="glass-tile rounded-full py-2 px-3 text-xs font-semibold text-[#3C311F] flex items-center gap-1"
                  >
                    <Info className="w-3.5 h-3.5 text-[#9C6E27]" />
                    <span>{lang === 'ar' ? 'التفاصيل' : 'Details'}</span>
                  </button>
                </div>
              </div>
            ) : activePin.kind === 'utility' ? (
              <div className="pe-6">
                <div className="flex items-center gap-1.5 text-[11px] font-bold text-[#274B87] mb-0.5">
                  {activePin.data.utility_type === 'ADNOC Fuel' && <Fuel className="w-3.5 h-3.5" />}
                  {activePin.data.utility_type === 'Tyre Inflation Bay' && <Wrench className="w-3.5 h-3.5" />}
                  {activePin.data.utility_type === 'SEHA Hospital' && <HeartPulse className="w-3.5 h-3.5 text-[#C62828]" />}
                  {(activePin.data.utility_type === 'Police Station' ||
                    activePin.data.utility_type === 'Civil Defence') && <Shield className="w-3.5 h-3.5" />}
                  <span>
                    {lang === 'ar' ? activePin.data.utility_type_ar : activePin.data.utility_type}
                  </span>
                  {activePin.data.open_24h && (
                    <span className="rounded-full bg-[#EDF3E4] text-[#3B5220] px-2 py-0.5 text-[10px]">
                      24/7
                    </span>
                  )}
                </div>
                <h4 className="font-bold text-sm text-[#322718]">
                  {lang === 'ar' ? activePin.data.name_ar : activePin.data.name_en}
                </h4>
                <p className="text-[11px] text-[#64553F] mt-0.5">
                  {lang === 'ar' ? activePin.data.address_ar : activePin.data.address_en} ·{' '}
                  {haversineKm(center.lat, center.lng, activePin.data.lat, activePin.data.lng).toFixed(1)} km
                </p>
                <div className="flex items-center gap-2 mt-2.5">
                  <a
                    href={googleMapsUrl(activePin.data.lat, activePin.data.lng)}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="gold-pill flex-1 rounded-full py-2 px-3 text-xs font-bold flex items-center justify-center gap-1.5"
                  >
                    <Navigation className="w-3.5 h-3.5" />
                    <span>{copy.explore.getDirections}</span>
                    <ExternalLink className="w-3 h-3 opacity-70" />
                  </a>
                  <a
                    href={`tel:${activePin.data.phone_number}`}
                    className="glass-tile rounded-full py-2 px-3.5 text-xs font-semibold text-[#3C311F]"
                  >
                    {lang === 'ar' ? 'اتصال' : 'Call'}
                  </a>
                </div>
              </div>
            ) : null}
          </div>
        )}
      </div>

      {/* Compact color-coded legend strip */}
      <div className="glass-tile rounded-2xl px-3 py-2 flex flex-wrap items-center justify-between gap-y-1.5 gap-x-2 text-[10.5px] font-medium text-[#5B4C35]">
        <span className="inline-flex items-center gap-1">
          <span className="w-2.5 h-2.5 rounded-full bg-[#2E7D32]" />
          {lang === 'ar' ? 'T1 صالون' : 'T1 Sedan'}
        </span>
        <span className="inline-flex items-center gap-1">
          <span className="w-2.5 h-2.5 rounded-full bg-[#D48A18]" />
          {lang === 'ar' ? 'T2 كروس أوفر' : 'T2 Graded'}
        </span>
        <span className="inline-flex items-center gap-1">
          <span className="w-2.5 h-2.5 rounded-full bg-[#D35400]" />
          {lang === 'ar' ? 'T3 دفع رباعي' : 'T3 4×4'}
        </span>
        <span className="inline-flex items-center gap-1">
          <span className="w-2.5 h-2.5 rounded-full bg-[#B71C1C]" />
          {lang === 'ar' ? 'T4 قافلة' : 'T4 Convoy'}
        </span>
        <span className="inline-flex items-center gap-1">
          <span className="w-2.5 h-2.5 rounded-sm bg-[#1D5FD6]" />
          {lang === 'ar' ? 'أدنوك/إطارات/صحة' : 'ADNOC/Tyre/SEHA'}
        </span>
      </div>
    </div>
  );
};

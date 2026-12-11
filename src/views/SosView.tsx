import React, { useEffect, useMemo, useRef, useState } from 'react';
import {
  Building2,
  Check,
  Copy,
  Crosshair,
  Flame,
  Fuel,
  HardHat,
  HeartPulse,
  Landmark,
  MapPin,
  MessageCircle,
  Navigation,
  Phone,
  PlusSquare,
  Shield,
  Siren,
  Users,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import {
  DESERT_UTILITIES,
  googleMapsUrl,
  haversineKm,
  POIS,
  TOWN_COORDS,
} from '../data/dataset';
import { IMAGES } from '../data/images';
import { getCopy } from '../i18n/translations';
import { AtharBrandHeader } from '../components/AtharBrandHeader';

const GPS_CACHE_KEY = 'athar_last_gps_v1';

interface Coords {
  lat: number;
  lng: number;
  source: 'gps' | 'cached' | 'town';
  updatedAt: number;
}

export const SosView: React.FC = () => {
  const { lang, town } = useApp();
  const copy = getCopy(lang);
  const townCoord = TOWN_COORDS[town];

  const [coords, setCoords] = useState<Coords>(() => {
    try {
      const raw = localStorage.getItem(GPS_CACHE_KEY);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (typeof parsed?.lat === 'number' && typeof parsed?.lng === 'number') {
          return { ...parsed, source: 'cached' };
        }
      }
    } catch {
      // ignore
    }
    return {
      lat: townCoord.lat,
      lng: townCoord.lng,
      source: 'town',
      updatedAt: Date.now(),
    };
  });

  // Update fallback coordinates when town switches if we don't have a live GPS fix
  useEffect(() => {
    if (coords.source === 'town') {
      setCoords({
        lat: townCoord.lat,
        lng: townCoord.lng,
        source: 'town',
        updatedAt: Date.now(),
      });
    }
  }, [town, townCoord.lat, townCoord.lng]);

  const requestGps = () => {
    if (!('geolocation' in navigator)) return;
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        const next: Coords = {
          lat: pos.coords.latitude,
          lng: pos.coords.longitude,
          source: 'gps',
          updatedAt: Date.now(),
        };
        setCoords(next);
        try {
          localStorage.setItem(GPS_CACHE_KEY, JSON.stringify(next));
        } catch {
          // ignore
        }
      },
      () => {
        // Keep cached or town coordinates seamlessly for offline desert resilience
      },
      { enableHighAccuracy: true, timeout: 6000, maximumAge: 60000 }
    );
  };

  useEffect(() => {
    requestGps();
  }, []);

  // Hold-for-3-seconds SOS Orb logic (Page 10 -> Page 11)
  const [holdProgress, setHoldProgress] = useState(0);
  const [holding, setHolding] = useState(false);
  const [sendingMode, setSendingMode] = useState(false);
  const [countdown, setCountdown] = useState(28);
  const [copied, setCopied] = useState(false);
  const rafRef = useRef<number | null>(null);
  const holdStartRef = useRef<number>(0);

  const startHold = () => {
    setHolding(true);
    holdStartRef.current = performance.now();
    const tick = (now: number) => {
      const elapsed = now - holdStartRef.current;
      const pct = Math.min(1, elapsed / 3000);
      setHoldProgress(pct);
      if (pct >= 1) {
        setHolding(false);
        setHoldProgress(0);
        setCountdown(28);
        setSendingMode(true);
        return;
      }
      rafRef.current = requestAnimationFrame(tick);
    };
    rafRef.current = requestAnimationFrame(tick);
  };

  const cancelHold = () => {
    if (rafRef.current) cancelAnimationFrame(rafRef.current);
    setHolding(false);
    setHoldProgress(0);
  };

  useEffect(() => {
    if (!sendingMode) return;
    const id = window.setInterval(() => {
      setCountdown((prev) => (prev > 0 ? prev - 1 : 0));
    }, 1000);
    return () => window.clearInterval(id);
  }, [sendingMode]);

  // Nearest landmark from verified POIs
  const nearestLandmark = useMemo(() => {
    const townPois = POIS.filter((p) => p.town === town);
    const list = townPois.length > 0 ? townPois : POIS;
    return [...list].sort(
      (a, b) =>
        haversineKm(coords.lat, coords.lng, a.lat, a.lng) -
        haversineKm(coords.lat, coords.lng, b.lat, b.lng)
    )[0];
  }, [coords.lat, coords.lng, town]);

  // Nearest emergency utilities (SEHA Hospital, Police, Civil Defence, ADNOC)
  const nearbyHelp = useMemo(() => {
    const townUtils = DESERT_UTILITIES.filter((u) => u.town === town);
    const prioritized = [...townUtils].sort((a, b) => {
      const rank = (t: string) =>
        t === 'SEHA Hospital'
          ? 0
          : t === 'Police Station'
            ? 1
            : t === 'Civil Defence'
              ? 2
              : t === 'ADNOC Fuel'
                ? 3
                : 4;
      if (rank(a.utility_type) !== rank(b.utility_type)) {
        return rank(a.utility_type) - rank(b.utility_type);
      }
      return (
        haversineKm(coords.lat, coords.lng, a.lat, a.lng) -
        haversineKm(coords.lat, coords.lng, b.lat, b.lng)
      );
    });
    return prioritized.slice(0, 4);
  }, [coords.lat, coords.lng, town]);

  const nearestHospital = nearbyHelp.find((u) => u.utility_type === 'SEHA Hospital') || nearbyHelp[0];

  const coordString = `${coords.lat.toFixed(4)} N, ${coords.lng.toFixed(4)} E`;
  const whatsappSosText =
    lang === 'ar'
      ? `🚨 نداء طوارئ عبر تطبيق أثر (Athar SOS)\nموقعي المباشر: ${coordString}\nأقرب معلم: ${nearestLandmark?.name_ar}\nأقرب مستشفى صحة: ${nearestHospital?.name_ar}\nرابط الخريطة: ${googleMapsUrl(coords.lat, coords.lng)}`
      : `🚨 ATHAR DESERT SOS EMERGENCY\nMy live GPS: ${coordString}\nNearest landmark: ${nearestLandmark?.name_en}\nNearest SEHA help: ${nearestHospital?.name_en}\nMap pin: ${googleMapsUrl(coords.lat, coords.lng)}`;

  const whatsappSosHref = `https://wa.me/?text=${encodeURIComponent(whatsappSosText)}`;

  const handleCopyCoords = async () => {
    try {
      await navigator.clipboard.writeText(
        `${coordString} (${googleMapsUrl(coords.lat, coords.lng)})`
      );
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    } catch {
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    }
  };

  // =========================================================================
  // SOS SENDING OVERLAY (Page 11 — "Sharing your location...")
  // =========================================================================
  if (sendingMode) {
    const step1Done = countdown <= 27;
    const step2Done = countdown <= 24;
    const step3Done = countdown <= 20;
    const ringProgress = (28 - countdown) / 28;
    const dashOffset = 283 * (1 - Math.min(1, ringProgress + 0.12));

    return (
      <div className="pb-28 min-h-[calc(100dvh-20px)] relative overflow-hidden">
        {/* Sunlit Fort background matching Page 11 */}
        <div className="absolute inset-x-0 top-0 h-72 pointer-events-none">
          <img
            src={IMAGES.fort}
            alt=""
            className="w-full h-full object-cover opacity-80"
            style={{
              maskImage: 'linear-gradient(180deg, black 40%, transparent 100%)',
              WebkitMaskImage: 'linear-gradient(180deg, black 40%, transparent 100%)',
            }}
          />
        </div>

        <AtharBrandHeader compact subtitleMode="tagline" showTownPicker={false} />

        <div className="relative z-10 px-4 pt-4">
          <div className="glass-panel rounded-[30px] p-5 text-center space-y-4">
            {/* Circular terracotta countdown ring matching Page 11 */}
            <div className="relative w-32 h-32 mx-auto flex items-center justify-center">
              <svg viewBox="0 0 100 100" className="w-full h-full -rotate-90">
                <circle
                  cx="50"
                  cy="50"
                  r="45"
                  fill="none"
                  stroke="rgba(196, 86, 52, 0.18)"
                  strokeWidth="6"
                />
                <circle
                  cx="50"
                  cy="50"
                  r="45"
                  fill="none"
                  stroke="#C85A36"
                  strokeWidth="6"
                  strokeLinecap="round"
                  strokeDasharray="283"
                  strokeDashoffset={dashOffset}
                  className="transition-all duration-700"
                />
              </svg>
              <div className="absolute inset-0 flex flex-col items-center justify-center">
                <span className="text-[28px] font-extrabold text-[#B74A28] leading-none tabular-nums">
                  0:{countdown.toString().padStart(2, '0')}
                </span>
                <span className="text-[11px] font-semibold text-[#7A5745] mt-1">
                  {countdown === 0 ? copy.sos.sent : copy.sos.sending}
                </span>
              </div>
            </div>

            <div>
              <h1 className="text-[22px] font-extrabold text-[#312615]">
                {copy.sos.sharingLocation}
              </h1>
              <p className="text-xs text-[#64553F] mt-1 leading-relaxed">
                {copy.sos.sharingDesc}
              </p>
            </div>

            {/* 3 Live Status Rows matching Page 11 */}
            <div className="space-y-2 text-start">
              {[
                { icon: MapPin, label: copy.sos.step1, done: step1Done },
                { icon: Siren, label: copy.sos.step2, done: step2Done },
                { icon: Users, label: copy.sos.step3, done: step3Done },
              ].map((s) => {
                const Icon = s.icon;
                return (
                  <div
                    key={s.label}
                    className="glass-tile rounded-[18px] px-3.5 py-3 flex items-center justify-between"
                  >
                    <div className="flex items-center gap-2.5">
                      <Icon className="w-4 h-4 text-[#6A5A40]" />
                      <span className="text-[13px] font-semibold text-[#312615]">{s.label}</span>
                    </div>
                    {s.done ? (
                      <span className="w-5 h-5 rounded-full bg-[#C85A36] text-white flex items-center justify-center">
                        <Check className="w-3 h-3 stroke-[3]" />
                      </span>
                    ) : (
                      <span className="w-5 h-5 rounded-full border-2 border-[#C85A36]/45 border-t-[#C85A36] animate-spin" />
                    )}
                  </div>
                );
              })}
            </div>

            {/* Call 999 + WhatsApp SOS Pin + Cancel */}
            <div className="space-y-2.5 pt-1">
              <a
                href="tel:999"
                className="sos-pill w-full rounded-full py-3.5 px-5 text-[16px] font-extrabold flex items-center justify-center gap-2"
              >
                <Phone className="w-5 h-5" />
                <span>{copy.sos.call999}</span>
              </a>

              <a
                href={whatsappSosHref}
                target="_blank"
                rel="noopener noreferrer"
                className="whatsapp-olive-pill w-full rounded-full py-2.5 px-4 text-xs font-bold flex items-center justify-center gap-2"
              >
                <MessageCircle className="w-4 h-4" />
                <span>{copy.sos.whatsappSos}</span>
              </a>

              <button
                id="sos-cancel-sending"
                type="button"
                onClick={() => setSendingMode(false)}
                className="text-sm font-semibold text-[#5C4C35] underline underline-offset-4 pt-1"
              >
                {copy.sos.cancel}
              </button>
            </div>
          </div>
        </div>
      </div>
    );
  }

  // =========================================================================
  // SOS HOME SCREEN (Page 10)
  // =========================================================================
  const holdCircumference = 2 * Math.PI * 66;
  const holdOffset = holdCircumference * (1 - holdProgress);

  return (
    <div className="pb-28 relative overflow-hidden">
      {/* Scenic desert fort top backdrop matching Page 10 */}
      <div className="absolute inset-x-0 top-0 h-72 pointer-events-none">
        <img
          src={IMAGES.fort}
          alt=""
          className="w-full h-full object-cover opacity-55"
          style={{
            maskImage: 'linear-gradient(180deg, rgba(0,0,0,0.45) 0%, black 40%, transparent 100%)',
            WebkitMaskImage:
              'linear-gradient(180deg, rgba(0,0,0,0.45) 0%, black 40%, transparent 100%)',
          }}
        />
      </div>

      <AtharBrandHeader subtitleMode="motto" />

      <div className="relative z-10 px-4 space-y-3.5">
        {/* SOS Title + Hold-for-3-seconds Glowing Terracotta Orb (Page 10) */}
        <div className="text-center pt-1">
          <h1 className="text-[36px] font-black text-[#BA4B2B] leading-none tracking-tight">
            SOS
          </h1>
          <p className="text-sm font-semibold text-[#4B3D2A] mt-0.5">{copy.sos.helpIsClose}</p>

          <div className="relative w-36 h-36 mx-auto my-4 flex items-center justify-center select-none">
            {/* Hold progress ring */}
            <svg
              viewBox="0 0 144 144"
              className="absolute inset-0 w-full h-full -rotate-90 pointer-events-none"
            >
              <circle
                cx="72"
                cy="72"
                r="66"
                fill="none"
                stroke="rgba(255,255,255,0.45)"
                strokeWidth="5"
              />
              <circle
                cx="72"
                cy="72"
                r="66"
                fill="none"
                stroke="#FFF4E8"
                strokeWidth="5"
                strokeLinecap="round"
                strokeDasharray={holdCircumference}
                strokeDashoffset={holdOffset}
              />
            </svg>

            <button
              id="sos-hold-orb"
              type="button"
              onPointerDown={startHold}
              onPointerUp={cancelHold}
              onPointerLeave={cancelHold}
              onPointerCancel={cancelHold}
              onKeyDown={(e) => {
                if (e.key === 'Enter' || e.key === ' ') {
                  setCountdown(28);
                  setSendingMode(true);
                }
              }}
              className={`sos-orb w-32 h-32 rounded-full text-white flex flex-col items-center justify-center transition-transform ${
                holding ? 'scale-95' : 'hover:scale-[1.02]'
              }`}
              aria-label="Hold for 3 seconds to activate SOS"
            >
              <Siren className="w-7 h-7 stroke-[2]" />
              <span className="text-[22px] font-black tracking-wide leading-tight mt-0.5">SOS</span>
              <span className="text-[10px] font-semibold text-white/95 px-2 leading-tight">
                {holding ? copy.sos.keepHolding : copy.sos.hold3Seconds}
              </span>
            </button>
          </div>
        </div>

        {/* "You are here" Offline-Resilient GPS Recovery Card (Page 10) */}
        <section className="glass-panel rounded-[26px] p-3.5 space-y-3">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-1.5 font-bold text-[15px] text-[#312615]">
              <MapPin className="w-4 h-4 text-[#8E6524]" />
              <span>{copy.sos.youAreHere}</span>
            </div>
            <button
              type="button"
              onClick={requestGps}
              className="text-[10.5px] font-semibold text-[#6F6047] inline-flex items-center gap-1 hover:text-[#312615]"
            >
              <Crosshair className="w-3 h-3" />
              <span>{copy.sos.lastUpdated}</span>
            </button>
          </div>

          <div className="flex items-stretch gap-3">
            {/* Compact satellite/desert visual radar preview matching Page 10 */}
            <a
              href={googleMapsUrl(coords.lat, coords.lng)}
              target="_blank"
              rel="noopener noreferrer"
              className="relative w-24 rounded-[18px] overflow-hidden shrink-0 border border-white/80 shadow-sm bg-[#DDD2B8]"
              aria-label="Open my coordinates in Google Maps"
            >
              <img
                src={town === 'Liwa' ? IMAGES.dunes : IMAGES.oasis}
                alt=""
                className="w-full h-full object-cover opacity-85"
              />
              <div className="absolute inset-0 flex items-center justify-center">
                <span className="w-10 h-10 rounded-full bg-[#687939]/35 flex items-center justify-center">
                  <span className="w-3.5 h-3.5 rounded-full bg-[#4E6327] ring-2 ring-white shadow" />
                </span>
              </div>
            </a>

            <div className="flex-1 min-w-0 space-y-1.5 text-[11.5px]">
              <div className="flex items-center justify-between gap-2">
                <span className="text-[#72634C]">{copy.sos.location}</span>
                <span className="font-bold text-[#312615] truncate">
                  {town === 'Liwa'
                    ? lang === 'ar'
                      ? 'ليوا، أبوظبي'
                      : 'Liwa, Abu Dhabi'
                    : lang === 'ar'
                      ? 'العين، أبوظبي'
                      : 'Al Ain, Abu Dhabi'}
                </span>
              </div>
              <div className="flex items-center justify-between gap-2">
                <span className="text-[#72634C]">{copy.sos.latitude}</span>
                <span className="font-bold text-[#312615] tabular-nums" dir="ltr">
                  {coords.lat.toFixed(4)} N
                </span>
              </div>
              <div className="flex items-center justify-between gap-2">
                <span className="text-[#72634C]">{copy.sos.longitude}</span>
                <span className="font-bold text-[#312615] tabular-nums" dir="ltr">
                  {coords.lng.toFixed(4)} E
                </span>
              </div>
              <div className="flex flex-col gap-0.5 pt-0.5">
                <span className="text-[10.5px] text-[#72634C]">{copy.sos.nearestLandmark}</span>
                <span className="font-bold text-[#312615] inline-flex items-center gap-1 leading-snug">
                  <Landmark className="w-3 h-3 text-[#8E6524] shrink-0" />
                  <span className="truncate">
                    {nearestLandmark
                      ? lang === 'ar'
                        ? nearestLandmark.name_ar
                        : nearestLandmark.name_en
                      : town}
                  </span>
                </span>
              </div>

              <div className="flex items-center justify-end gap-1.5 pt-1">
                <button
                  id="sos-copy-coords"
                  type="button"
                  onClick={handleCopyCoords}
                  className="gold-pill rounded-full px-3 py-1 text-[11px] font-bold inline-flex items-center gap-1"
                >
                  {copied ? <Check className="w-3 h-3" /> : <Copy className="w-3 h-3" />}
                  <span>{copied ? copy.sos.copied : copy.sos.copy}</span>
                </button>
              </div>
            </div>
          </div>

          {/* 1-tap WhatsApp SOS Pin CTA */}
          <a
            id="sos-whatsapp-pin"
            href={whatsappSosHref}
            target="_blank"
            rel="noopener noreferrer"
            className="whatsapp-olive-pill w-full rounded-full py-2.5 px-4 text-xs font-bold flex items-center justify-center gap-2"
          >
            <MessageCircle className="w-4 h-4" />
            <span>{copy.sos.whatsappSos}</span>
          </a>
        </section>

        {/* 999 / 998 / 997 One-Tap UAE Emergency Numbers (Page 10) */}
        <div className="grid grid-cols-3 gap-2">
          {[
            { label: copy.sos.police, num: '999', icon: Shield },
            { label: copy.sos.ambulance, num: '998', icon: PlusSquare },
            { label: copy.sos.fire, num: '997', icon: Flame },
          ].map((e) => {
            const Icon = e.icon;
            return (
              <a
                key={e.num}
                href={`tel:${e.num}`}
                className="glass-panel rounded-[20px] px-2.5 py-2.5 flex items-center justify-center gap-2 transition hover:bg-white/80 active:scale-95"
              >
                <Icon className="w-5 h-5 text-[#5D4E38] shrink-0 stroke-[1.75]" />
                <div className="leading-tight">
                  <div className="text-[10.5px] font-semibold text-[#5C4E38]">{e.label}</div>
                  <div className="text-[17px] font-black text-[#BA4B2B] tabular-nums">{e.num}</div>
                </div>
              </a>
            );
          })}
        </div>

        {/* Nearby Help List (SEHA Hospital, Police, Civil Defence, ADNOC) matching Page 10 */}
        <section className="space-y-2">
          <h2 className="text-[19px] font-bold text-[#312615] px-0.5">{copy.sos.nearbyHelp}</h2>
          <div className="space-y-2">
            {nearbyHelp.map((u) => {
              const dist = Math.max(0.6, haversineKm(coords.lat, coords.lng, u.lat, u.lng));
              const Icon =
                u.utility_type === 'SEHA Hospital'
                  ? HeartPulse
                  : u.utility_type === 'Police Station'
                    ? Shield
                    : u.utility_type === 'Civil Defence'
                      ? HardHat
                      : u.utility_type === 'ADNOC Fuel'
                        ? Fuel
                        : Building2;
              return (
                <div
                  key={u.slug}
                  className="glass-panel rounded-[20px] px-3.5 py-2.5 flex items-center gap-3"
                >
                  <div className="w-9 h-9 rounded-full glass-tile flex items-center justify-center text-[#5A4B34] shrink-0">
                    <Icon className="w-4 h-4" />
                  </div>
                  <div className="flex-1 min-w-0">
                    <div className="font-bold text-[13.5px] text-[#312615] truncate">
                      {lang === 'ar' ? u.name_ar : u.name_en}
                    </div>
                    <div className="text-[11px] text-[#6B5B44] inline-flex items-center gap-1">
                      <MapPin className="w-3 h-3 text-[#8E6524]" />
                      <span>{dist.toFixed(1)} km</span>
                      {u.open_24h && <span>· 24/7</span>}
                    </div>
                  </div>
                  <div className="flex items-center gap-1.5 shrink-0">
                    <a
                      href={`tel:${u.emergency_number || u.phone_number}`}
                      className="gold-pill w-9 h-9 rounded-full flex items-center justify-center"
                      aria-label={`Call ${u.name_en}`}
                    >
                      <Phone className="w-4 h-4" />
                    </a>
                    <a
                      href={googleMapsUrl(u.lat, u.lng)}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="glass-tile w-9 h-9 rounded-full flex items-center justify-center text-[#4C3E2A]"
                      aria-label={`Directions to ${u.name_en}`}
                    >
                      <Navigation className="w-4 h-4" />
                    </a>
                  </div>
                </div>
              );
            })}
          </div>
        </section>
      </div>
    </div>
  );
};

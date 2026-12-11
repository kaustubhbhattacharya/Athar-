import React, { useEffect, useState } from 'react';
import {
  ArrowLeft,
  Bookmark,
  Calendar,
  Check,
  CheckCheck,
  ChevronRight,
  Mic,
  Send,
  Sparkles,
  Tent,
  Users,
  Utensils,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import { POIS, SOUQ_ITEMS, SOUQ_STORES, TRANSIT_ROUTES } from '../data/dataset';
import { IMAGES } from '../data/images';
import { getCopy } from '../i18n/translations';
import { AtharBrandHeader, AtharDuneMark } from '../components/AtharBrandHeader';
import type { Language, Poi, Town } from '../types/athar';

interface ItineraryStop {
  slot_en: string;
  slot_ar: string;
  title_en: string;
  title_ar: string;
  desc_en: string;
  desc_ar: string;
  image_url: string;
  poi?: Poi;
}

interface ChatMessage {
  id: string;
  sender: 'user' | 'athar';
  text: string;
  time: string;
  itinerary?: ItineraryStop[];
}

function nowTime() {
  return new Date().toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' });
}

function generateGroundedResponse(
  prompt: string,
  town: Town,
  lang: Language,
  opts?: { familyOnly?: boolean; extraFood?: boolean }
): { text: string; itinerary?: ItineraryStop[] } {
  const q = prompt.toLowerCase();
  const targetTown: Town = q.includes('al ain') || q.includes('العين') ? 'Al Ain' : q.includes('liwa') || q.includes('ليوا') ? 'Liwa' : town;
  const townName = targetTown === 'Liwa' ? (lang === 'ar' ? 'ليوا' : 'Liwa') : lang === 'ar' ? 'العين' : 'Al Ain';

  const townPois = POIS.filter((p) => p.town === targetTown);
  const foodPois = townPois.filter((p) => p.category === 'Food' || p.category === 'Cafe');
  const sedanPois = townPois.filter((p) => p.vehicle_tier === 1 && (!opts?.familyOnly || p.family_friendly));
  const townStores = SOUQ_STORES.filter((s) => s.town === targetTown);
  const townTransit = TRANSIT_ROUTES.filter((r) => r.town === targetTown && r.route_type !== 'Stay');

  // Query 1: Food / Liwa Festival prices
  if (q.includes('food') || q.includes('eat') || q.includes('طعام') || q.includes('مأكولات') || q.includes('price') || q.includes('أسعار')) {
    const sampleItems = SOUQ_ITEMS.filter((i) =>
      townStores.some((s) => s.slug === i.store_slug)
    ).slice(0, 4);
    const topFood = foodPois.slice(0, 3);

    const stops: ItineraryStop[] = topFood.map((p, idx) => ({
      slot_en: idx === 0 ? 'Emirati Lunch' : idx === 1 ? 'Afternoon Qahwa' : 'Dinner Table',
      slot_ar: idx === 0 ? 'غداء إماراتي' : idx === 1 ? 'قهوة بعد الظهر' : 'عشاء تقليدي',
      title_en: p.name_en,
      title_ar: p.name_ar,
      desc_en: `${p.short_description_en} (${p.price_level || 'AED 35–95'})`,
      desc_ar: `${p.short_description_ar} (${p.price_level || '35–95 د.إ'})`,
      image_url: p.image_url,
      poi: p,
    }));

    const priceLineEn = sampleItems
      .map((i) => `${i.name_en} (AED ${i.price_aed})`)
      .join(', ');
    const priceLineAr = sampleItems
      .map((i) => `${i.name_ar} (${i.price_aed} د.إ)`)
      .join('، ');

    return {
      text:
        lang === 'ar'
          ? `استناداً إلى بيانات أثر الموثّقة في ${townName}، تتراوح أسعار الوجبات المحلية بين 25 و95 د.إ. من أشهر الأصناف لدى الأسر المنتجة: ${priceLineAr}. إليك أبرز الموائد المحلية الموثّقة:`
          : `Based on verified Athar records in ${townName}, local Emirati meals range from AED 25 to AED 95. Direct from local Souq families you'll find ${priceLineEn}. Here are top verified local tables:`,
      itinerary: stops,
    };
  }

  // Query 2: Sedan-safe / rail / no 4x4
  if (q.includes('sedan') || q.includes('station') || q.includes('rail') || q.includes('صالون') || q.includes('محطة')) {
    const picked = sedanPois.slice(0, 4);
    const rail = townTransit.find((t) => t.route_type === 'Etihad Rail');
    const bus = townTransit.find((t) => t.route_type === 'Feeder Bus');
    const stops: ItineraryStop[] = picked.map((p, idx) => ({
      slot_en: `Tier 1 Sedan · Stop ${idx + 1}`,
      slot_ar: `المستوى 1 صالون · محطة ${idx + 1}`,
      title_en: p.name_en,
      title_ar: p.name_ar,
      desc_en: `${p.short_description_en} ${p.step_free ? '· PoD step-free.' : ''}`,
      desc_ar: `${p.short_description_ar} ${p.step_free ? '· مهيأ لأصحاب الهمم.' : ''}`,
      image_url: p.image_url,
      poi: p,
    }));

    return {
      text:
        lang === 'ar'
          ? `جميع هذه الأماكن في ${townName} مصنّفة المستوى 1 (آمنة لسيارات الصالون العادية بدون دفع رباعي)${
              rail ? ` ويمكن الوصول إليها عبر ${rail.title_ar}` : ''
            }${bus ? ` ثم ${bus.title_ar}` : ''}:`
          : `All of these verified spots in ${townName} are Tier 1 Normal Sedan accessible (no 4×4 needed)${
              rail ? `, connecting smoothly from ${rail.title_en}` : ''
            }${bus ? ` and ${bus.title_en}` : ''}:`,
      itinerary: stops,
    };
  }

  // Default: Grounded Relaxed One-Day Itinerary matching Page 13!
  const morning =
    townPois.find((p) => p.category === 'Oasis' || p.category === 'Farm') || sedanPois[0] || townPois[0];
  const midday =
    foodPois[0] ||
    townPois.find((p) => p.category === 'Food' || p.category === 'Cafe') ||
    sedanPois[1];
  const afternoon =
    townPois.find((p) => p.category === 'Fort' || p.category === 'Museum') || sedanPois[2] || townPois[1];
  const sunset =
    townPois.find((p) => p.category === 'Viewpoint' || p.category === 'Desert' || p.is_stargazing_spot) ||
    townPois[townPois.length - 1];

  const stops: ItineraryStop[] = [];
  if (morning) {
    stops.push({
      slot_en: 'Morning',
      slot_ar: 'الصباح',
      title_en: morning.name_en,
      title_ar: morning.name_ar,
      desc_en: morning.short_description_en,
      desc_ar: morning.short_description_ar,
      image_url: morning.image_url,
      poi: morning,
    });
  }
  if (midday) {
    stops.push({
      slot_en: 'Midday',
      slot_ar: 'الظهيرة',
      title_en: midday.name_en,
      title_ar: midday.name_ar,
      desc_en: midday.short_description_en,
      desc_ar: midday.short_description_ar,
      image_url: midday.image_url,
      poi: midday,
    });
  }
  if (opts?.extraFood && foodPois[1]) {
    stops.push({
      slot_en: 'Afternoon Qahwa & Dates',
      slot_ar: 'قهوة وتمور العصر',
      title_en: foodPois[1].name_en,
      title_ar: foodPois[1].name_ar,
      desc_en: foodPois[1].short_description_en,
      desc_ar: foodPois[1].short_description_ar,
      image_url: foodPois[1].image_url,
      poi: foodPois[1],
    });
  }
  if (afternoon && afternoon.slug !== morning?.slug) {
    stops.push({
      slot_en: 'Afternoon',
      slot_ar: 'العصر',
      title_en: afternoon.name_en,
      title_ar: afternoon.name_ar,
      desc_en: afternoon.short_description_en,
      desc_ar: afternoon.short_description_ar,
      image_url: afternoon.image_url,
      poi: afternoon,
    });
  }
  if (sunset && (!opts?.familyOnly || sunset.vehicle_tier <= 2)) {
    stops.push({
      slot_en: 'Sunset',
      slot_ar: 'الغروب',
      title_en: sunset.name_en,
      title_ar: sunset.name_ar,
      desc_en: `${sunset.short_description_en} (${sunset.vehicle_tier_label_en})`,
      desc_ar: `${sunset.short_description_ar} (${sunset.vehicle_tier_label_ar})`,
      image_url: sunset.image_url,
      poi: sunset,
    });
  }

  return {
    text:
      lang === 'ar'
        ? `إليك خطة يوم مريحة في ${townName}، تجمع بين الطبيعة والتراث والإطلالات الموثّقة${
            opts?.familyOnly ? ' (مناسبة للعائلات وسيارات الصالون)' : ''
          }:`
        : `Here's a relaxed one-day plan in ${townName}, blending nature, heritage, and iconic views at an easy pace${
            opts?.familyOnly ? ' (family-friendly & sedan-safe)' : ''
          }.`,
    itinerary: stops,
  };
}

export const GuideView: React.FC = () => {
  const {
    lang,
    isRtl,
    town,
    guideSeedPrompt,
    clearGuideSeedPrompt,
    setSelectedPoi,
    addBooking,
    setActiveTab,
  } = useApp();
  const copy = getCopy(lang);
  const townLabel = town === 'Liwa' ? (lang === 'ar' ? 'ليوا' : 'Liwa') : lang === 'ar' ? 'العين' : 'Al Ain';

  const [messages, setMessages] = useState<ChatMessage[]>([]);
  const [input, setInput] = useState('');
  const [savedNotice, setSavedNotice] = useState(false);

  const sendMessage = (text: string, opts?: { familyOnly?: boolean; extraFood?: boolean }) => {
    const trimmed = text.trim();
    if (!trimmed) return;
    const t = nowTime();
    const userMsg: ChatMessage = {
      id: `u-${Date.now()}`,
      sender: 'user',
      text: trimmed,
      time: t,
    };
    const reply = generateGroundedResponse(trimmed, town, lang, opts);
    const botMsg: ChatMessage = {
      id: `a-${Date.now() + 1}`,
      sender: 'athar',
      text: reply.text,
      time: t,
      itinerary: reply.itinerary,
    };
    setMessages((prev) => [...prev, userMsg, botMsg]);
    setInput('');
    setSavedNotice(false);
  };

  useEffect(() => {
    if (guideSeedPrompt) {
      sendMessage(guideSeedPrompt);
      clearGuideSeedPrompt();
    }
  }, [guideSeedPrompt]);

  const handleSaveItineraryToTrips = () => {
    const refCode = `ATH-${town === 'Liwa' ? 'LIW' : 'ALN'}-${Math.floor(1000 + Math.random() * 9000)}`;
    addBooking({
      reference: refCode,
      destination_en: `${town}, UAE (Athar Guide Plan)`,
      destination_ar: `${town === 'Liwa' ? 'ليوا' : 'العين'}، الإمارات (خطة دليل أثر)`,
      dates_en: 'This Weekend · 1-Day Itinerary',
      dates_ar: 'نهاية الأسبوع · جدول يوم واحد',
      travellers_en: '2 Adults',
      travellers_ar: 'بالغان (2)',
      stay_en: town === 'Liwa' ? 'Liwa Desert Camp' : 'Al Ain Rotana Hotel',
      stay_ar: town === 'Liwa' ? 'مخيم صحراء ليوا' : 'فندق روتانا العين',
      transport_en: town === 'Liwa' ? 'Etihad Rail + Feeder Bus 652' : 'Intercity Bus X90',
      transport_ar: town === 'Liwa' ? 'قطار الاتحاد + حافلة 652' : 'حافلة بين المدن X90',
      totalAed: town === 'Liwa' ? 120 : 65,
      createdAt: Date.now(),
    });
    setSavedNotice(true);
    setTimeout(() => setActiveTab('trips'), 900);
  };

  // =========================================================================
  // GUIDE HOME (Page 16 — "How can I help?") when no messages yet
  // =========================================================================
  if (messages.length === 0) {
    const promptIcons = [Calendar, Tent, Utensils, Sparkles];
    return (
      <div className="pb-28 min-h-[calc(100dvh-20px)] flex flex-col">
        <AtharBrandHeader subtitleMode="tagline" />

        <div className="relative flex-1 flex flex-col justify-between">
          {/* Scenic desert fort fading background matching Page 16 */}
          <div className="relative px-4 pt-2 pb-4 text-center">
            <Sparkles className="w-7 h-7 text-[#C49033] mx-auto mb-1 stroke-[1.5]" />
            <h1 className="text-[30px] font-extrabold text-[#312615] tracking-tight leading-tight">
              {copy.guide.howCanIHelp}
            </h1>
            <p className="text-sm text-[#6A5A42] font-medium mt-1">
              {copy.guide.askAnythingAbout} {townLabel}.
            </p>
          </div>

          <div className="relative px-4 space-y-2.5">
            {/* Soft scenic backdrop behind suggestion cards matching Page 16 */}
            <div className="absolute -top-16 inset-x-0 h-56 overflow-hidden pointer-events-none opacity-85">
              <img
                src={town === 'Liwa' ? IMAGES.dunes : IMAGES.fort}
                alt=""
                className="w-full h-full object-cover"
                style={{
                  maskImage: 'linear-gradient(180deg, transparent 0%, black 35%, black 65%, transparent 100%)',
                  WebkitMaskImage:
                    'linear-gradient(180deg, transparent 0%, black 35%, black 65%, transparent 100%)',
                }}
              />
            </div>

            <div className="relative z-10 space-y-2.5 pt-10">
              {copy.guide.prompts.map((prompt, idx) => {
                const Icon = promptIcons[idx % promptIcons.length];
                return (
                  <button
                    key={prompt}
                    type="button"
                    onClick={() => sendMessage(prompt)}
                    className="w-full glass-panel rounded-[22px] px-3.5 py-3 flex items-center gap-3 text-start transition hover:bg-white/80 active:scale-[0.99]"
                  >
                    <span className="w-10 h-10 rounded-[14px] bg-[#F7E5B8]/85 border border-white/80 flex items-center justify-center text-[#5A451C] shrink-0">
                      <Icon className="w-5 h-5 stroke-[1.75]" />
                    </span>
                    <span className="flex-1 text-[14px] font-semibold text-[#312615] leading-snug">
                      {prompt}
                    </span>
                    <ChevronRight className={`w-4 h-4 text-[#7D6C52] shrink-0 ${isRtl ? 'rotate-180' : ''}`} />
                  </button>
                );
              })}
            </div>
          </div>

          {/* Bottom Ask Athar Input Pill (Page 16) */}
          <form
            onSubmit={(e) => {
              e.preventDefault();
              sendMessage(input);
            }}
            className="px-4 pt-4"
          >
            <div className="glass-panel rounded-full p-1.5 ps-4 flex items-center gap-2">
              <Sparkles className="w-4 h-4 text-[#C28D2E] shrink-0" />
              <input
                id="guide-home-input"
                type="text"
                value={input}
                onChange={(e) => setInput(e.target.value)}
                placeholder={copy.guide.inputPlaceholder}
                className="flex-1 bg-transparent text-[13.5px] text-[#352B1D] placeholder:text-[#7E6E55] focus:outline-none"
              />
              <button
                type="button"
                onClick={() => sendMessage(copy.guide.prompts[0])}
                className="glass-tile w-9 h-9 rounded-full flex items-center justify-center text-[#6A5A42]"
                aria-label="Voice prompt"
              >
                <Mic className="w-4 h-4" />
              </button>
              <button
                id="guide-home-send"
                type="submit"
                className="gold-pill w-10 h-10 rounded-full flex items-center justify-center text-[#352A18]"
                aria-label="Send message"
              >
                <Send className={`w-4 h-4 ${isRtl ? 'rotate-180' : ''}`} />
              </button>
            </div>
          </form>
        </div>
      </div>
    );
  }

  // =========================================================================
  // ACTIVE CHAT & ITINERARY TIMELINE (Page 13)
  // =========================================================================
  return (
    <div className="pb-28 flex flex-col min-h-[calc(100dvh-20px)]">
      <AtharBrandHeader compact subtitleMode="tagline" />

      <div className="px-4 flex-1 flex flex-col space-y-3">
        {/* Guide Top Banner Card matching Page 13 */}
        <div className="glass-panel rounded-[22px] px-3.5 py-2.5 flex items-center gap-3">
          <button
            type="button"
            onClick={() => setMessages([])}
            className="glass-tile w-8 h-8 rounded-full flex items-center justify-center text-[#4C3E2A] shrink-0"
            aria-label="New conversation"
          >
            <ArrowLeft className={`w-4 h-4 ${isRtl ? 'rotate-180' : ''}`} />
          </button>
          <div className="min-w-0 flex-1">
            <div className="font-bold text-sm text-[#312615] leading-tight">{copy.guide.guideTitle}</div>
            <div className="text-[11px] text-[#6B5B44] truncate">{copy.guide.groundedBadge}</div>
          </div>
        </div>

        {/* Chat Thread */}
        <div className="flex-1 space-y-3">
          {messages.map((msg) =>
            msg.sender === 'user' ? (
              <div key={msg.id} className="flex justify-end">
                <div className="gold-pill max-w-[84%] rounded-[22px] rounded-ee-md px-4 py-2.5 text-[13.5px] font-semibold text-[#312614]">
                  <p className="leading-snug">{msg.text}</p>
                  <div className="flex items-center justify-end gap-1 mt-1 text-[10px] text-[#6D5324]">
                    <span>{msg.time}</span>
                    <CheckCheck className="w-3 h-3" />
                  </div>
                </div>
              </div>
            ) : (
              <div key={msg.id} className="glass-panel rounded-[26px] p-3.5 space-y-3">
                <div className="flex items-center gap-2">
                  <span className="w-7 h-7 rounded-full bg-[#FCF6E8] border border-white flex items-center justify-center">
                    <AtharDuneMark className="w-5 h-3" />
                  </span>
                  <span className="font-bold text-xs text-[#362B19]">Athar</span>
                  <span className="text-[10.5px] text-[#7D6C53]">{msg.time}</span>
                </div>

                <p className="text-[13px] text-[#3F3320] leading-relaxed">{msg.text}</p>

                {/* Timeline Itinerary Card matching Page 13 */}
                {msg.itinerary && msg.itinerary.length > 0 && (
                  <div className="glass-tile rounded-[22px] p-2.5 space-y-2 relative">
                    {msg.itinerary.map((stop, idx) => (
                      <div
                        key={`${msg.id}-${idx}`}
                        onClick={() => stop.poi && setSelectedPoi(stop.poi)}
                        className="flex items-center gap-2.5 p-1.5 rounded-[16px] hover:bg-white/45 transition cursor-pointer"
                      >
                        {/* Golden timeline node */}
                        <div className="flex flex-col items-center self-stretch justify-center w-4 shrink-0">
                          <span
                            className={`w-3 h-3 rounded-full border-2 border-[#B38735] ${
                              idx === 0 ? 'bg-[#C9922F]' : 'bg-[#FCF8EF]'
                            }`}
                          />
                        </div>

                        <div className="w-16 h-14 rounded-[12px] overflow-hidden shrink-0 border border-white/80 shadow-sm">
                          <img
                            src={stop.image_url}
                            alt={lang === 'ar' ? stop.title_ar : stop.title_en}
                            className="w-full h-full object-cover"
                          />
                        </div>

                        <div className="flex-1 min-w-0">
                          <div className="text-[10.5px] font-bold text-[#6E6034]">
                            {lang === 'ar' ? stop.slot_ar : stop.slot_en}
                          </div>
                          <div className="text-[13px] font-bold text-[#312615] truncate">
                            {lang === 'ar' ? stop.title_ar : stop.title_en}
                          </div>
                          <p className="text-[11px] text-[#64553F] line-clamp-2 leading-snug">
                            {lang === 'ar' ? stop.desc_ar : stop.desc_en}
                          </p>
                        </div>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            )
          )}
        </div>

        {/* 3 Quick Refinement Chips matching Page 13 */}
        <div className="flex items-center gap-1.5 overflow-x-auto no-scrollbar pt-1">
          <button
            type="button"
            onClick={() =>
              sendMessage(
                lang === 'ar' ? `أضف محطات طعام في ${townLabel}` : `Add local food stops in ${townLabel}`,
                { extraFood: true }
              )
            }
            className="shrink-0 glass-tile rounded-full px-3 py-2 text-[11.5px] font-semibold text-[#3C301E] inline-flex items-center gap-1.5 active:scale-95"
          >
            <Utensils className="w-3.5 h-3.5 text-[#8A6728]" />
            <span>{copy.guide.addFoodStops}</span>
          </button>

          <button
            type="button"
            onClick={() =>
              sendMessage(
                lang === 'ar'
                  ? `اجعل الجدول مناسباً للعائلات وسيارات الصالون في ${townLabel}`
                  : `Make it family-friendly and sedan-safe in ${townLabel}`,
                { familyOnly: true }
              )
            }
            className="shrink-0 glass-tile rounded-full px-3 py-2 text-[11.5px] font-semibold text-[#3C301E] inline-flex items-center gap-1.5 active:scale-95"
          >
            <Users className="w-3.5 h-3.5 text-[#8A6728]" />
            <span>{copy.guide.makeFamilyFriendly}</span>
          </button>

          <button
            type="button"
            onClick={handleSaveItineraryToTrips}
            className="shrink-0 glass-tile rounded-full px-3 py-2 text-[11.5px] font-semibold text-[#3C301E] inline-flex items-center gap-1.5 active:scale-95"
          >
            {savedNotice ? (
              <Check className="w-3.5 h-3.5 text-[#4F6B28]" />
            ) : (
              <Bookmark className="w-3.5 h-3.5 text-[#8A6728]" />
            )}
            <span>{savedNotice ? copy.guide.savedToTrips : copy.guide.saveToTrips}</span>
          </button>
        </div>

        {/* Chat Input Composer */}
        <form
          onSubmit={(e) => {
            e.preventDefault();
            sendMessage(input);
          }}
          className="glass-panel rounded-full p-1.5 ps-3.5 flex items-center gap-2"
        >
          <Mic className="w-4 h-4 text-[#7D6C52] shrink-0" />
          <input
            type="text"
            value={input}
            onChange={(e) => setInput(e.target.value)}
            placeholder={copy.guide.inputPlaceholder}
            className="flex-1 bg-transparent text-[13px] text-[#352B1D] placeholder:text-[#7F6E56] focus:outline-none"
          />
          <button
            type="submit"
            className="gold-pill w-9 h-9 rounded-full flex items-center justify-center"
            aria-label="Send"
          >
            <Send className={`w-4 h-4 ${isRtl ? 'rotate-180' : ''}`} />
          </button>
        </form>
      </div>
    </div>
  );
};

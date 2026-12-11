import React, { useState } from 'react';
import { Bookmark, ChevronDown, Globe, MapPin } from 'lucide-react';
import { useApp } from '../context/AppContext';
import { getCopy } from '../i18n/translations';
import type { Town } from '../types/athar';

interface AtharBrandHeaderProps {
  compact?: boolean;
  subtitleMode?: 'tagline' | 'motto';
  showTownPicker?: boolean;
}

export const AtharDuneMark: React.FC<{ className?: string }> = ({ className = 'w-16 h-6' }) => (
  <svg viewBox="0 0 140 42" fill="none" className={className} aria-hidden="true">
    <defs>
      <linearGradient id="athar-dune-grad" x1="0%" y1="0%" x2="100%" y2="0%">
        <stop offset="0%" stopColor="#DFB459" />
        <stop offset="50%" stopColor="#B88123" />
        <stop offset="100%" stopColor="#E4B85E" />
      </linearGradient>
    </defs>
    <path
      d="M8 34 C36 27, 52 8, 70 8 C88 8, 105 26, 132 34"
      stroke="url(#athar-dune-grad)"
      strokeWidth="3.2"
      strokeLinecap="round"
    />
    <path
      d="M36 35 C55 30, 68 18, 84 18 C99 18, 113 28, 130 34"
      stroke="#C99438"
      strokeWidth="2.1"
      strokeLinecap="round"
      opacity="0.82"
    />
  </svg>
);

export const AtharBrandHeader: React.FC<AtharBrandHeaderProps> = ({
  compact = false,
  subtitleMode = 'motto',
  showTownPicker = true,
}) => {
  const { lang, toggleLang, town, setTown, savedItems, setSavedDrawerOpen } = useApp();
  const copy = getCopy(lang);
  const [townOpen, setTownOpen] = useState(false);

  const towns: { id: Town; labelEn: string; labelAr: string }[] = [
    { id: 'Liwa', labelEn: 'Liwa', labelAr: 'ليوا' },
    { id: 'Al Ain', labelEn: 'Al Ain', labelAr: 'العين' },
  ];

  const currentTownLabel = town === 'Liwa' ? (lang === 'ar' ? 'ليوا' : 'Liwa') : lang === 'ar' ? 'العين' : 'Al Ain';

  return (
    <header className="relative z-30 px-4 pt-3 pb-2">
      {/* Top utility row: Town selector + Language RTL toggle + Saved drawer trigger */}
      <div className="flex items-center justify-between gap-2 mb-1">
        {showTownPicker ? (
          <div className="relative">
            <button
              id="town-selector-btn"
              type="button"
              onClick={() => setTownOpen((o) => !o)}
              className="glass-tile flex items-center gap-1.5 rounded-full px-3 py-1.5 text-xs font-semibold text-[#3C3120] transition active:scale-95"
              aria-label="Select UAE town"
            >
              <MapPin className="w-3.5 h-3.5 text-[#9C6E27]" />
              <span>{currentTownLabel}</span>
              <ChevronDown className="w-3.5 h-3.5 text-[#7A684C]" />
            </button>
            {townOpen && (
              <div className="absolute start-0 mt-1.5 w-36 glass-panel rounded-2xl p-1.5 z-50">
                {towns.map((t) => (
                  <button
                    key={t.id}
                    type="button"
                    onClick={() => {
                      setTown(t.id);
                      setTownOpen(false);
                    }}
                    className={`w-full flex items-center justify-between rounded-xl px-3 py-2 text-xs font-semibold transition ${
                      town === t.id
                        ? 'gold-pill text-[#352A18]'
                        : 'text-[#4B3E2A] hover:bg-white/40'
                    }`}
                  >
                    <span>{lang === 'ar' ? t.labelAr : t.labelEn}</span>
                    {town === t.id && <span className="w-1.5 h-1.5 rounded-full bg-[#495428]" />}
                  </button>
                ))}
              </div>
            )}
          </div>
        ) : (
          <div className="w-16" />
        )}

        <div className="flex items-center gap-1.5">
          <button
            id="lang-toggle-btn"
            type="button"
            onClick={toggleLang}
            className="glass-tile flex items-center gap-1 rounded-full px-2.5 py-1.5 text-[11px] font-bold text-[#443724] transition hover:bg-white/70 active:scale-95"
            aria-label="Toggle English or Arabic"
          >
            <Globe className="w-3.5 h-3.5 text-[#9C6E27]" />
            <span>{lang === 'en' ? 'عربي' : 'EN'}</span>
          </button>

          <button
            id="open-saved-drawer-btn"
            type="button"
            onClick={() => setSavedDrawerOpen(true)}
            className="relative glass-tile flex items-center justify-center w-9 h-9 rounded-full text-[#443724] transition hover:bg-white/70 active:scale-95"
            aria-label="Open Your Saved"
          >
            <Bookmark className="w-4 h-4 stroke-[1.9]" />
            {savedItems.length > 0 && (
              <span className="absolute -top-0.5 -end-0.5 min-w-[17px] h-[17px] px-1 rounded-full bg-[#C98E2E] text-white text-[10px] font-bold flex items-center justify-center shadow-sm">
                {savedItems.length}
              </span>
            )}
          </button>
        </div>
      </div>

      {/* Centered Athar Crest + Wordmark matching PDF Pages 4-20 */}
      <div className={`flex flex-col items-center text-center ${compact ? '-mt-2' : '-mt-1'}`}>
        <AtharDuneMark className={compact ? 'w-14 h-5' : 'w-16 h-6'} />
        <div
          className={`font-normal text-[#3B3120] leading-none mt-0.5 ${
            lang === 'ar'
              ? 'text-xl font-bold tracking-normal'
              : compact
                ? 'text-[19px] tracking-[0.34em] ps-[0.34em]'
                : 'text-[22px] tracking-[0.36em] ps-[0.36em]'
          }`}
        >
          {copy.brand}
        </div>
        {!compact && (
          <p className="text-[11px] text-[#6B5D47] mt-1 font-medium">
            {subtitleMode === 'tagline' ? copy.tagline : copy.motto}
          </p>
        )}
      </div>
    </header>
  );
};

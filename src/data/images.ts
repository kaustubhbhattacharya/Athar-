import busImg from '../assets/images/bus.webp?inline';
import campImg from '../assets/images/camp.webp?inline';
import craftsImg from '../assets/images/crafts.webp?inline';
import datesImg from '../assets/images/dates.webp?inline';
import dunesImg from '../assets/images/dunes.webp?inline';
import feastImg from '../assets/images/feast.webp?inline';
import fortImg from '../assets/images/fort.webp?inline';
import oasisImg from '../assets/images/oasis.webp?inline';
import oudImg from '../assets/images/oud.webp?inline';
import palaceImg from '../assets/images/palace.webp?inline';
import railImg from '../assets/images/rail.webp?inline';
import resortImg from '../assets/images/resort.webp?inline';

export const IMAGES = {
  bus: busImg,
  camp: campImg,
  crafts: craftsImg,
  dates: datesImg,
  dunes: dunesImg,
  feast: feastImg,
  fort: fortImg,
  oasis: oasisImg,
  oud: oudImg,
  palace: palaceImg,
  rail: railImg,
  resort: resortImg,
} as const;

const PATH_MAP: Record<string, string> = {
  '/images/bus.jpg': busImg,
  '/images/camp.jpg': campImg,
  '/images/crafts.jpg': craftsImg,
  '/images/dates.jpg': datesImg,
  '/images/dunes.jpg': dunesImg,
  '/images/feast.jpg': feastImg,
  '/images/fort.jpg': fortImg,
  '/images/oasis.jpg': oasisImg,
  '/images/oud.jpg': oudImg,
  '/images/palace.jpg': palaceImg,
  '/images/rail.jpg': railImg,
  '/images/resort.jpg': resortImg,
};

export function resolveImage(path: string | null | undefined): string {
  if (!path) return fortImg;
  if (path.startsWith('data:')) return path;
  if (PATH_MAP[path]) return PATH_MAP[path];
  const match = path.match(/([a-z]+)\.(?:jpg|jpeg|png|webp)$/i);
  if (match) {
    const key = match[1].toLowerCase() as keyof typeof IMAGES;
    if (key in IMAGES) return IMAGES[key];
  }
  return fortImg;
}

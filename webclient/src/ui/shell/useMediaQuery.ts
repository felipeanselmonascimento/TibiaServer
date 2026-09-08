import { useEffect, useState } from "react";

/** o mesmo corte do CSS: celular ate' 760 px, ou toque ate' 1100 px (celular deitado) */
export const MOBILE_QUERY = "(max-width: 760px), (pointer: coarse) and (max-width: 1100px)";

/** true enquanto a media query casa (re-renderiza ao mudar) */
export function useMediaQuery(query: string): boolean {
  const get = () => typeof window !== "undefined" && typeof window.matchMedia === "function" ? window.matchMedia(query).matches : false;
  const [matches, setMatches] = useState<boolean>(get);
  useEffect(() => {
    if (typeof window === "undefined" || typeof window.matchMedia !== "function") return;
    const mq = window.matchMedia(query);
    const on = () => setMatches(mq.matches);
    on();
    mq.addEventListener("change", on);
    return () => mq.removeEventListener("change", on);
  }, [query]);
  return matches;
}

/** `?ui=mobile` / `?ui=desktop` na URL forcam o modo (sondas headless nao tem pointer: coarse) */
const forcedUi = (): boolean | null => {
  if (typeof location === "undefined") return null;
  const v = new URLSearchParams(location.search).get("ui");
  return v === "mobile" ? true : v === "desktop" ? false : null;
};
export const useIsMobile = (): boolean => { const m = useMediaQuery(MOBILE_QUERY); return forcedUi() ?? m; };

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

export const useIsMobile = () => useMediaQuery(MOBILE_QUERY);

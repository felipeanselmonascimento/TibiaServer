import { createContext, useContext, type ReactNode } from "react";
import type { Services } from "@/app/container";

const ServicesContext = createContext<Services | null>(null);

export function ServicesProvider({ services, children }: { services: Services; children: ReactNode }) {
  return <ServicesContext.Provider value={services}>{children}</ServicesContext.Provider>;
}

/** Injecao de dependencia para a UI: telas pedem contratos, nunca instanciam infra. */
export function useServices(): Services {
  const s = useContext(ServicesContext);
  if (!s) throw new Error("useServices fora do ServicesProvider");
  return s;
}

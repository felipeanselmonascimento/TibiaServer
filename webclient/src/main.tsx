import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import { createContainer } from "./app/container";
import { ServicesProvider } from "./ui/ServicesContext";
import { App } from "./ui/App";
import { aplicaBaseDaArte } from "./ui/styles/artBase";
import "./ui/styles/theme.css";

// Composition root: monta os servicos concretos UMA vez e injeta na UI.
const services = createContainer();

// a arte de public/ depende da `base` do build (/ em dev, /beta/ no beta)
aplicaBaseDaArte();

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <ServicesProvider services={services}>
      <App />
    </ServicesProvider>
  </StrictMode>,
);

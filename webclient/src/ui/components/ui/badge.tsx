import type { ComponentProps } from "react";
import { cn } from "./cn";
import "./ui.css";

export type BadgeVariant = "default" | "secondary" | "outline" | "destructive" | "success" | "warning" | "ghost";

/** shadcn/ui Badge: span com variante em data-* (success/warning sao extras do tema do jogo) */
function Badge({ className, variant = "default", ...props }: ComponentProps<"span"> & { variant?: BadgeVariant }) {
  return <span data-slot="badge" data-variant={variant} className={cn("ui-badge", className)} {...props} />;
}

export { Badge };

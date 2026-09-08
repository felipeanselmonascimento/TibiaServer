import type { ComponentProps, CSSProperties } from "react";
import { cn } from "./cn";
import "./ui.css";

/** shadcn/ui Card: Card (default | sm; `accent` pinta a borda esquerda) / CardHeader / CardTitle / CardDescription / CardAction / CardContent / CardFooter */
function Card({ className, size = "default", accent, style, ...props }: ComponentProps<"div"> & { size?: "default" | "sm"; accent?: string | undefined }) {
  const st: CSSProperties | undefined = accent ? { ...style, ["--ui-card-accent" as string]: accent } : style;
  return <div data-slot="card" data-size={size} data-accent={accent ? "" : undefined} className={cn("ui-card", className)} style={st} {...props} />;
}
function CardHeader({ className, ...props }: ComponentProps<"div">) {
  return <div data-slot="card-header" className={cn("ui-card-header", className)} {...props} />;
}
function CardTitle({ className, ...props }: ComponentProps<"div">) {
  return <div data-slot="card-title" className={cn("ui-card-title", className)} {...props} />;
}
function CardDescription({ className, ...props }: ComponentProps<"div">) {
  return <div data-slot="card-description" className={cn("ui-card-description", className)} {...props} />;
}
function CardAction({ className, ...props }: ComponentProps<"div">) {
  return <div data-slot="card-action" className={cn("ui-card-action", className)} {...props} />;
}
function CardContent({ className, ...props }: ComponentProps<"div">) {
  return <div data-slot="card-content" className={cn("ui-card-content", className)} {...props} />;
}
function CardFooter({ className, ...props }: ComponentProps<"div">) {
  return <div data-slot="card-footer" className={cn("ui-card-footer", className)} {...props} />;
}

export { Card, CardAction, CardContent, CardDescription, CardFooter, CardHeader, CardTitle };

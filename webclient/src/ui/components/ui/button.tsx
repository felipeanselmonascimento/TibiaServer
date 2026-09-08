import { Button as ButtonPrimitive } from "@base-ui/react/button";
import { cn } from "./cn";
import "./ui.css";

export type ButtonVariant = "default" | "secondary" | "outline" | "ghost" | "destructive" | "link";
export type ButtonSize = "default" | "xs" | "sm" | "lg" | "icon" | "icon-xs" | "icon-sm";

/** shadcn/ui Button (Base UI): variante e tamanho viram data-* e o ui.css desenha */
function Button({ className, variant = "default", size = "default", ...props }: ButtonPrimitive.Props & { variant?: ButtonVariant; size?: ButtonSize }) {
  return <ButtonPrimitive data-slot="button" data-variant={variant} data-size={size} className={cn("ui-btn", className as string)} {...props} />;
}

export { Button };

import { Separator as SeparatorPrimitive } from "@base-ui/react/separator";
import { cn } from "./cn";
import "./ui.css";

/** shadcn/ui Separator (Base UI) */
function Separator({ className, orientation = "horizontal", ...props }: SeparatorPrimitive.Props) {
  return <SeparatorPrimitive data-slot="separator" orientation={orientation} className={cn("ui-separator", className as string)} {...props} />;
}

export { Separator };

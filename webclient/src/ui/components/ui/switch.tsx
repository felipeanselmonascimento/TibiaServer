import type { ReactNode } from "react";
import { Switch as SwitchPrimitive } from "@base-ui/react/switch";
import { cn } from "./cn";
import "./ui.css";

/** shadcn/ui Switch (Base UI Switch.Root + Thumb) */
function Switch({ className, size = "default", ...props }: SwitchPrimitive.Root.Props & { size?: "sm" | "default" }) {
  return (
    <SwitchPrimitive.Root data-slot="switch" data-size={size} className={cn("ui-switch", className as string)} {...props}>
      <SwitchPrimitive.Thumb data-slot="switch-thumb" className="ui-switch-thumb" />
    </SwitchPrimitive.Root>
  );
}

/** Switch com rotulo ao lado (Field do shadcn, na forma minima que o Helper usa) */
function SwitchField({ label, className, testId, ...props }: SwitchPrimitive.Root.Props & { size?: "sm" | "default"; label?: ReactNode; testId?: string | undefined }) {
  return (
    <label className={cn("ui-switch-field", className as string)}>
      <Switch data-testid={testId} {...props} />
      {label !== undefined && <span className="ui-switch-label">{label}</span>}
    </label>
  );
}

export { Switch, SwitchField };

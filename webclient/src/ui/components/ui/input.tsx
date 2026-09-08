import type { ComponentProps } from "react";
import { Input as InputPrimitive } from "@base-ui/react/input";
import { cn } from "./cn";
import "./ui.css";

/** shadcn/ui Input (Base UI Input) */
function Input({ className, type, ...props }: ComponentProps<"input">) {
  return <InputPrimitive type={type} data-slot="input" className={cn("ui-input", className)} {...props} />;
}

/** shadcn/ui Textarea */
function Textarea({ className, ...props }: ComponentProps<"textarea">) {
  return <textarea data-slot="textarea" className={cn("ui-textarea", className)} {...props} />;
}

export { Input, Textarea };

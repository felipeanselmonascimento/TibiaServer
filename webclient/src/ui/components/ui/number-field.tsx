import type { ReactNode } from "react";
import { NumberField as NumberFieldPrimitive } from "@base-ui/react/number-field";
import { cn } from "./cn";
import "./ui.css";

/** Number Field na composicao do shadcn (Base UI NumberField): Root / Group / Decrement / Input / Increment */
function NumberField({ className, ...props }: NumberFieldPrimitive.Root.Props) {
  return <NumberFieldPrimitive.Root data-slot="number-field" className={cn("ui-numfield", className as string)} {...props} />;
}
function NumberFieldGroup({ className, ...props }: NumberFieldPrimitive.Group.Props) {
  return <NumberFieldPrimitive.Group data-slot="number-field-group" className={cn("ui-numfield-group", className as string)} {...props} />;
}
function NumberFieldDecrement({ className, children = "−", ...props }: NumberFieldPrimitive.Decrement.Props) {
  return <NumberFieldPrimitive.Decrement data-slot="number-field-decrement" className={cn("ui-numfield-btn", className as string)} {...props}>{children}</NumberFieldPrimitive.Decrement>;
}
function NumberFieldIncrement({ className, children = "+", ...props }: NumberFieldPrimitive.Increment.Props) {
  return <NumberFieldPrimitive.Increment data-slot="number-field-increment" className={cn("ui-numfield-btn", className as string)} {...props}>{children}</NumberFieldPrimitive.Increment>;
}
function NumberFieldInput({ className, ...props }: NumberFieldPrimitive.Input.Props) {
  return <NumberFieldPrimitive.Input data-slot="number-field-input" className={cn("ui-numfield-input", className as string)} {...props} />;
}

/**
 * Caso comum do Helper: porcentagem com prefixo ("vida ≤"), passo de 5, 0..100.
 * O valor exibido leva o "%" (format do Intl); o `testId` cai no input.
 */
function PercentField({ value, onChange, prefix, min = 0, max = 100, step = 5, testId, className }: { value: number; onChange(v: number): void; prefix?: ReactNode; min?: number; max?: number; step?: number; testId?: string | undefined; className?: string | undefined }) {
  return (
    <NumberField value={value} min={min} max={max} step={step} onValueChange={(v) => { if (v !== null) onChange(Math.max(min, Math.min(max, v))); }} format={{ style: "unit", unit: "percent", unitDisplay: "narrow" }} className={className}>
      <NumberFieldGroup>
        {prefix !== undefined && <span className="ui-numfield-prefix">{prefix}</span>}
        <NumberFieldDecrement aria-label="menos" />
        <NumberFieldInput data-testid={testId} />
        <NumberFieldIncrement aria-label="mais" />
      </NumberFieldGroup>
    </NumberField>
  );
}

export { NumberField, NumberFieldDecrement, NumberFieldGroup, NumberFieldIncrement, NumberFieldInput, PercentField };

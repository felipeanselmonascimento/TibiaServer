import type { ReactNode } from "react";
import { Select as SelectPrimitive } from "@base-ui/react/select";
import { cn } from "./cn";
import "./ui.css";

/**
 * Select do shadcn/ui (variante Base UI, ui.shadcn.com/docs/components/base/select) portado
 * para o client: mesma composicao (Select / SelectTrigger / SelectValue / SelectContent /
 * SelectGroup / SelectLabel / SelectItem / SelectSeparator), so' que estilizado em CSS puro com
 * o tema dourado das janelas (o projeto nao usa Tailwind). O popup vai num portal para o body,
 * entao funciona dentro de qualquer janela sem brigar com overflow/z-index.
 *
 * `SimpleSelect` e' o atalho para o caso comum (lista de {value,label}): e' o que substituiu o
 * <select> nativo do client.
 */

const Select = SelectPrimitive.Root;

function SelectGroup({ className, ...props }: SelectPrimitive.Group.Props) {
  return <SelectPrimitive.Group data-slot="select-group" className={cn("ui-select-group", className as string)} {...props} />;
}

function SelectValue({ className, ...props }: SelectPrimitive.Value.Props) {
  return <SelectPrimitive.Value data-slot="select-value" className={cn("ui-select-value", className as string)} {...props} />;
}

function ChevronIcon() {
  return (
    <svg className="ui-select-chevron" viewBox="0 0 16 16" width="14" height="14" aria-hidden="true">
      <path d="M4 6l4 4 4-4" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}
function CheckIcon() {
  return (
    <svg viewBox="0 0 16 16" width="12" height="12" aria-hidden="true">
      <path d="M3 8.5l3 3 7-7" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

function SelectTrigger({ className, size = "default", variant = "default", children, ...props }: SelectPrimitive.Trigger.Props & { size?: "sm" | "default"; variant?: "default" | "quiet" }) {
  return (
    <SelectPrimitive.Trigger data-slot="select-trigger" data-size={size} data-variant={variant} className={cn("ui-select-trigger", className as string)} {...props}>
      {children}
      <SelectPrimitive.Icon render={<ChevronIcon />} />
    </SelectPrimitive.Trigger>
  );
}

function SelectContent({
  className, children, side = "bottom", sideOffset = 4, align = "center", alignOffset = 0, alignItemWithTrigger = true, ...props
}: SelectPrimitive.Popup.Props & Pick<SelectPrimitive.Positioner.Props, "align" | "alignOffset" | "side" | "sideOffset" | "alignItemWithTrigger">) {
  return (
    <SelectPrimitive.Portal>
      {/* keydown parado aqui: com o popup aberto as setas navegam a lista, nao andam com o personagem */}
      <SelectPrimitive.Positioner side={side} sideOffset={sideOffset} align={align} alignOffset={alignOffset} alignItemWithTrigger={alignItemWithTrigger} className="ui-select-positioner" onKeyDown={(e) => e.stopPropagation()}>
        <SelectPrimitive.Popup data-slot="select-content" data-align-trigger={alignItemWithTrigger} className={cn("ui-select-popup", className as string)} {...props}>
          <SelectPrimitive.ScrollUpArrow className="ui-select-scroll" data-direction="up">▲</SelectPrimitive.ScrollUpArrow>
          <SelectPrimitive.List className="ui-select-list">{children}</SelectPrimitive.List>
          <SelectPrimitive.ScrollDownArrow className="ui-select-scroll" data-direction="down">▼</SelectPrimitive.ScrollDownArrow>
        </SelectPrimitive.Popup>
      </SelectPrimitive.Positioner>
    </SelectPrimitive.Portal>
  );
}

function SelectLabel({ className, ...props }: SelectPrimitive.GroupLabel.Props) {
  return <SelectPrimitive.GroupLabel data-slot="select-label" className={cn("ui-select-label", className as string)} {...props} />;
}

function SelectItem({ className, children, ...props }: SelectPrimitive.Item.Props) {
  return (
    <SelectPrimitive.Item data-slot="select-item" className={cn("ui-select-item", className as string)} {...props}>
      <SelectPrimitive.ItemText className="ui-select-item-text">{children}</SelectPrimitive.ItemText>
      <SelectPrimitive.ItemIndicator render={<span className="ui-select-indicator" />}><CheckIcon /></SelectPrimitive.ItemIndicator>
    </SelectPrimitive.Item>
  );
}

function SelectSeparator({ className, ...props }: SelectPrimitive.Separator.Props) {
  return <SelectPrimitive.Separator data-slot="select-separator" className={cn("ui-select-separator", className as string)} {...props} />;
}

export interface SimpleSelectOption<T> { value: T; label: ReactNode; disabled?: boolean }

/**
 * Caso comum: lista plana de opcoes. `value` null mostra o `placeholder`. `testId` cai no
 * botao (trigger); o texto escolhido fica no `data-slot="select-value"` dentro dele.
 */
export function SimpleSelect<T extends string | number>({ value, options, onChange, testId, title, className, size = "default", variant = "default", disabled, placeholder = "escolher", align = "start" }: {
  value: T | null;
  options: ReadonlyArray<SimpleSelectOption<T>>;
  onChange(v: T): void;
  testId?: string | undefined;
  title?: string | undefined;
  className?: string | undefined;
  size?: "sm" | "default";
  variant?: "default" | "quiet";
  disabled?: boolean | undefined;
  placeholder?: ReactNode;
  align?: "start" | "center" | "end";
}) {
  return (
    <Select<T> items={options.map((o) => ({ value: o.value, label: o.label }))} value={value} onValueChange={(v) => { if (v !== null && v !== undefined) onChange(v); }} disabled={disabled}>
      <SelectTrigger className={className} size={size} variant={variant} title={title} data-testid={testId} onKeyDown={(e) => e.stopPropagation()}>
        <SelectValue placeholder={placeholder} />
      </SelectTrigger>
      <SelectContent align={align}>
        {options.map((o) => <SelectItem key={String(o.value)} value={o.value} disabled={o.disabled}>{o.label}</SelectItem>)}
      </SelectContent>
    </Select>
  );
}

export { Select, SelectContent, SelectGroup, SelectItem, SelectLabel, SelectSeparator, SelectTrigger, SelectValue };

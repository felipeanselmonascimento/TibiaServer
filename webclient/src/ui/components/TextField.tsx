import type { InputHTMLAttributes } from "react";

export function TextField({ label, id, ...rest }: InputHTMLAttributes<HTMLInputElement> & { label: string; id: string }) {
  return (
    <label className="field" htmlFor={id}>
      <span className="field-label">{label}</span>
      <input id={id} className="field-input" {...rest} />
    </label>
  );
}

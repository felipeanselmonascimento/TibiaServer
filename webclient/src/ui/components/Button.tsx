import type { ButtonHTMLAttributes } from "react";

type Variant = "primary" | "secondary";

export function Button({ variant = "primary", className = "", ...rest }: ButtonHTMLAttributes<HTMLButtonElement> & { variant?: Variant }) {
  return <button className={`btn btn-${variant} ${className}`.trim()} {...rest} />;
}

/** junta classes ignorando o que for falso (o `cn` do shadcn sem tailwind-merge — aqui nao ha utilitarios para fundir) */
export const cn = (...parts: Array<string | false | null | undefined>): string => parts.filter(Boolean).join(" ");

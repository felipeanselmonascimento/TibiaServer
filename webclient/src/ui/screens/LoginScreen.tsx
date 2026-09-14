import { useState, type FormEvent } from "react";
import { useLogin } from "../hooks/useLogin";
import { useServices } from "../ServicesContext";
import { Button } from "../components/Button";
import { TextField } from "../components/TextField";

export function LoginScreen() {
  const { login, status, errorMessage, rememberedEmail } = useLogin();
  const { siteUrl } = useServices().config;
  const [email, setEmail] = useState(rememberedEmail);
  const [password, setPassword] = useState("");
  const [stayLoggedIn, setStayLoggedIn] = useState(rememberedEmail !== "");
  const busy = status === "authenticating";

  const onSubmit = async (e: FormEvent) => {
    e.preventDefault();
    await login({ email: email.trim(), password, stayLoggedIn });
  };

  return (
    <main className="screen screen-login">
      <div className="panel panel-login">
        <img className="crest" src={`${import.meta.env.BASE_URL}logo.png`} alt="Elysera" />
        <h1 className="title">Elysera</h1>
        <form onSubmit={onSubmit} className="form" data-testid="login-form" noValidate>
          <TextField id="email" label="E-mail" type="text" autoComplete="username" inputMode="email" autoCapitalize="none"
            value={email} onChange={(e) => setEmail(e.target.value)} required disabled={busy} />
          <TextField id="password" label="Senha" type="password" autoComplete="current-password"
            value={password} onChange={(e) => setPassword(e.target.value)} required disabled={busy} />
          <label className="checkbox">
            <input type="checkbox" checked={stayLoggedIn} onChange={(e) => setStayLoggedIn(e.target.checked)} disabled={busy} />
            <span>Lembrar de mim</span>
          </label>
          {errorMessage && <p className="error" role="alert">{errorMessage}</p>}
          <Button type="submit" disabled={busy} data-testid="login-submit">{busy ? "Entrando…" : "Entrar"}</Button>
        </form>
        <nav className="links">
          <a href={`${siteUrl}/account/create`} target="_blank" rel="noreferrer">Criar conta</a>
          <a href={`${siteUrl}/account/lost`} target="_blank" rel="noreferrer">Esqueci a senha</a>
        </nav>
      </div>
    </main>
  );
}

import { describe, it, expect, vi } from "vitest";
import { HttpLoginService } from "@/infra/net/HttpLoginService";
import type { ILogger } from "@/shared/logger";

const silent: ILogger = { debug() {}, info() {}, warn() {}, error() {} };

function fetchReturning(status: number, body: unknown): typeof fetch {
  return vi.fn(async () => new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } })) as unknown as typeof fetch;
}

describe("HttpLoginService", () => {
  const creds = { email: "@test2", password: "test", stayLoggedIn: false };

  it("manda o JSON que o login-server espera e devolve sessao/personagens", async () => {
    const fetchFn = fetchReturning(200, {
      session: { sessionkey: "abc", ispremium: false, premiumuntil: 0, lastlogintime: 0, status: "active" },
      playdata: { characters: [{ name: "Rook Noob 2", level: 8, vocation: "None", worldid: 1 }], worlds: [{ id: 1, name: "Elysera" }] },
      assetkey: "ff",
    });
    const svc = new HttpLoginService("http://x/login", fetchFn, silent);
    const r = await svc.login(creds);
    expect(r.ok).toBe(true);
    if (!r.ok) return;
    expect(r.value.session.sessionkey).toBe("abc");
    expect(r.value.characters[0]?.name).toBe("Rook Noob 2");
    const [url, init] = (fetchFn as unknown as ReturnType<typeof vi.fn>).mock.calls[0] as [string, RequestInit];
    expect(url).toBe("http://x/login");
    expect(JSON.parse(init.body as string)).toMatchObject({ type: "login", email: "@test2", password: "test" });
  });

  it("senha errada vira LoginError invalid_credentials", async () => {
    const svc = new HttpLoginService("http://x/login", fetchReturning(200, { errorCode: 3, errorMessage: "Account email or password is not correct." }), silent);
    const r = await svc.login(creds);
    expect(r.ok).toBe(false);
    if (r.ok) return;
    expect(r.error.kind).toBe("invalid_credentials");
  });

  it("rede fora vira LoginError network", async () => {
    const failing = vi.fn(async () => { throw new TypeError("Failed to fetch"); }) as unknown as typeof fetch;
    const svc = new HttpLoginService("http://x/login", failing, silent);
    const r = await svc.login(creds);
    expect(r.ok).toBe(false);
    if (r.ok) return;
    expect(r.error.kind).toBe("network");
  });
});

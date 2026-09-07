// Espelho do JSON do login-server (login-server/src/api/models/*.go). Nomes em
// minusculas de proposito: sao os do wire; o dominio nao os renomeia para nao
// esconder o contrato.
export interface Credentials {
  email: string;
  password: string;
  stayLoggedIn: boolean;
}

export interface Session {
  sessionkey: string;
  ispremium: boolean;
  premiumuntil: number;
  lastlogintime: number;
  status: string;
}

export interface Character {
  worldid: number;
  name: string;
  level: number;
  vocation: string;
  ismale: boolean;
  ismaincharacter: boolean;
  ishidden: boolean;
  outfitid: number;
  addonsflags: number;
  headcolor: number;
  torsocolor: number;
  legscolor: number;
  detailcolor: number;
}

export interface World {
  id: number;
  name: string;
  externaladdressunprotected: string;
  externalportunprotected: number;
  externaladdressprotected: string;
  externalportprotected: number;
  location: string;
  pvptype: number;
}

export interface LoginResult {
  session: Session;
  characters: Character[];
  worlds: World[];
  /** chave do asset-tier (camada 3) — irrelevante para este client, mantida pelo contrato */
  assetKey: string;
}

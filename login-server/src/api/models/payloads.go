package models

type RequestPayload struct {
	AssetVersion string `json:"assetversion"`
	ClientType uint32 `json:"clienttype"`
	ClientVersion string `json:"clientversion"`
	DeviceCookie string `json:"devicecookie"`
	Email string `json:"email"`
	FromTimestamp uint64 `json:"fromtimestamp"`
	// GToken: token de login social (Google) emitido pelo servico gauth/.
	// O client do RubinOT manda tanto password=ptoken quanto gtoken=token;
	// quando password vier vazio, o gtoken assume o lugar dele (api/login.go).
	GToken string `json:"gtoken"`
	IsReturner bool `json:"isreturner"`
	Password string `json:"password"`
	ShowRewardNews bool `json:"showrewardnews"`
	StayLoggedIn bool `json:"stayloggedin"`
	Type string `json:"type"`
	ViewedID uint32 `json:"viewedid"`
}

type ResponsePayload struct {
	DeviceCookie string `json:"devicecookie"`
	LoginEmail string `json:"loginemail"`
	PlayData PlayData `json:"playdata"`
	Session Session `json:"session"`
	// AssetKey: chave do asset-tier (camada 3 da protecao do client). Entregue
	// SO apos autenticar; o client a usa pra montar assets.epk (mods game_* de
	// valor). Hex de 64 chars, por versao do client. Vazia = sem protecao asset.
	AssetKey string `json:"assetkey,omitempty"`
}

type LoginErrorPayload struct {
	ErrorCode    int    `json:"errorCode"`
	ErrorMessage string `json:"errorMessage"`
}

type PlayData struct {
	Characters []CharacterPayload `json:"characters"`
	Worlds     []World            `json:"worlds"`
}

package database

import (
	"context"
	"crypto/rand"
	"crypto/sha1"
	"crypto/sha256"
	"database/sql"
	"database/sql/driver"
	"encoding/hex"
	"errors"
	"fmt"
	"strings"
	"time"

	mysqlDriver "github.com/go-sql-driver/mysql"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/serviceerrors"
)

type Account struct {
	ID        uint32 `json:"id"`
	Email     string `json:"email"`
	Password  string `json:"password"`
	Type      uint32 `json:"type"`
	PremDays  uint32 `json:"premdays"`
	LastDay   uint32 `json:"lastday"`
	LastLogin uint32
}

const accountTypeGameMaster = 4
const secondsInADay = 24 * 60 * 60
const sessionDuration = 24 * time.Hour
const sessionPersistenceTimeout = 3 * time.Second

var ErrAccountSessionStorageUnavailable = errors.New("account session persistence unavailable")

func (acc *Account) Authenticate(db *sql.DB) error {
	if db == nil {
		return serviceerrors.LoginService(
			serviceerrors.CodeDatabaseUnavailable,
			"DATABASE_UNAVAILABLE",
			errors.New("database connection is nil"),
		)
	}

	h := sha1.New()
	h.Write([]byte(acc.Password))

	p := h.Sum(nil)
	passwordHash := fmt.Sprintf("%x", p)

	statement := "SELECT id, type, premdays, lastday FROM accounts WHERE (email = ? OR name = ?) AND password = ?"

	err := db.QueryRow(statement, acc.Email, acc.Email, passwordHash).Scan(&acc.ID, &acc.Type, &acc.PremDays, &acc.LastDay)
	if err == nil {
		return nil
	}
	if !errors.Is(err, sql.ErrNoRows) {
		return err
	}

	// Senha nao casou: pode ser um token de login social (gauth). O client
	// manda o token no lugar da senha; no banco fica o sha256 dele, com
	// validade — tabela criada pelo servico gauth/ no proprio boot.
	return acc.authenticateGToken(db)
}

func (acc *Account) authenticateGToken(db *sql.DB) error {
	tokenHash := fmt.Sprintf("%x", sha256.Sum256([]byte(acc.Password)))

	statement := `SELECT accounts.id, accounts.type, accounts.premdays, accounts.lastday
		FROM accounts
		INNER JOIN account_gtokens ON account_gtokens.account_id = accounts.id
		WHERE (accounts.email = ? OR accounts.name = ?) AND account_gtokens.token = ? AND account_gtokens.expires > ?`

	err := db.QueryRow(statement, acc.Email, acc.Email, tokenHash, time.Now().Unix()).
		Scan(&acc.ID, &acc.Type, &acc.PremDays, &acc.LastDay)
	if err != nil {
		// Tabela ausente (gauth nunca subiu) conta como credencial invalida,
		// nao como banco quebrado.
		if isMissingTableError(err, "account_gtokens") {
			return sql.ErrNoRows
		}
		return err
	}

	return nil
}

func (acc *Account) GetGrpcSession(sessionKey string) *login_proto_messages.Session {
	return &login_proto_messages.Session{
		IsPremium:    acc.GetPremiumTime() > uint64(time.Now().Unix()),
		PremiumUntil: acc.GetPremiumTime(),
		SessionKey:   sessionKey,
		LastLogin:    acc.LastLogin,
	}
}

func (acc *Account) IsAdmin() bool {
	return acc != nil && acc.Type >= accountTypeGameMaster
}

func (acc *Account) CreateSession(ctx context.Context, db *sql.DB) (string, error) {
	if acc == nil {
		return "", serviceerrors.LoginService(
			serviceerrors.CodeSessionCreateFailed,
			"SESSION_CREATE_FAILED",
			errors.New("account is nil"),
		)
	}
	if db == nil {
		return "", serviceerrors.LoginService(
			serviceerrors.CodeDatabaseUnavailable,
			"DATABASE_UNAVAILABLE",
			errors.New("database connection is nil"),
		)
	}

	raw := make([]byte, 32)
	if _, err := rand.Read(raw); err != nil {
		return "", serviceerrors.LoginService(
			serviceerrors.CodeSessionCreateFailed,
			"SESSION_CREATE_FAILED",
			err,
		)
	}

	sessionKey := hex.EncodeToString(raw)
	hash := sha256.Sum256([]byte(sessionKey))
	expires := time.Now().Add(sessionDuration).Unix()

	if ctx == nil {
		ctx = context.Background()
	}

	writeCtx, cancel := context.WithTimeout(ctx, sessionPersistenceTimeout)
	defer cancel()

	if _, err := db.ExecContext(
		writeCtx,
		"INSERT INTO `account_sessions` (`id`, `account_id`, `expires`) VALUES (?, ?, ?)",
		fmt.Sprintf("%x", hash),
		acc.ID,
		expires,
	); err != nil {
		if isMissingAccountSessionsTable(err) {
			return "", serviceerrors.LoginService(
				serviceerrors.CodeSessionStorageUnavailable,
				"SESSION_STORAGE_UNAVAILABLE",
				fmt.Errorf("%w: %v", ErrAccountSessionStorageUnavailable, err),
			)
		}
		return "", serviceerrors.LoginService(
			serviceerrors.CodeSessionCreateFailed,
			"SESSION_CREATE_FAILED",
			err,
		)
	}

	return sessionKey, nil
}

// GetPremiumTime espelha o game server (Canary, account_repository_db.cpp):
// 'lastday' e' a ancora real do fim do premium; 'premdays' e' so o snapshot
// arredondado que o server regrava a cada save. Calcular daqui por premdays
// fazia a character list mostrar um dia a mais que a janela de skills.
// premdays fica como fallback para conta sem ancora (lastday = 0, ex. seeds
// ou premium concedido pelo site).
func (acc *Account) GetPremiumTime() uint64 {
	now := uint64(time.Now().Unix())
	if uint64(acc.LastDay) > now {
		return uint64(acc.LastDay)
	}
	if acc.LastDay == 0 && acc.PremDays > 0 {
		return now + uint64(acc.PremDays)*secondsInADay
	}
	return 0
}

func LoadAccount(email string, password string, DB *sql.DB) (*Account, error) {
	acc := Account{Email: email, Password: password}
	if err := acc.Authenticate(DB); err != nil {
		return nil, classifyAuthenticationError(err)
	}

	return &acc, nil
}

func classifyAuthenticationError(err error) error {
	if _, ok := serviceerrors.FromError(err); ok {
		return err
	}

	if errors.Is(err, sql.ErrNoRows) {
		return serviceerrors.InvalidCredentials()
	}

	if isDatabaseUnavailableError(err) {
		return serviceerrors.LoginService(
			serviceerrors.CodeDatabaseUnavailable,
			"DATABASE_UNAVAILABLE",
			err,
		)
	}

	return serviceerrors.LoginService(
		serviceerrors.CodeAccountDataUnavailable,
		"ACCOUNT_DATA_UNAVAILABLE",
		err,
	)
}

func isMissingAccountSessionsTable(err error) bool {
	return isMissingTableError(err, "account_sessions")
}

func isMissingTableError(err error, tableName string) bool {
	var mysqlErr *mysqlDriver.MySQLError
	if errors.As(err, &mysqlErr) {
		return mysqlErr.Number == 1146
	}

	lowered := strings.ToLower(err.Error())
	return strings.Contains(lowered, strings.ToLower(tableName)) && strings.Contains(lowered, "doesn't exist")
}

func isDatabaseUnavailableError(err error) bool {
	if errors.Is(err, driver.ErrBadConn) || errors.Is(err, context.DeadlineExceeded) {
		return true
	}

	var mysqlErr *mysqlDriver.MySQLError
	if errors.As(err, &mysqlErr) {
		switch mysqlErr.Number {
		case 1045, 1049, 2002, 2003, 2006, 2013:
			return true
		}
	}

	lowered := strings.ToLower(err.Error())
	return strings.Contains(lowered, "connection refused") ||
		strings.Contains(lowered, "can't connect") ||
		strings.Contains(lowered, "no such host")
}

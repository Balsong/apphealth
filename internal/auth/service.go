package auth

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"golang.org/x/crypto/bcrypt"
)

var (
	ErrEmailTaken    = errors.New("email already taken")
	ErrInvalidCreds  = errors.New("invalid email or password")
	ErrInvalidToken  = errors.New("invalid or expired refresh token")
)

type TokenPair struct {
	AccessToken  string `json:"access_token"`
	RefreshToken string `json:"refresh_token"`
}

type Service struct {
	db               *pgxpool.Pool
	jwtSecret        string
	jwtRefreshSecret string
}

func NewService(db *pgxpool.Pool, jwtSecret, jwtRefreshSecret string) *Service {
	return &Service{db: db, jwtSecret: jwtSecret, jwtRefreshSecret: jwtRefreshSecret}
}

func (s *Service) Register(ctx context.Context, email, password string) (*TokenPair, error) {
	hash, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
	if err != nil {
		return nil, fmt.Errorf("hash password: %w", err)
	}

	var userID string
	err = s.db.QueryRow(ctx,
		`INSERT INTO users (email, password_hash) VALUES ($1, $2) RETURNING id`,
		email, string(hash),
	).Scan(&userID)
	if err != nil {
		if isDuplicateKey(err) {
			return nil, ErrEmailTaken
		}
		return nil, fmt.Errorf("insert user: %w", err)
	}

	return s.issueTokens(ctx, userID)
}

func (s *Service) Login(ctx context.Context, email, password string) (*TokenPair, error) {
	var userID, passwordHash string
	err := s.db.QueryRow(ctx,
		`SELECT id, password_hash FROM users WHERE email = $1`,
		email,
	).Scan(&userID, &passwordHash)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrInvalidCreds
		}
		return nil, fmt.Errorf("query user: %w", err)
	}

	if err := bcrypt.CompareHashAndPassword([]byte(passwordHash), []byte(password)); err != nil {
		return nil, ErrInvalidCreds
	}

	return s.issueTokens(ctx, userID)
}

func (s *Service) Refresh(ctx context.Context, rawToken string) (*TokenPair, error) {
	hash := hashRefreshToken(rawToken)

	var userID string
	var expiresAt time.Time
	err := s.db.QueryRow(ctx,
		`SELECT user_id, expires_at FROM refresh_tokens WHERE token_hash = $1`,
		hash,
	).Scan(&userID, &expiresAt)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrInvalidToken
		}
		return nil, fmt.Errorf("query refresh token: %w", err)
	}
	if time.Now().After(expiresAt) {
		return nil, ErrInvalidToken
	}

	// Rotate: delete old token before issuing new.
	_, err = s.db.Exec(ctx, `DELETE FROM refresh_tokens WHERE token_hash = $1`, hash)
	if err != nil {
		return nil, fmt.Errorf("delete refresh token: %w", err)
	}

	return s.issueTokens(ctx, userID)
}

func (s *Service) ParseAccessToken(tokenStr string) (string, error) {
	return parseAccessToken(tokenStr, s.jwtSecret)
}

func (s *Service) issueTokens(ctx context.Context, userID string) (*TokenPair, error) {
	access, err := newAccessToken(userID, s.jwtSecret)
	if err != nil {
		return nil, err
	}

	raw, hash, exp, err := newRefreshToken()
	if err != nil {
		return nil, err
	}

	_, err = s.db.Exec(ctx,
		`INSERT INTO refresh_tokens (user_id, token_hash, expires_at) VALUES ($1, $2, $3)`,
		userID, hash, exp,
	)
	if err != nil {
		return nil, fmt.Errorf("store refresh token: %w", err)
	}

	return &TokenPair{AccessToken: access, RefreshToken: raw}, nil
}

func isDuplicateKey(err error) bool {
	return err != nil && (containsCode(err, "23505"))
}

func containsCode(err error, code string) bool {
	type pgErr interface{ SQLState() string }
	var pe pgErr
	if errors.As(err, &pe) {
		return pe.SQLState() == code
	}
	return false
}

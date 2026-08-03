package main

import (
	"context"
	"log/slog"
	"net/http"
	"os"
	"time"

	"apphealth/internal/auth"
	"apphealth/internal/config"
	"apphealth/internal/db"
	"apphealth/internal/exercise"
	"apphealth/internal/food"
	"apphealth/internal/goals"
	"apphealth/internal/middleware"
	"apphealth/internal/progress"
	"apphealth/internal/user"
	"apphealth/internal/workout"
)

func main() {
	log := slog.New(slog.NewJSONHandler(os.Stdout, nil))
	cfg := config.Load()

	ctx := context.Background()

	pool, err := db.NewPool(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Error("db connect failed", "error", err)
		os.Exit(1)
	}
	defer pool.Close()

	if err := db.RunMigrations(ctx, pool, log); err != nil {
		log.Error("migrations failed", "error", err)
		os.Exit(1)
	}

	authSvc := auth.NewService(pool, cfg.JWTSecret, cfg.JWTRefreshSecret)
	userSvc := user.NewService(pool)

	authMiddleware := middleware.Auth(authSvc)
	authLimiter := middleware.NewRateLimiter(30, time.Minute)

	mux := http.NewServeMux()

	mux.HandleFunc("GET /health", func(w http.ResponseWriter, _ *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"status":"ok"}`))
	})

	// Auth routes (rate-limited, no JWT required).
	authHandler := auth.NewHandler(authSvc)
	authMux := http.NewServeMux()
	authHandler.Register(authMux)
	mux.Handle("/auth/", authLimiter.Middleware(authMux))

	// Protected routes.
	protected := http.NewServeMux()
	user.NewHandler(userSvc).Register(protected)
	user.NewWeightHandler(pool).Register(protected)
	user.NewWaterHandler(pool).Register(protected)
	exercise.NewHandler(pool).Register(protected)
	workout.NewHandler(pool).Register(protected)
	food.NewHandler(pool).Register(protected)
	progress.NewHandler(pool).Register(protected)
	goals.NewHandler(pool).Register(protected)

	mux.Handle("/", authMiddleware(protected))

	srv := &http.Server{
		Addr:              ":" + cfg.Port,
		Handler:           mux,
		ReadHeaderTimeout: 10 * time.Second,
	}

	log.Info("server started", "addr", srv.Addr)
	if err := srv.ListenAndServe(); err != nil {
		log.Error("server error", "error", err)
		os.Exit(1)
	}
}

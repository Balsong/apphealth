package db

import (
	"context"
	"embed"
	"fmt"
	"io/fs"
	"log/slog"
	"sort"
	"strconv"
	"strings"

	"github.com/jackc/pgx/v5/pgxpool"
)

//go:embed migrations/*.sql
var migrationsFS embed.FS

// RunMigrations applies all *.up.sql files in order, skipping already-applied versions.
// Each migration runs in its own transaction together with a version record.
func RunMigrations(ctx context.Context, pool *pgxpool.Pool, log *slog.Logger) error {
	const createTable = `
		CREATE TABLE IF NOT EXISTS schema_migrations (
			version    BIGINT PRIMARY KEY,
			applied_at TIMESTAMPTZ NOT NULL DEFAULT now()
		)`
	if _, err := pool.Exec(ctx, createTable); err != nil {
		return fmt.Errorf("migrations: create table: %w", err)
	}

	sub, err := fs.Sub(migrationsFS, "migrations")
	if err != nil {
		return fmt.Errorf("migrations: sub fs: %w", err)
	}

	files, err := fs.Glob(sub, "*.up.sql")
	if err != nil {
		return fmt.Errorf("migrations: glob: %w", err)
	}
	sort.Strings(files)

	applied := 0
	for _, name := range files {
		version, err := parseVersion(name)
		if err != nil {
			return err
		}

		var exists bool
		if err := pool.QueryRow(ctx,
			`SELECT EXISTS(SELECT 1 FROM schema_migrations WHERE version = $1)`,
			version,
		).Scan(&exists); err != nil {
			return fmt.Errorf("migrations: check version %d: %w", version, err)
		}
		if exists {
			continue
		}

		sql, err := fs.ReadFile(sub, name)
		if err != nil {
			return fmt.Errorf("migrations: read %s: %w", name, err)
		}
		if err := applyMigration(ctx, pool, version, string(sql)); err != nil {
			return fmt.Errorf("migrations: apply %s: %w", name, err)
		}
		log.Info("migration applied", "file", name, "version", version)
		applied++
	}

	if applied == 0 {
		log.Info("migrations: no changes")
	}
	return nil
}

func applyMigration(ctx context.Context, pool *pgxpool.Pool, version int64, sql string) error {
	tx, err := pool.Begin(ctx)
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if _, err := tx.Exec(ctx, sql); err != nil {
		return err
	}
	if _, err := tx.Exec(ctx,
		`INSERT INTO schema_migrations (version) VALUES ($1)`, version,
	); err != nil {
		return err
	}
	return tx.Commit(ctx)
}

func parseVersion(filename string) (int64, error) {
	idx := strings.Index(filename, "_")
	if idx <= 0 {
		return 0, fmt.Errorf("migrations: cannot parse version from %q", filename)
	}
	v, err := strconv.ParseInt(filename[:idx], 10, 64)
	if err != nil {
		return 0, fmt.Errorf("migrations: invalid version in %q: %w", filename, err)
	}
	return v, nil
}

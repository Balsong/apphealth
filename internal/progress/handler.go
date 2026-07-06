package progress

import (
	"context"
	"fmt"
	"net/http"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"apphealth/internal/middleware"
	"apphealth/pkg/response"
)

type DataPoint struct {
	Date  string  `json:"date"`
	Value float64 `json:"value"`
}

type Handler struct {
	db *pgxpool.Pool
}

func NewHandler(db *pgxpool.Pool) *Handler {
	return &Handler{db: db}
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.HandleFunc("GET /progress", h.handleProgress)
}

// handleProgress returns aggregated data for charts.
// ?metric=calories_burned|calories_consumed|workouts_count
// ?range=7d|30d|90d|1y   (default 30d)
func (h *Handler) handleProgress(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	metric := r.URL.Query().Get("metric")
	rng := r.URL.Query().Get("range")

	if metric == "" {
		response.Error(w, http.StatusBadRequest, "metric is required")
		return
	}

	from := rangeFrom(rng)
	var points []DataPoint
	var err error

	switch metric {
	case "calories_burned":
		points, err = h.caloriesBurned(r.Context(), userID, from)
	case "calories_consumed":
		points, err = h.caloriesConsumed(r.Context(), userID, from)
	case "workouts_count":
		points, err = h.workoutsCount(r.Context(), userID, from)
	default:
		response.Error(w, http.StatusBadRequest, "metric must be calories_burned|calories_consumed|workouts_count")
		return
	}

	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	if points == nil {
		points = []DataPoint{}
	}
	response.WriteJSON(w, http.StatusOK, map[string]any{
		"metric": metric,
		"from":   from.Format("2006-01-02"),
		"data":   points,
	})
}

func (h *Handler) caloriesBurned(ctx context.Context, userID string, from time.Time) ([]DataPoint, error) {
	rows, err := h.db.Query(ctx, `
		SELECT date::text, COALESCE(SUM(calories_burned), 0)
		FROM workouts
		WHERE user_id = $1 AND date >= $2
		GROUP BY date ORDER BY date`,
		userID, from.Format("2006-01-02"),
	)
	if err != nil {
		return nil, fmt.Errorf("query calories_burned: %w", err)
	}
	defer rows.Close()
	return scanPoints(rows)
}

func (h *Handler) caloriesConsumed(ctx context.Context, userID string, from time.Time) ([]DataPoint, error) {
	rows, err := h.db.Query(ctx, `
		SELECT date::text, COALESCE(SUM(calories), 0)
		FROM food_entries
		WHERE user_id = $1 AND date >= $2
		GROUP BY date ORDER BY date`,
		userID, from.Format("2006-01-02"),
	)
	if err != nil {
		return nil, fmt.Errorf("query calories_consumed: %w", err)
	}
	defer rows.Close()
	return scanPoints(rows)
}

func (h *Handler) workoutsCount(ctx context.Context, userID string, from time.Time) ([]DataPoint, error) {
	rows, err := h.db.Query(ctx, `
		SELECT date::text, COUNT(*)::float
		FROM workouts
		WHERE user_id = $1 AND date >= $2
		GROUP BY date ORDER BY date`,
		userID, from.Format("2006-01-02"),
	)
	if err != nil {
		return nil, fmt.Errorf("query workouts_count: %w", err)
	}
	defer rows.Close()
	return scanPoints(rows)
}

func scanPoints(rows interface {
	Next() bool
	Scan(...any) error
	Err() error
}) ([]DataPoint, error) {
	var out []DataPoint
	for rows.Next() {
		var p DataPoint
		if err := rows.Scan(&p.Date, &p.Value); err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

func rangeFrom(rng string) time.Time {
	now := time.Now()
	switch rng {
	case "7d":
		return now.AddDate(0, 0, -7)
	case "90d":
		return now.AddDate(0, 0, -90)
	case "1y":
		return now.AddDate(-1, 0, 0)
	default: // 30d
		return now.AddDate(0, 0, -30)
	}
}

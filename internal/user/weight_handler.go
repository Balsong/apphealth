package user

import (
	"encoding/json"
	"net/http"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"apphealth/internal/middleware"
	"apphealth/pkg/response"
)

type WeightHandler struct{ db *pgxpool.Pool }

func NewWeightHandler(db *pgxpool.Pool) *WeightHandler { return &WeightHandler{db: db} }

func (h *WeightHandler) Register(mux *http.ServeMux) {
	mux.HandleFunc("POST /me/weight", h.handleLog)
	mux.HandleFunc("GET /me/weight", h.handleHistory)
}

type WeightEntry struct {
	ID         string    `json:"id"`
	WeightKg   float64   `json:"weight_kg"`
	RecordedAt string    `json:"recorded_at"`
	CreatedAt  time.Time `json:"created_at"`
}

func (h *WeightHandler) handleLog(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	var body struct {
		WeightKg   float64 `json:"weight_kg"`
		RecordedAt string  `json:"recorded_at"`
	}
	if err := json.NewDecoder(r.Body).Decode(&body); err != nil || body.WeightKg <= 0 {
		response.Error(w, http.StatusBadRequest, "weight_kg required")
		return
	}
	date := body.RecordedAt
	if date == "" {
		date = time.Now().Format("2006-01-02")
	}
	var e WeightEntry
	err := h.db.QueryRow(r.Context(), `
		INSERT INTO weight_history (user_id, weight_kg, recorded_at)
		VALUES ($1, $2, $3)
		ON CONFLICT (user_id, recorded_at) DO UPDATE SET weight_kg = EXCLUDED.weight_kg
		RETURNING id, weight_kg, recorded_at, created_at`,
		userID, body.WeightKg, date,
	).Scan(&e.ID, &e.WeightKg, &e.RecordedAt, &e.CreatedAt)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	// Also update users.weight_kg for current display
	h.db.Exec(r.Context(), `UPDATE users SET weight_kg=$1, updated_at=now() WHERE id=$2`, body.WeightKg, userID) //nolint:errcheck
	response.WriteJSON(w, http.StatusCreated, e)
}

func (h *WeightHandler) handleHistory(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	rows, err := h.db.Query(r.Context(), `
		SELECT id, weight_kg, recorded_at, created_at
		FROM weight_history
		WHERE user_id = $1
		ORDER BY recorded_at DESC
		LIMIT 90`,
		userID,
	)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	defer rows.Close()
	var entries []WeightEntry
	for rows.Next() {
		var e WeightEntry
		if err := rows.Scan(&e.ID, &e.WeightKg, &e.RecordedAt, &e.CreatedAt); err != nil {
			continue
		}
		entries = append(entries, e)
	}
	if entries == nil {
		entries = []WeightEntry{}
	}
	response.WriteJSON(w, http.StatusOK, map[string]any{"entries": entries})
}

package user

import (
	"encoding/json"
	"net/http"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"apphealth/internal/middleware"
	"apphealth/pkg/response"
)

type WaterHandler struct{ db *pgxpool.Pool }

func NewWaterHandler(db *pgxpool.Pool) *WaterHandler { return &WaterHandler{db: db} }

func (h *WaterHandler) Register(mux *http.ServeMux) {
	mux.HandleFunc("GET /water", h.handleGet)
	mux.HandleFunc("POST /water", h.handleSet)
}

func (h *WaterHandler) handleGet(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	date := r.URL.Query().Get("date")
	if date == "" {
		date = time.Now().Format("2006-01-02")
	}
	var glasses int
	h.db.QueryRow(r.Context(), //nolint:errcheck
		`SELECT glasses FROM water_log WHERE user_id=$1 AND date=$2`, userID, date,
	).Scan(&glasses)
	response.WriteJSON(w, http.StatusOK, map[string]any{"date": date, "glasses": glasses})
}

func (h *WaterHandler) handleSet(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	var body struct {
		Glasses int    `json:"glasses"`
		Date    string `json:"date"`
	}
	if err := json.NewDecoder(r.Body).Decode(&body); err != nil {
		response.Error(w, http.StatusBadRequest, "invalid JSON")
		return
	}
	date := body.Date
	if date == "" {
		date = time.Now().Format("2006-01-02")
	}
	if body.Glasses < 0 {
		body.Glasses = 0
	}
	_, err := h.db.Exec(r.Context(), `
		INSERT INTO water_log (user_id, date, glasses)
		VALUES ($1, $2, $3)
		ON CONFLICT (user_id, date) DO UPDATE SET glasses = EXCLUDED.glasses`,
		userID, date, body.Glasses,
	)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	response.WriteJSON(w, http.StatusOK, map[string]any{"date": date, "glasses": body.Glasses})
}

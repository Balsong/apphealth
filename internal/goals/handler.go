package goals

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"apphealth/internal/middleware"
	"apphealth/pkg/response"
)

type Goal struct {
	ID          string    `json:"id"`
	Type        string    `json:"type"`         // weight | calories | workouts_per_week
	TargetValue float64   `json:"target_value"`
	Deadline    *string   `json:"deadline,omitempty"` // YYYY-MM-DD
	CreatedAt   time.Time `json:"created_at"`
}

type CreateRequest struct {
	Type        string  `json:"type"`
	TargetValue float64 `json:"target_value"`
	Deadline    string  `json:"deadline"` // optional
}

type Handler struct {
	db *pgxpool.Pool
}

func NewHandler(db *pgxpool.Pool) *Handler { return &Handler{db: db} }

func (h *Handler) Register(mux *http.ServeMux) {
	mux.HandleFunc("GET /goals", h.handleList)
	mux.HandleFunc("POST /goals", h.handleCreate)
	mux.HandleFunc("DELETE /goals/{id}", h.handleDelete)
}

func (h *Handler) handleList(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	goals, err := listGoals(r.Context(), h.db, userID)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	response.WriteJSON(w, http.StatusOK, map[string]any{"goals": goals})
}

func (h *Handler) handleCreate(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())

	var req CreateRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		response.Error(w, http.StatusBadRequest, "invalid JSON")
		return
	}

	valid := map[string]bool{"weight": true, "calories": true, "workouts_per_week": true}
	if !valid[req.Type] {
		response.Error(w, http.StatusBadRequest, "type must be weight|calories|workouts_per_week")
		return
	}
	if req.TargetValue <= 0 {
		response.Error(w, http.StatusBadRequest, "target_value must be positive")
		return
	}

	goal, err := createGoal(r.Context(), h.db, userID, req)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	response.WriteJSON(w, http.StatusCreated, goal)
}

func (h *Handler) handleDelete(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	goalID := r.PathValue("id")

	tag, err := h.db.Exec(r.Context(),
		`DELETE FROM goals WHERE id = $1 AND user_id = $2`, goalID, userID)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	if tag.RowsAffected() == 0 {
		response.Error(w, http.StatusNotFound, "goal not found")
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func listGoals(ctx context.Context, db *pgxpool.Pool, userID string) ([]Goal, error) {
	rows, err := db.Query(ctx,
		`SELECT id, type, target_value, deadline, created_at
		 FROM goals WHERE user_id = $1 ORDER BY created_at DESC`,
		userID)
	if err != nil {
		return nil, fmt.Errorf("query goals: %w", err)
	}
	defer rows.Close()

	var out []Goal
	for rows.Next() {
		var g Goal
		if err := rows.Scan(&g.ID, &g.Type, &g.TargetValue, &g.Deadline, &g.CreatedAt); err != nil {
			return nil, fmt.Errorf("scan goal: %w", err)
		}
		out = append(out, g)
	}
	return out, rows.Err()
}

func createGoal(ctx context.Context, db *pgxpool.Pool, userID string, req CreateRequest) (*Goal, error) {
	g := &Goal{}
	var deadline *string
	if req.Deadline != "" {
		deadline = &req.Deadline
	}
	err := db.QueryRow(ctx, `
		INSERT INTO goals (user_id, type, target_value, deadline)
		VALUES ($1, $2, $3, $4)
		RETURNING id, type, target_value, deadline, created_at`,
		userID, req.Type, req.TargetValue, deadline,
	).Scan(&g.ID, &g.Type, &g.TargetValue, &g.Deadline, &g.CreatedAt)
	if err != nil {
		return nil, fmt.Errorf("insert goal: %w", err)
	}
	return g, nil
}

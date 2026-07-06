package exercise

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"

	"github.com/jackc/pgx/v5/pgxpool"

	"apphealth/pkg/response"
)

type Exercise struct {
	ID          string          `json:"id"`
	Name        string          `json:"name"`
	MET         float64         `json:"met"`
	JointRules  json.RawMessage `json:"joint_rules"`
	MuscleGroup string          `json:"muscle_group"`
}

type Handler struct {
	db *pgxpool.Pool
}

func NewHandler(db *pgxpool.Pool) *Handler {
	return &Handler{db: db}
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.HandleFunc("GET /exercises", h.handleList)
}

func (h *Handler) handleList(w http.ResponseWriter, r *http.Request) {
	exercises, err := listExercises(r.Context(), h.db)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	response.WriteJSON(w, http.StatusOK, exercises)
}

func listExercises(ctx context.Context, db *pgxpool.Pool) ([]Exercise, error) {
	rows, err := db.Query(ctx,
		`SELECT id, name, met, joint_rules, muscle_group FROM exercises ORDER BY name`,
	)
	if err != nil {
		return nil, fmt.Errorf("query exercises: %w", err)
	}
	defer rows.Close()

	var out []Exercise
	for rows.Next() {
		var e Exercise
		if err := rows.Scan(&e.ID, &e.Name, &e.MET, &e.JointRules, &e.MuscleGroup); err != nil {
			return nil, fmt.Errorf("scan exercise: %w", err)
		}
		out = append(out, e)
	}
	return out, rows.Err()
}

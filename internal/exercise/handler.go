package exercise

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"strings"

	"github.com/jackc/pgx/v5/pgxpool"

	"apphealth/pkg/response"
)

type Exercise struct {
	ID               string          `json:"id"`
	Name             string          `json:"name"`
	MET              float64         `json:"met"`
	JointRules       json.RawMessage `json:"joint_rules"`
	MuscleGroup      string          `json:"muscle_group"`
	BodyPart         string          `json:"body_part,omitempty"`
	Equipment        string          `json:"equipment,omitempty"`
	Target           string          `json:"target,omitempty"`
	SecondaryMuscles []string        `json:"secondary_muscles,omitempty"`
	InstructionsEn   string          `json:"instructions_en,omitempty"`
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
	q := strings.TrimSpace(r.URL.Query().Get("q"))
	bodyPart := strings.TrimSpace(r.URL.Query().Get("body_part"))

	exercises, err := listExercises(r.Context(), h.db, q, bodyPart)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	response.WriteJSON(w, http.StatusOK, map[string]any{"exercises": exercises})
}

func listExercises(ctx context.Context, db *pgxpool.Pool, q, bodyPart string) ([]Exercise, error) {
	query := `
		SELECT id, name, met, joint_rules, muscle_group,
		       COALESCE(body_part,''), COALESCE(equipment,''), COALESCE(target,''),
		       COALESCE(secondary_muscles, ARRAY[]::TEXT[]),
		       COALESCE(instructions_en,'')
		FROM exercises
		WHERE ($1 = '' OR name ILIKE '%' || $1 || '%'
		               OR muscle_group ILIKE '%' || $1 || '%'
		               OR target ILIKE '%' || $1 || '%')
		  AND ($2 = '' OR body_part = $2)
		ORDER BY name`

	rows, err := db.Query(ctx, query, q, bodyPart)
	if err != nil {
		return nil, fmt.Errorf("query exercises: %w", err)
	}
	defer rows.Close()

	var out []Exercise
	for rows.Next() {
		var e Exercise
		if err := rows.Scan(
			&e.ID, &e.Name, &e.MET, &e.JointRules, &e.MuscleGroup,
			&e.BodyPart, &e.Equipment, &e.Target,
			&e.SecondaryMuscles, &e.InstructionsEn,
		); err != nil {
			return nil, fmt.Errorf("scan exercise: %w", err)
		}
		out = append(out, e)
	}
	return out, rows.Err()
}

package workout

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"apphealth/internal/middleware"
	"apphealth/pkg/response"
)

type SetRequest struct {
	ExerciseID     string  `json:"exercise_id"`      // optional if workout has exercise_name
	Reps           int     `json:"reps"`
	Sets           int     `json:"sets"`
	DurationSec    int     `json:"duration_sec"`     // optional — aggregated to workout
	CaloriesBurned float64 `json:"calories_burned"`  // optional — aggregated to workout
	FormScore      float64 `json:"form_score"`
}

type CreateRequest struct {
	Date           string       `json:"date"`            // YYYY-MM-DD, optional
	ExerciseName   string       `json:"exercise_name"`   // looked up → exercise_id for all sets
	DurationSec    int          `json:"duration_sec"`    // optional, summed from sets if zero
	CaloriesBurned float64      `json:"calories_burned"` // optional, summed from sets if zero
	Sets           []SetRequest `json:"sets"`
}

type WorkoutSet struct {
	ID           string    `json:"id"`
	ExerciseName string    `json:"exercise_name,omitempty"`
	ExerciseID   string    `json:"exercise_id"`
	Reps         int       `json:"reps"`
	Sets         int       `json:"sets"`
	FormScore    *float64  `json:"form_score,omitempty"`
	CreatedAt    time.Time `json:"created_at"`
}

type Workout struct {
	ID             string       `json:"id"`
	Date           string       `json:"date"`
	DurationSec    int          `json:"duration_sec"`
	CaloriesBurned float64      `json:"calories_burned"`
	Sets           []WorkoutSet `json:"sets,omitempty"`
	CreatedAt      time.Time    `json:"created_at"`
}

type Handler struct {
	db *pgxpool.Pool
}

func NewHandler(db *pgxpool.Pool) *Handler { return &Handler{db: db} }

func (h *Handler) Register(mux *http.ServeMux) {
	mux.HandleFunc("POST /workouts", h.handleCreate)
	mux.HandleFunc("GET /workouts", h.handleList)
	mux.HandleFunc("DELETE /workouts/{id}", h.handleDelete)
	mux.HandleFunc("GET /workouts/prs", h.handlePRs)
}

func (h *Handler) handleDelete(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	id := r.PathValue("id")
	tag, err := h.db.Exec(r.Context(),
		`DELETE FROM workouts WHERE id=$1 AND user_id=$2`, id, userID)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	if tag.RowsAffected() == 0 {
		response.Error(w, http.StatusNotFound, "not found")
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (h *Handler) handlePRs(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	rows, err := h.db.Query(r.Context(), `
		SELECT e.name, MAX(ws.reps) AS max_reps, MAX(ws.form_score) AS best_form
		FROM workout_sets ws
		JOIN workouts wk ON wk.id = ws.workout_id
		JOIN exercises e ON e.id = ws.exercise_id
		WHERE wk.user_id = $1
		GROUP BY e.name`, userID)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	defer rows.Close()
	type PR struct {
		Exercise string   `json:"exercise"`
		MaxReps  int      `json:"max_reps"`
		BestForm *float64 `json:"best_form"`
	}
	var prs []PR
	for rows.Next() {
		var p PR
		if err := rows.Scan(&p.Exercise, &p.MaxReps, &p.BestForm); err != nil {
			continue
		}
		prs = append(prs, p)
	}
	if prs == nil {
		prs = []PR{}
	}
	response.WriteJSON(w, http.StatusOK, map[string]any{"prs": prs})
}

func (h *Handler) handleCreate(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())

	var req CreateRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		response.Error(w, http.StatusBadRequest, "invalid JSON")
		return
	}

	workout, err := createWorkout(r.Context(), h.db, userID, req)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	response.WriteJSON(w, http.StatusCreated, workout)
}

func (h *Handler) handleList(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	from := r.URL.Query().Get("from")
	to := r.URL.Query().Get("to")

	workouts, err := listWorkouts(r.Context(), h.db, userID, from, to)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	response.WriteJSON(w, http.StatusOK, workouts)
}

func createWorkout(ctx context.Context, pool *pgxpool.Pool, userID string, req CreateRequest) (*Workout, error) {
	date := req.Date
	if date == "" {
		date = time.Now().Format("2006-01-02")
	}

	// Resolve exercise name → UUID if provided.
	var resolvedExerciseID string
	if req.ExerciseName != "" {
		err := pool.QueryRow(ctx,
			`SELECT id FROM exercises WHERE name = $1`, req.ExerciseName,
		).Scan(&resolvedExerciseID)
		if err != nil && err != pgx.ErrNoRows {
			return nil, fmt.Errorf("resolve exercise: %w", err)
		}
	}

	// Aggregate duration + calories from sets when not provided at workout level.
	totalDur := req.DurationSec
	totalCal := req.CaloriesBurned
	if totalDur == 0 || totalCal == 0 {
		for _, s := range req.Sets {
			if totalDur == 0 {
				totalDur += s.DurationSec
			}
			if totalCal == 0 {
				totalCal += s.CaloriesBurned
			}
		}
	}
	if totalDur <= 0 {
		totalDur = 1 // minimum to pass NOT NULL / positive check
	}

	tx, err := pool.Begin(ctx)
	if err != nil {
		return nil, fmt.Errorf("begin tx: %w", err)
	}
	defer tx.Rollback(ctx) //nolint:errcheck

	var workoutID string
	err = tx.QueryRow(ctx, `
		INSERT INTO workouts (user_id, date, duration_sec, calories_burned)
		VALUES ($1, $2, $3, $4) RETURNING id`,
		userID, date, totalDur, totalCal,
	).Scan(&workoutID)
	if err != nil {
		return nil, fmt.Errorf("insert workout: %w", err)
	}

	var insertedSets []WorkoutSet
	for _, s := range req.Sets {
		exID := s.ExerciseID
		if exID == "" {
			exID = resolvedExerciseID
		}
		if exID == "" {
			continue // skip sets with no exercise reference
		}
		if s.Sets <= 0 {
			s.Sets = 1
		}

		var setID string
		var createdAt time.Time
		err = tx.QueryRow(ctx, `
			INSERT INTO workout_sets (workout_id, exercise_id, reps, sets, form_score)
			VALUES ($1, $2, $3, $4, NULLIF($5, 0)) RETURNING id, created_at`,
			workoutID, exID, s.Reps, s.Sets, s.FormScore,
		).Scan(&setID, &createdAt)
		if err != nil {
			return nil, fmt.Errorf("insert workout_set: %w", err)
		}
		ws := WorkoutSet{ID: setID, ExerciseID: exID, ExerciseName: req.ExerciseName, Reps: s.Reps, Sets: s.Sets, CreatedAt: createdAt}
		if s.FormScore != 0 {
			ws.FormScore = &s.FormScore
		}
		insertedSets = append(insertedSets, ws)
	}

	if err := tx.Commit(ctx); err != nil {
		return nil, fmt.Errorf("commit tx: %w", err)
	}

	return &Workout{
		ID:             workoutID,
		Date:           date,
		DurationSec:    totalDur,
		CaloriesBurned: totalCal,
		Sets:           insertedSets,
	}, nil
}

func listWorkouts(ctx context.Context, pool *pgxpool.Pool, userID, from, to string) ([]Workout, error) {
	query := `
		SELECT w.id, w.date, w.duration_sec, w.calories_burned, w.created_at,
		       ws.id, ws.exercise_id, COALESCE(e.name,''), ws.reps, ws.sets, ws.form_score, ws.created_at
		FROM workouts w
		LEFT JOIN workout_sets ws ON ws.workout_id = w.id
		LEFT JOIN exercises e ON e.id = ws.exercise_id
		WHERE w.user_id = $1`
	args := []any{userID}

	if from != "" {
		args = append(args, from)
		query += fmt.Sprintf(" AND w.date >= $%d", len(args))
	}
	if to != "" {
		args = append(args, to)
		query += fmt.Sprintf(" AND w.date <= $%d", len(args))
	}
	query += " ORDER BY w.date DESC, w.created_at DESC, ws.created_at"

	rows, err := pool.Query(ctx, query, args...)
	if err != nil {
		return nil, fmt.Errorf("query workouts: %w", err)
	}
	defer rows.Close()

	index := map[string]*Workout{}
	var order []string

	for rows.Next() {
		var (
			wID, wDate    string
			wDur          int
			wCal          float64
			wCreatedAt    time.Time
			wsID          *string
			wsExID        *string
			wsExName      *string
			wsReps        *int
			wsSets        *int
			wsForm        *float64
			wsCreatedAt   *time.Time
		)
		if err := rows.Scan(
			&wID, &wDate, &wDur, &wCal, &wCreatedAt,
			&wsID, &wsExID, &wsExName, &wsReps, &wsSets, &wsForm, &wsCreatedAt,
		); err != nil && err != pgx.ErrNoRows {
			return nil, fmt.Errorf("scan workout row: %w", err)
		}

		w, exists := index[wID]
		if !exists {
			w = &Workout{
				ID:             wID,
				Date:           wDate,
				DurationSec:    wDur,
				CaloriesBurned: wCal,
				CreatedAt:      wCreatedAt,
			}
			index[wID] = w
			order = append(order, wID)
		}

		if wsID != nil {
			ws := WorkoutSet{
				ID:           *wsID,
				ExerciseID:   *wsExID,
				ExerciseName: *wsExName,
				Reps:         *wsReps,
				Sets:         *wsSets,
				FormScore:    wsForm,
				CreatedAt:    *wsCreatedAt,
			}
			w.Sets = append(w.Sets, ws)
		}
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}

	out := make([]Workout, 0, len(order))
	for _, id := range order {
		out = append(out, *index[id])
	}
	return out, nil
}

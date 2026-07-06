package user

import (
	"context"
	"fmt"

	"github.com/jackc/pgx/v5/pgxpool"
)

type Service struct {
	db *pgxpool.Pool
}

func NewService(db *pgxpool.Pool) *Service {
	return &Service{db: db}
}

func (s *Service) GetByID(ctx context.Context, userID string) (*User, error) {
	u := &User{}
	err := s.db.QueryRow(ctx, `
		SELECT id, email, sex, age, weight_kg, height_cm,
		       activity_level, goal, daily_calorie_target, created_at
		FROM users WHERE id = $1`,
		userID,
	).Scan(
		&u.ID, &u.Email, &u.Sex, &u.Age, &u.WeightKg, &u.HeightCm,
		&u.ActivityLevel, &u.Goal, &u.DailyCalorieTarget, &u.CreatedAt,
	)
	if err != nil {
		return nil, fmt.Errorf("get user: %w", err)
	}
	s.enrichCalcs(u)
	return u, nil
}

func (s *Service) Update(ctx context.Context, userID string, req UpdateRequest) (*User, error) {
	_, err := s.db.Exec(ctx, `
		UPDATE users SET
			sex            = COALESCE($2, sex),
			age            = COALESCE($3, age),
			weight_kg      = COALESCE($4, weight_kg),
			height_cm      = COALESCE($5, height_cm),
			activity_level = COALESCE($6, activity_level),
			goal           = COALESCE($7, goal),
			updated_at     = now()
		WHERE id = $1`,
		userID,
		req.Sex, req.Age, req.WeightKg, req.HeightCm,
		req.ActivityLevel, req.Goal,
	)
	if err != nil {
		return nil, fmt.Errorf("update user: %w", err)
	}

	u, err := s.GetByID(ctx, userID)
	if err != nil {
		return nil, err
	}

	// Recalculate and persist daily calorie target if we have enough data.
	if u.TDEE != nil {
		target := calcTarget(int(*u.TDEE), u.Goal)
		_, _ = s.db.Exec(ctx,
			`UPDATE users SET daily_calorie_target = $2 WHERE id = $1`,
			userID, target,
		)
		u.DailyCalorieTarget = &target
	}
	return u, nil
}

func (s *Service) enrichCalcs(u *User) {
	if u.Sex == nil || u.Age == nil || u.WeightKg == nil || u.HeightCm == nil {
		return
	}
	bmr := CalcBMR(*u.Sex, *u.WeightKg, *u.HeightCm, *u.Age)
	tdee := CalcTDEE(bmr, u.ActivityLevel)
	u.BMR = &bmr
	u.TDEE = &tdee
}

func calcTarget(tdee int, goal string) int {
	switch goal {
	case "lose":
		return tdee - 500
	case "gain":
		return tdee + 300
	default:
		return tdee
	}
}

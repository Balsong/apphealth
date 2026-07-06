CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Users ------------------------------------------------------------------
CREATE TABLE users (
    id               UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    email            TEXT        NOT NULL UNIQUE,
    password_hash    TEXT        NOT NULL,
    sex              TEXT,                          -- male | female
    age              INT,
    weight_kg        NUMERIC(5,2),
    height_cm        NUMERIC(5,1),
    activity_level   TEXT        NOT NULL DEFAULT 'moderate',
        -- sedentary | light | moderate | active | very_active
    goal             TEXT        NOT NULL DEFAULT 'maintain',
        -- lose | gain | maintain
    daily_calorie_target INT,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Refresh tokens ---------------------------------------------------------
CREATE TABLE refresh_tokens (
    id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash  TEXT        NOT NULL UNIQUE,
    expires_at  TIMESTAMPTZ NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_refresh_tokens_user_id ON refresh_tokens(user_id);

-- Exercises --------------------------------------------------------------
CREATE TABLE exercises (
    id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    name         TEXT        NOT NULL UNIQUE,
    met          NUMERIC(4,2) NOT NULL,
    joint_rules  JSONB       NOT NULL DEFAULT '{}',
        -- {"knee": {"min": 70, "max": 170}, "hip": {"min": 45, "max": 160}}
    muscle_group TEXT        NOT NULL
);

-- Workouts ---------------------------------------------------------------
CREATE TABLE workouts (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id         UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    date            DATE        NOT NULL DEFAULT CURRENT_DATE,
    duration_sec    INT         NOT NULL DEFAULT 0,
    calories_burned NUMERIC(7,2) NOT NULL DEFAULT 0,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_workouts_user_date ON workouts(user_id, date DESC);

-- Workout sets -----------------------------------------------------------
CREATE TABLE workout_sets (
    id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    workout_id  UUID        NOT NULL REFERENCES workouts(id) ON DELETE CASCADE,
    exercise_id UUID        NOT NULL REFERENCES exercises(id),
    reps        INT         NOT NULL DEFAULT 0,
    sets        INT         NOT NULL DEFAULT 1,
    form_score  NUMERIC(4,1),    -- 0–100
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Food entries -----------------------------------------------------------
CREATE TABLE food_entries (
    id         UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    date       DATE        NOT NULL DEFAULT CURRENT_DATE,
    meal       TEXT        NOT NULL, -- breakfast | lunch | dinner | snack
    food_name  TEXT        NOT NULL,
    grams      NUMERIC(7,2) NOT NULL,
    calories   NUMERIC(7,2) NOT NULL,
    protein_g  NUMERIC(6,2),
    fat_g      NUMERIC(6,2),
    carbs_g    NUMERIC(6,2),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_food_entries_user_date ON food_entries(user_id, date DESC);

-- Goals ------------------------------------------------------------------
CREATE TABLE goals (
    id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    type         TEXT        NOT NULL, -- weight | calories | workouts_per_week
    target_value NUMERIC(10,2) NOT NULL,
    deadline     DATE,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Seed exercises ---------------------------------------------------------
INSERT INTO exercises (name, met, muscle_group, joint_rules) VALUES
(
    'squats', 5.0, 'legs',
    '{"knee":{"min":70,"max":170},"hip":{"min":45,"max":160},"ankle":{"min":70,"max":110}}'
),
(
    'push_ups', 3.8, 'chest',
    '{"elbow":{"min":60,"max":170},"shoulder":{"min":30,"max":90},"hip":{"min":160,"max":185}}'
),
(
    'lunges', 4.0, 'legs',
    '{"knee_front":{"min":70,"max":100},"knee_back":{"min":60,"max":100},"hip":{"min":60,"max":170}}'
),
(
    'plank', 3.5, 'core',
    '{"hip":{"min":160,"max":185},"shoulder":{"min":75,"max":105},"elbow":{"min":85,"max":95}}'
),
(
    'burpees', 8.0, 'full_body',
    '{"knee":{"min":70,"max":170},"hip":{"min":45,"max":185},"elbow":{"min":60,"max":170}}'
),
(
    'arm_raises', 3.0, 'shoulders',
    '{"shoulder":{"min":0,"max":180},"elbow":{"min":160,"max":185}}'
);

CREATE TABLE weight_history (
    id         UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    weight_kg  NUMERIC(5,2) NOT NULL,
    recorded_at DATE        NOT NULL DEFAULT CURRENT_DATE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE(user_id, recorded_at)
);

CREATE INDEX idx_weight_history_user ON weight_history(user_id, recorded_at DESC);

CREATE TABLE water_log (
    id         UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    date       DATE        NOT NULL DEFAULT CURRENT_DATE,
    glasses    INT         NOT NULL DEFAULT 0,
    UNIQUE(user_id, date)
);

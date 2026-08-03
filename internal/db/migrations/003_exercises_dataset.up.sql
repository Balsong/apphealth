ALTER TABLE exercises
  ADD COLUMN IF NOT EXISTS body_part       TEXT,
  ADD COLUMN IF NOT EXISTS equipment       TEXT,
  ADD COLUMN IF NOT EXISTS target          TEXT,
  ADD COLUMN IF NOT EXISTS secondary_muscles TEXT[] DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS instructions_en TEXT,
  ADD COLUMN IF NOT EXISTS image_path      TEXT;

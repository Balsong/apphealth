# appHealth — Backend API

Go + PostgreSQL backend for the fitness app with exercise detection and calorie tracking.

## Stack

- Go 1.25 + stdlib `net/http`
- PostgreSQL 16 + `pgx/v5`
- JWT auth (access 15min / refresh 7d)
- Embedded SQL migrations (no external tools)
- Docker + docker-compose

## Quick start

```bash
# 1. Copy and fill in secrets
cp .env.example .env

# 2. Start (Postgres + API)
docker compose up --build

# 3. API is available at http://localhost:8080
curl http://localhost:8080/health
```

## Local development (without Docker)

```bash
# Postgres must be running locally
export $(cat .env | xargs)
go run ./cmd/api
```

## API endpoints

### Auth (no JWT required)
| Method | Path | Description |
|--------|------|-------------|
| POST | `/auth/register` | Register `{email, password}` → `{access_token, refresh_token}` |
| POST | `/auth/login` | Login `{email, password}` → `{access_token, refresh_token}` |
| POST | `/auth/refresh` | Refresh `{refresh_token}` → new token pair |

### Profile (JWT required: `Authorization: Bearer <token>`)
| Method | Path | Description |
|--------|------|-------------|
| GET | `/me` | Get profile with BMR/TDEE |
| PUT | `/me` | Update `{sex, age, weight_kg, height_cm, activity_level, goal}` |

### Exercises
| Method | Path | Description |
|--------|------|-------------|
| GET | `/exercises` | List all exercises with `joint_rules` |

### Workouts
| Method | Path | Description |
|--------|------|-------------|
| POST | `/workouts` | Save workout + sets in one transaction |
| GET | `/workouts?from=YYYY-MM-DD&to=YYYY-MM-DD` | List workouts with sets |

### Food diary
| Method | Path | Description |
|--------|------|-------------|
| POST | `/food` | Add food entry `{date, meal, food_name, grams, calories, ...}` |
| GET | `/food?date=YYYY-MM-DD` | Get daily food diary |
| GET | `/foods/search?q=chicken` | Search via Open Food Facts |

### Progress (charts)
| Method | Path | Description |
|--------|------|-------------|
| GET | `/progress?metric=calories_burned&range=30d` | Aggregated data points |

`metric`: `calories_burned` \| `calories_consumed` \| `workouts_count`  
`range`: `7d` \| `30d` \| `90d` \| `1y`

## Data sent from mobile app to server

Only numeric metrics — **no video leaves the device**:

```json
{
  "duration_sec": 1200,
  "calories_burned": 145.5,
  "sets": [
    { "exercise_id": "...", "reps": 15, "sets": 3, "form_score": 87.5 }
  ]
}
```

## Project structure

```
appHealth/
├── cmd/api/            — entry point
├── internal/
│   ├── auth/           — JWT, bcrypt, register/login/refresh
│   ├── config/         — env vars
│   ├── db/             — pgx pool + embedded SQL migrations
│   │   └── migrations/ — *.up.sql / *.down.sql
│   ├── exercise/       — GET /exercises
│   ├── food/           — food diary + Open Food Facts proxy
│   ├── middleware/     — JWT auth guard, rate limiter
│   ├── progress/       — chart aggregation
│   ├── user/           — profile + BMR/TDEE
│   └── workout/        — workout + sets CRUD
└── pkg/response/       — WriteJSON / Error helpers
```

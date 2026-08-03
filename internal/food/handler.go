package food

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"apphealth/internal/middleware"
	"apphealth/pkg/response"
)

type FoodEntry struct {
	ID        string    `json:"id"`
	Date      string    `json:"date"`
	Meal      string    `json:"meal"`
	FoodName  string    `json:"food_name"`
	Grams     float64   `json:"grams"`
	Calories  float64   `json:"calories"`
	ProteinG  *float64  `json:"protein_g,omitempty"`
	FatG      *float64  `json:"fat_g,omitempty"`
	CarbsG    *float64  `json:"carbs_g,omitempty"`
	CreatedAt time.Time `json:"created_at"`
}

type CreateRequest struct {
	Date     string  `json:"date"`
	Meal     string  `json:"meal"`
	FoodName string  `json:"food_name"`
	Grams    float64 `json:"grams"`
	Calories float64 `json:"calories"`
	ProteinG float64 `json:"protein_g"`
	FatG     float64 `json:"fat_g"`
	CarbsG   float64 `json:"carbs_g"`
}

type FoodProduct struct {
	Name     string  `json:"name"`
	Calories float64 `json:"calories_per_100g"`
	ProteinG float64 `json:"protein_g_per_100g"`
	FatG     float64 `json:"fat_g_per_100g"`
	CarbsG   float64 `json:"carbs_g_per_100g"`
}

type Handler struct {
	db         *pgxpool.Pool
	httpClient *http.Client
}

func NewHandler(db *pgxpool.Pool) *Handler {
	return &Handler{
		db:         db,
		httpClient: &http.Client{Timeout: 10 * time.Second},
	}
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.HandleFunc("POST /food", h.handleCreate)
	mux.HandleFunc("GET /food", h.handleList)
	mux.HandleFunc("DELETE /food/{id}", h.handleDelete)
	mux.HandleFunc("GET /foods/search", h.handleSearch)
	mux.HandleFunc("GET /foods/barcode/{code}", h.handleBarcode)
}

func (h *Handler) handleDelete(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	id := r.PathValue("id")
	tag, err := h.db.Exec(r.Context(),
		`DELETE FROM food_entries WHERE id=$1 AND user_id=$2`, id, userID)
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

func (h *Handler) handleBarcode(w http.ResponseWriter, r *http.Request) {
	code := r.PathValue("code")
	apiURL := "https://world.openfoodfacts.org/api/v0/product/" + url.PathEscape(code) + ".json"
	req, err := http.NewRequestWithContext(r.Context(), http.MethodGet, apiURL, nil)
	if err != nil {
		response.Error(w, http.StatusBadGateway, "barcode lookup failed")
		return
	}
	req.Header.Set("User-Agent", "AppHealth/1.0")
	resp, err := h.httpClient.Do(req)
	if err != nil {
		response.Error(w, http.StatusBadGateway, "barcode lookup failed")
		return
	}
	defer resp.Body.Close()
	body, _ := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	var raw struct {
		Status  int `json:"status"`
		Product struct {
			ProductName string `json:"product_name"`
			Nutriments  struct {
				EnergyKcal100g float64 `json:"energy-kcal_100g"`
				Proteins100g   float64 `json:"proteins_100g"`
				Fat100g        float64 `json:"fat_100g"`
				Carbs100g      float64 `json:"carbohydrates_100g"`
			} `json:"nutriments"`
		} `json:"product"`
	}
	if err := json.Unmarshal(body, &raw); err != nil || raw.Status == 0 {
		response.Error(w, http.StatusNotFound, "product not found")
		return
	}
	response.WriteJSON(w, http.StatusOK, FoodProduct{
		Name:     raw.Product.ProductName,
		Calories: raw.Product.Nutriments.EnergyKcal100g,
		ProteinG: raw.Product.Nutriments.Proteins100g,
		FatG:     raw.Product.Nutriments.Fat100g,
		CarbsG:   raw.Product.Nutriments.Carbs100g,
	})
}

func (h *Handler) handleCreate(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())

	var req CreateRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		response.Error(w, http.StatusBadRequest, "invalid JSON")
		return
	}
	if req.FoodName == "" || req.Grams <= 0 || req.Calories < 0 {
		response.Error(w, http.StatusBadRequest, "food_name, grams and calories required")
		return
	}
	if req.Date == "" {
		req.Date = time.Now().Format("2006-01-02")
	}
	validMeals := map[string]bool{"breakfast": true, "lunch": true, "dinner": true, "snack": true}
	if !validMeals[req.Meal] {
		response.Error(w, http.StatusBadRequest, "meal must be breakfast|lunch|dinner|snack")
		return
	}

	entry, err := createFoodEntry(r.Context(), h.db, userID, req)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	response.WriteJSON(w, http.StatusCreated, entry)
}

func (h *Handler) handleList(w http.ResponseWriter, r *http.Request) {
	userID := middleware.UserIDFromCtx(r.Context())
	date := r.URL.Query().Get("date")
	if date == "" {
		date = time.Now().Format("2006-01-02")
	}

	entries, err := listFoodEntries(r.Context(), h.db, userID, date)
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal error")
		return
	}
	response.WriteJSON(w, http.StatusOK, entries)
}

func (h *Handler) handleSearch(w http.ResponseWriter, r *http.Request) {
	q := r.URL.Query().Get("q")
	if q == "" {
		response.Error(w, http.StatusBadRequest, "q is required")
		return
	}

	products, err := h.searchOpenFoodFacts(r.Context(), q)
	if err != nil {
		response.Error(w, http.StatusBadGateway, "food search unavailable")
		return
	}
	response.WriteJSON(w, http.StatusOK, products)
}

// searchOpenFoodFacts proxies to Open Food Facts search API.
func (h *Handler) searchOpenFoodFacts(ctx context.Context, query string) ([]FoodProduct, error) {
	apiURL := "https://world.openfoodfacts.org/cgi/search.pl?" + url.Values{
		"search_terms":   {query},
		"search_simple":  {"1"},
		"action":         {"process"},
		"json":           {"1"},
		"page_size":      {"20"},
		"fields":         {"product_name,nutriments"},
	}.Encode()

	req, err := http.NewRequestWithContext(ctx, http.MethodGet, apiURL, nil)
	if err != nil {
		return nil, err
	}
	req.Header.Set("User-Agent", "AppHealth/1.0")

	resp, err := h.httpClient.Do(req)
	if err != nil {
		return nil, fmt.Errorf("open food facts request: %w", err)
	}
	defer resp.Body.Close()

	body, err := io.ReadAll(io.LimitReader(resp.Body, 2<<20)) // 2 MB limit
	if err != nil {
		return nil, err
	}

	var raw struct {
		Products []struct {
			ProductName string `json:"product_name"`
			Nutriments  struct {
				EnergyKcal100g float64 `json:"energy-kcal_100g"`
				Proteins100g   float64 `json:"proteins_100g"`
				Fat100g        float64 `json:"fat_100g"`
				Carbs100g      float64 `json:"carbohydrates_100g"`
			} `json:"nutriments"`
		} `json:"products"`
	}
	if err := json.Unmarshal(body, &raw); err != nil {
		return nil, fmt.Errorf("parse open food facts: %w", err)
	}

	out := make([]FoodProduct, 0, len(raw.Products))
	for _, p := range raw.Products {
		if p.ProductName == "" {
			continue
		}
		out = append(out, FoodProduct{
			Name:     p.ProductName,
			Calories: p.Nutriments.EnergyKcal100g,
			ProteinG: p.Nutriments.Proteins100g,
			FatG:     p.Nutriments.Fat100g,
			CarbsG:   p.Nutriments.Carbs100g,
		})
	}
	return out, nil
}

func createFoodEntry(ctx context.Context, db *pgxpool.Pool, userID string, req CreateRequest) (*FoodEntry, error) {
	entry := &FoodEntry{}
	err := db.QueryRow(ctx, `
		INSERT INTO food_entries (user_id, date, meal, food_name, grams, calories, protein_g, fat_g, carbs_g)
		VALUES ($1, $2, $3, $4, $5, $6, NULLIF($7,0), NULLIF($8,0), NULLIF($9,0))
		RETURNING id, date, meal, food_name, grams, calories, protein_g, fat_g, carbs_g, created_at`,
		userID, req.Date, req.Meal, req.FoodName, req.Grams, req.Calories,
		req.ProteinG, req.FatG, req.CarbsG,
	).Scan(
		&entry.ID, &entry.Date, &entry.Meal, &entry.FoodName,
		&entry.Grams, &entry.Calories, &entry.ProteinG, &entry.FatG, &entry.CarbsG,
		&entry.CreatedAt,
	)
	if err != nil {
		return nil, fmt.Errorf("insert food entry: %w", err)
	}
	return entry, nil
}

func listFoodEntries(ctx context.Context, db *pgxpool.Pool, userID, date string) ([]FoodEntry, error) {
	rows, err := db.Query(ctx, `
		SELECT id, date, meal, food_name, grams, calories, protein_g, fat_g, carbs_g, created_at
		FROM food_entries
		WHERE user_id = $1 AND date = $2
		ORDER BY created_at`,
		userID, date,
	)
	if err != nil {
		return nil, fmt.Errorf("query food entries: %w", err)
	}
	defer rows.Close()

	var out []FoodEntry
	for rows.Next() {
		var e FoodEntry
		if err := rows.Scan(
			&e.ID, &e.Date, &e.Meal, &e.FoodName,
			&e.Grams, &e.Calories, &e.ProteinG, &e.FatG, &e.CarbsG,
			&e.CreatedAt,
		); err != nil {
			return nil, fmt.Errorf("scan food entry: %w", err)
		}
		out = append(out, e)
	}
	return out, rows.Err()
}

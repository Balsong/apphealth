package user

import "time"

type User struct {
	ID                 string    `json:"id"`
	Email              string    `json:"email"`
	Sex                *string   `json:"sex,omitempty"`
	Age                *int      `json:"age,omitempty"`
	WeightKg           *float64  `json:"weight_kg,omitempty"`
	HeightCm           *float64  `json:"height_cm,omitempty"`
	ActivityLevel      string    `json:"activity_level"`
	Goal               string    `json:"goal"`
	DailyCalorieTarget *int      `json:"daily_calorie_target,omitempty"`
	BMR                *float64  `json:"bmr,omitempty"`
	TDEE               *float64  `json:"tdee,omitempty"`
	CreatedAt          time.Time `json:"created_at"`
}

type UpdateRequest struct {
	Sex           *string  `json:"sex"`
	Age           *int     `json:"age"`
	WeightKg      *float64 `json:"weight_kg"`
	HeightCm      *float64 `json:"height_cm"`
	ActivityLevel *string  `json:"activity_level"`
	Goal          *string  `json:"goal"`
}

// activityMultipliers maps activity_level → TDEE factor (Harris-Benedict PAL).
var activityMultipliers = map[string]float64{
	"sedentary":  1.2,
	"light":      1.375,
	"moderate":   1.55,
	"active":     1.725,
	"very_active": 1.9,
}

// CalcBMR returns Mifflin-St Jeor BMR.
// sex: "male" | "female"
func CalcBMR(sex string, weightKg, heightCm float64, age int) float64 {
	// BMR = 10×weight + 6.25×height − 5×age + s
	bmr := 10*weightKg + 6.25*heightCm - 5*float64(age)
	if sex == "male" {
		bmr += 5
	} else {
		bmr -= 161
	}
	return bmr
}

func CalcTDEE(bmr float64, activityLevel string) float64 {
	mul, ok := activityMultipliers[activityLevel]
	if !ok {
		mul = 1.55
	}
	return bmr * mul
}

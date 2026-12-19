package main

import (
	"net/http"

	"github.com/gin-gonic/gin"
)

// registerAIRoutes exposes only the verified offline evaluation metadata.
// Forecast endpoints remain unavailable until models are retrained and
// validated against RAS operational data and an authenticated data adapter exists.
func registerAIRoutes(api *gin.RouterGroup) {
	api.GET("/ai/model-evaluation", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{
			"overall_status": "experimental",
			"models": []gin.H{
				{
					"model_name": "Sales Forecasting",
					"status": "experimental",
					"is_experimental": true,
					"mae": 111.2705,
					"rmse": 130.804,
					"r2": -0.5384,
					"dataset_source": "Public Sushi Data Analytics sample dataset",
					"notes": "Negative holdout R2. Not approved for operational recommendations.",
				},
				{
					"model_name": "Ingredient Demand",
					"status": "experimental",
					"is_experimental": true,
					"mae": 3.1952,
					"rmse": 3.9589,
					"r2": -0.0067,
					"dataset_source": "Public Sushi Data Analytics sample dataset",
					"notes": "Near-zero negative holdout R2. Not approved for operational recommendations.",
				},
				{
					"model_name": "Inventory Waste",
					"status": "experimental",
					"is_experimental": true,
					"mae": 0.3893,
					"rmse": 0.4875,
					"r2": -0.0418,
					"dataset_source": "Public Sushi Data Analytics sample dataset",
					"notes": "Negative holdout R2. Not approved for operational recommendations.",
				},
				{
					"model_name": "Staffing Anomaly Detection",
					"status": "experimental",
					"is_experimental": true,
					"dataset_source": "Public Sushi Data Analytics sample dataset",
					"notes": "Isolation Forest; supervised regression metrics are not applicable.",
				},
			},
		})
	})
}

// @title           Reports API
// @version         1.0
// @description     Reports and Audit API.
// @host            localhost:9009
// @BasePath        /api/v1
package main

import (
	"log"
	"net"
	"net/http"
	"net/url"
	"os"

	_ "github.com/NorthstarEngineering/RAS-Backend/services/reports-api/docs"
	swaggerFiles "github.com/swaggo/files"
	ginSwagger "github.com/swaggo/gin-swagger"

	"github.com/NorthstarEngineering/RAS-Backend/services/reports-api/internal/authn"
	"github.com/NorthstarEngineering/RAS-Backend/services/reports-api/internal/reports"
	"github.com/gin-gonic/gin"
	"github.com/jmoiron/sqlx"
	_ "github.com/lib/pq"
)

func getEnv(key, fallback string) string {
	if value, exists := os.LookupEnv(key); exists {
		return value
	}
	return fallback
}

func main() {
	jwtSecret := []byte(os.Getenv("JWT_SECRET"))
	if len(jwtSecret) < 32 {
		log.Fatal("JWT_SECRET must be set and at least 32 bytes long")
	}
	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		dbHost := getEnv("DB_HOST", "localhost")
		dbPort := getEnv("DB_PORT", "5432")
		dbName := getEnv("DB_NAME", "restaurant_db")
		dbUser := getEnv("DB_USER", "reports_app")
		dbPass := getEnv("DB_PASSWORD", "TestPassword123")
		sslMode := getEnv("DB_SSLMODE", "disable")
		dbURL = (&url.URL{
			Scheme:   "postgres",
			User:     url.UserPassword(dbUser, dbPass),
			Host:     net.JoinHostPort(dbHost, dbPort),
			Path:     dbName,
			RawQuery: url.Values{"sslmode": []string{sslMode}}.Encode(),
		}).String()
	}

	db, err := sqlx.Connect("postgres", dbURL)
	if err != nil {
		log.Fatalf("failed to connect to database: %v", err)
	}
	defer db.Close()
	log.Println("✅ Connected to PostgreSQL")

	repo := reports.NewRepository(db)
	svc := reports.NewService(repo)
	handler := reports.NewHandler(svc)

	gin.SetMode(gin.ReleaseMode)
	router := gin.New()
	router.Use(gin.Logger(), gin.Recovery())

	router.GET("/health", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"status": "ok", "service": "reports-api"})
	})

	router.GET("/swagger/*any", ginSwagger.WrapHandler(swaggerFiles.Handler))

	api := router.Group("/api/v1")
	api.Use(authn.Middleware(jwtSecret))
	handler.RegisterRoutes(api)
	registerAIRoutes(api)
	registerAIPredictionRoutes(api, db)

	port := getEnv("PORT", "9009")
	log.Printf("🚀 Reports API listening on :%s", port)
	if err := router.Run(":" + port); err != nil {
		log.Fatalf("server error: %v", err)
	}
}

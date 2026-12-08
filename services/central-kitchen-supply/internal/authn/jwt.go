package authn

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"net/http"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

const issuer = "restaurant-backend"

type Claims struct {
	UserID   uuid.UUID
	Role     string
	BranchID string
}

type jwtHeader struct {
	Algorithm string `json:"alg"`
}

type jwtClaims struct {
	Subject            string `json:"sub"`
	Role               string `json:"role"`
	BranchID           string `json:"branch_id"`
	MustChangePassword bool   `json:"mcp"`
	ExpiresAt          int64  `json:"exp"`
	NotBefore          int64  `json:"nbf"`
	Issuer             string `json:"iss"`
}

// Verify accepts only Auth-issued HS256 access tokens usable by application APIs.
func Verify(raw string, secret []byte, now time.Time) (Claims, error) {
	parts := strings.Split(raw, ".")
	if len(parts) != 3 || len(secret) < 32 {
		return Claims{}, errors.New("invalid token")
	}
	headerBytes, err := base64.RawURLEncoding.DecodeString(parts[0])
	if err != nil {
		return Claims{}, errors.New("invalid token")
	}
	var header jwtHeader
	if json.Unmarshal(headerBytes, &header) != nil || header.Algorithm != "HS256" {
		return Claims{}, errors.New("invalid token")
	}
	mac := hmac.New(sha256.New, secret)
	_, _ = mac.Write([]byte(parts[0] + "." + parts[1]))
	signature, err := base64.RawURLEncoding.DecodeString(parts[2])
	if err != nil || !hmac.Equal(signature, mac.Sum(nil)) {
		return Claims{}, errors.New("invalid token")
	}
	payload, err := base64.RawURLEncoding.DecodeString(parts[1])
	if err != nil {
		return Claims{}, errors.New("invalid token")
	}
	var claims jwtClaims
	if json.Unmarshal(payload, &claims) != nil || claims.Issuer != issuer || claims.ExpiresAt == 0 || now.Unix() >= claims.ExpiresAt || (claims.NotBefore != 0 && now.Unix() < claims.NotBefore) || claims.MustChangePassword {
		return Claims{}, errors.New("invalid token")
	}
	userID, err := uuid.Parse(claims.Subject)
	if err != nil || userID == uuid.Nil {
		return Claims{}, errors.New("invalid token")
	}
	role := strings.ToUpper(strings.TrimSpace(claims.Role))
	if role == "BM" {
		role = "BRANCH_MANAGER"
	}
	switch role {
	case "CEO":
		if claims.BranchID != "" {
			return Claims{}, errors.New("invalid token")
		}
	case "BRANCH_MANAGER":
		branchID, err := uuid.Parse(claims.BranchID)
		if err != nil || branchID == uuid.Nil {
			return Claims{}, errors.New("invalid token")
		}
	case "SUPPLY_MANAGER":
		if claims.BranchID != "" {
			return Claims{}, errors.New("invalid token")
		}
	default:
		return Claims{}, errors.New("invalid token")
	}
	return Claims{UserID: userID, Role: role, BranchID: claims.BranchID}, nil
}

// Middleware populates only authenticated actor context; caller identity headers are ignored.
func Middleware(secret []byte) gin.HandlerFunc {
	return func(c *gin.Context) {
		scheme, token, ok := strings.Cut(c.GetHeader("Authorization"), " ")
		if !ok || !strings.EqualFold(scheme, "Bearer") || strings.TrimSpace(token) == "" {
			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": gin.H{"code": "UNAUTHORIZED", "message": "authentication required"}})
			return
		}
		claims, err := Verify(strings.TrimSpace(token), secret, time.Now())
		if err != nil {
			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": gin.H{"code": "UNAUTHORIZED", "message": "invalid or expired token"}})
			return
		}
		c.Set("user_id", claims.UserID.String())
		c.Set("user_role", claims.Role)
		c.Set("branch_id", claims.BranchID)
		c.Next()
	}
}

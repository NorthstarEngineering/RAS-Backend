package inventory

import (
	"bytes"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
)

func TestIdentityRequiresBearerTokenAndIgnoresIdentityHeaders(t *testing.T) {
	gin.SetMode(gin.TestMode)
	secret := []byte("inventory-test-secret-at-least-32-characters")
	h := &Handler{jwtSecret: secret, log: slog.New(slog.NewTextHandler(&bytes.Buffer{}, nil))}
	router := gin.New()
	router.GET("/protected", h.identity(), func(c *gin.Context) {
		actor := actorFrom(c)
		c.JSON(http.StatusOK, gin.H{"user_id": actor.UserID.String(), "role": actor.Role, "branch_id": actor.BranchID.String()})
	})

	unauthorized := httptest.NewRequest(http.MethodGet, "/protected", nil)
	unauthorized.Header.Set("X-User-ID", "7a389c0e-a48a-4cf6-beca-5f1aad9d5298")
	unauthorized.Header.Set("X-User-Role", "CEO")
	unauthorized.Header.Set("X-Branch-ID", "9d811e8d-0257-4afc-bac6-2f454dd70bd8")
	unauthorizedResponse := httptest.NewRecorder()
	router.ServeHTTP(unauthorizedResponse, unauthorized)
	if unauthorizedResponse.Code != http.StatusUnauthorized {
		t.Fatalf("unsigned identity headers returned HTTP %d, want 401", unauthorizedResponse.Code)
	}

	token := inventoryTestToken(t, secret, map[string]any{
		"sub": "7a389c0e-a48a-4cf6-beca-5f1aad9d5298", "role": "CEO", "iss": "restaurant-backend",
		"exp": time.Now().Add(time.Minute).Unix(),
	})
	authorized := httptest.NewRequest(http.MethodGet, "/protected", nil)
	authorized.Header.Set("Authorization", "Bearer "+token)
	authorized.Header.Set("X-User-ID", "00000000-0000-0000-0000-000000000001")
	authorized.Header.Set("X-User-Role", "BRANCH_MANAGER")
	authorizedResponse := httptest.NewRecorder()
	router.ServeHTTP(authorizedResponse, authorized)
	if authorizedResponse.Code != http.StatusOK {
		t.Fatalf("valid Bearer token returned HTTP %d, body %s", authorizedResponse.Code, authorizedResponse.Body.String())
	}
	if got := authorizedResponse.Body.String(); !bytes.Contains([]byte(got), []byte(`"role":"CEO"`)) || !bytes.Contains([]byte(got), []byte(`"user_id":"7a389c0e-a48a-4cf6-beca-5f1aad9d5298"`)) {
		t.Fatalf("identity headers overrode token claims: %s", got)
	}
}

func inventoryTestToken(t *testing.T, secret []byte, claims map[string]any) string {
	t.Helper()
	header, _ := json.Marshal(map[string]string{"alg": "HS256", "typ": "JWT"})
	payload, err := json.Marshal(claims)
	if err != nil {
		t.Fatal(err)
	}
	unsigned := base64.RawURLEncoding.EncodeToString(header) + "." + base64.RawURLEncoding.EncodeToString(payload)
	mac := hmac.New(sha256.New, secret)
	_, _ = mac.Write([]byte(unsigned))
	return unsigned + "." + base64.RawURLEncoding.EncodeToString(mac.Sum(nil))
}

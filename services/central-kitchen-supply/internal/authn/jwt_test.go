package authn

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
)

const testSecret = "central-kitchen-test-secret-with-at-least-32-bytes"

func TestMiddlewareUsesVerifiedTokenClaims(t *testing.T) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.GET("/protected", Middleware([]byte(testSecret)), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"user_id": c.GetString("user_id"), "user_role": c.GetString("user_role"), "branch_id": c.GetString("branch_id")})
	})

	unsigned := httptest.NewRequest(http.MethodGet, "/protected", nil)
	unsigned.Header.Set("X-User-ID", "7a389c0e-a48a-4cf6-beca-5f1aad9d5298")
	unsigned.Header.Set("X-User-Role", "CEO")
	unsignedResponse := httptest.NewRecorder()
	router.ServeHTTP(unsignedResponse, unsigned)
	if unsignedResponse.Code != http.StatusUnauthorized {
		t.Fatalf("unsigned headers returned HTTP %d, want 401", unsignedResponse.Code)
	}

	token := signToken(t, jwtClaims{
		Subject: "7a389c0e-a48a-4cf6-beca-5f1aad9d5298", Role: "CEO",
		ExpiresAt: time.Now().Add(time.Minute).Unix(), Issuer: issuer,
	})
	request := httptest.NewRequest(http.MethodGet, "/protected", nil)
	request.Header.Set("Authorization", "Bearer "+token)
	request.Header.Set("X-User-ID", "00000000-0000-0000-0000-000000000001")
	request.Header.Set("X-User-Role", "BRANCH_MANAGER")
	response := httptest.NewRecorder()
	router.ServeHTTP(response, request)
	if response.Code != http.StatusOK {
		t.Fatalf("valid token returned HTTP %d: %s", response.Code, response.Body.String())
	}
	if got := response.Body.String(); got == "" || !containsAll(got, `"user_role":"CEO"`, `"user_id":"7a389c0e-a48a-4cf6-beca-5f1aad9d5298"`) {
		t.Fatalf("caller headers overrode JWT claims: %s", got)
	}
}

func TestVerifyRejectsExpiredAndMustChangePasswordTokens(t *testing.T) {
	base := jwtClaims{Subject: "7a389c0e-a48a-4cf6-beca-5f1aad9d5298", Role: "CEO", Issuer: issuer}
	tests := []struct {
		name   string
		claims jwtClaims
	}{
		{name: "expired", claims: jwtClaims{Subject: base.Subject, Role: base.Role, Issuer: issuer, ExpiresAt: time.Now().Add(-time.Minute).Unix()}},
		{name: "must change password", claims: jwtClaims{Subject: base.Subject, Role: base.Role, Issuer: issuer, ExpiresAt: time.Now().Add(time.Minute).Unix(), MustChangePassword: true}},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			if _, err := Verify(signToken(t, tc.claims), []byte(testSecret), time.Now()); err == nil {
				t.Fatal("Verify unexpectedly accepted token")
			}
		})
	}
}

func signToken(t *testing.T, claims jwtClaims) string {
	t.Helper()
	header, err := json.Marshal(jwtHeader{Algorithm: "HS256"})
	if err != nil {
		t.Fatal(err)
	}
	payload, err := json.Marshal(claims)
	if err != nil {
		t.Fatal(err)
	}
	unsigned := base64.RawURLEncoding.EncodeToString(header) + "." + base64.RawURLEncoding.EncodeToString(payload)
	mac := hmac.New(sha256.New, []byte(testSecret))
	_, _ = mac.Write([]byte(unsigned))
	return unsigned + "." + base64.RawURLEncoding.EncodeToString(mac.Sum(nil))
}

func containsAll(value string, parts ...string) bool {
	for _, part := range parts {
		if !strings.Contains(value, part) {
			return false
		}
	}
	return true
}

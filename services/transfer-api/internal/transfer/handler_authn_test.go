package transfer

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

func TestIdentityMiddlewareUsesAuthenticatedContext(t *testing.T) {
	gin.SetMode(gin.TestMode)
	wantUserID := uuid.New()
	wantBranchID := uuid.New()
	router := gin.New()
	router.Use(func(c *gin.Context) {
		c.Set("user_id", wantUserID.String())
		c.Set("user_role", RoleBranchManager)
		c.Set("branch_id", wantBranchID.String())
		c.Next()
	})
	router.GET("/identity", IdentityMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, identityFrom(c))
	})

	req := httptest.NewRequest(http.MethodGet, "/identity", nil)
	req.Header.Set("X-User-ID", uuid.NewString())
	req.Header.Set("X-User-Role", RoleCEO)
	req.Header.Set("X-Branch-ID", uuid.NewString())
	res := httptest.NewRecorder()
	router.ServeHTTP(res, req)
	if res.Code != http.StatusOK {
		t.Fatalf("status = %d, want %d; body=%s", res.Code, http.StatusOK, res.Body.String())
	}
	identity := identityFromResponse(t, res)
	if identity.UserID != wantUserID || identity.Role != RoleBranchManager || identity.BranchID != wantBranchID {
		t.Fatalf("identity = %+v; want authenticated user=%s role=%s branch=%s", identity, wantUserID, RoleBranchManager, wantBranchID)
	}
}

func identityFromResponse(t *testing.T, response *httptest.ResponseRecorder) Identity {
	t.Helper()
	var identity Identity
	if err := json.Unmarshal(response.Body.Bytes(), &identity); err != nil {
		t.Fatalf("decode identity response: %v", err)
	}
	return identity
}

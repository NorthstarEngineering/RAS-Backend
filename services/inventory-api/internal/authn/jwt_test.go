package authn

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"strings"
	"testing"
	"time"
)

const testSecret = "local-test-secret-that-is-at-least-32-bytes-long"

func TestVerifyAcceptsAuthAccessClaims(t *testing.T) {
	now := time.Unix(1_800_000_000, 0)
	token := signToken(t, testSecret, tokenHeader{Algorithm: "HS256"}, tokenClaims{
		Subject: "7a389c0e-a48a-4cf6-beca-5f1aad9d5298", Role: "BRANCH_MANAGER",
		BranchID: "9d811e8d-0257-4afc-bac6-2f454dd70bd8", ExpiresAt: now.Add(time.Minute).Unix(), Issuer: issuer,
	})
	claims, err := Verify(token, []byte(testSecret), now)
	if err != nil {
		t.Fatalf("Verify() error = %v", err)
	}
	if claims.UserID.String() != "7a389c0e-a48a-4cf6-beca-5f1aad9d5298" || claims.Role != "BRANCH_MANAGER" || claims.BranchID != "9d811e8d-0257-4afc-bac6-2f454dd70bd8" {
		t.Fatalf("Verify() claims = %+v", claims)
	}
}

func TestVerifyRejectsInvalidAccessClaims(t *testing.T) {
	now := time.Unix(1_800_000_000, 0)
	base := tokenClaims{Subject: "7a389c0e-a48a-4cf6-beca-5f1aad9d5298", Role: "CEO", ExpiresAt: now.Add(time.Minute).Unix(), Issuer: issuer}
	tests := []struct {
		name         string
		secret       string
		verifySecret string
		header       tokenHeader
		claims       tokenClaims
	}{
		{name: "wrong signature secret", secret: "different-secret-that-is-also-over-32-bytes", header: tokenHeader{Algorithm: "HS256"}, claims: base},
		{name: "algorithm confusion", secret: testSecret, header: tokenHeader{Algorithm: "none"}, claims: base},
		{name: "expired", secret: testSecret, header: tokenHeader{Algorithm: "HS256"}, claims: expiredClaims(base, now)},
		{name: "future nbf", secret: testSecret, header: tokenHeader{Algorithm: "HS256"}, claims: futureClaims(base, now)},
		{name: "wrong issuer", secret: testSecret, header: tokenHeader{Algorithm: "HS256"}, claims: issuerClaims(base, "other")},
		{name: "must change password", secret: testSecret, header: tokenHeader{Algorithm: "HS256"}, claims: mcpClaims(base)},
		{name: "malformed subject", secret: testSecret, header: tokenHeader{Algorithm: "HS256"}, claims: subjectClaims(base, "not-a-uuid")},
		{name: "branch manager without branch", secret: testSecret, header: tokenHeader{Algorithm: "HS256"}, claims: roleClaims(base, "BRANCH_MANAGER")},
		{name: "unsupported role", secret: testSecret, header: tokenHeader{Algorithm: "HS256"}, claims: roleClaims(base, "SUPPLY_MANAGER")},
		{name: "short secret", secret: testSecret, verifySecret: "short", header: tokenHeader{Algorithm: "HS256"}, claims: base},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			token := signToken(t, tc.secret, tc.header, tc.claims)
			verifySecret := tc.verifySecret
			if verifySecret == "" {
				verifySecret = testSecret
			}
			if _, err := Verify(token, []byte(verifySecret), now); err == nil {
				t.Fatal("Verify() unexpectedly accepted token")
			}
		})
	}
}

func expiredClaims(c tokenClaims, now time.Time) tokenClaims { c.ExpiresAt = now.Unix(); return c }
func futureClaims(c tokenClaims, now time.Time) tokenClaims {
	c.NotBefore = now.Add(time.Minute).Unix()
	return c
}
func issuerClaims(c tokenClaims, issuer string) tokenClaims   { c.Issuer = issuer; return c }
func mcpClaims(c tokenClaims) tokenClaims                     { c.MustChangePassword = true; return c }
func subjectClaims(c tokenClaims, subject string) tokenClaims { c.Subject = subject; return c }
func roleClaims(c tokenClaims, role string) tokenClaims       { c.Role = role; return c }

func signToken(t *testing.T, secret string, header tokenHeader, claims tokenClaims) string {
	t.Helper()
	headerBytes, err := json.Marshal(header)
	if err != nil {
		t.Fatal(err)
	}
	payloadBytes, err := json.Marshal(claims)
	if err != nil {
		t.Fatal(err)
	}
	unsigned := base64.RawURLEncoding.EncodeToString(headerBytes) + "." + base64.RawURLEncoding.EncodeToString(payloadBytes)
	mac := hmac.New(sha256.New, []byte(secret))
	_, _ = mac.Write([]byte(unsigned))
	return unsigned + "." + base64.RawURLEncoding.EncodeToString(mac.Sum(nil))
}

func TestVerifyDoesNotAcceptMalformedCompactTokens(t *testing.T) {
	for _, token := range []string{"", "a.b", strings.Repeat("x", 100), "a.b.c.d"} {
		if _, err := Verify(token, []byte(testSecret), time.Now()); err == nil {
			t.Fatalf("Verify(%q) unexpectedly succeeded", token)
		}
	}
}

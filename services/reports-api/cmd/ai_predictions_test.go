package main

import (
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
)

func TestAIHorizonValidation(t *testing.T) {
	gin.SetMode(gin.TestMode)
	for _, tc := range []struct{ query string; want int; ok bool }{
		{"",7,true},{"?horizon_days=1",1,true},{"?horizon_days=30",30,true},
		{"?horizon_days=0",0,false},{"?horizon_days=31",0,false},{"?horizon_days=nope",0,false},
	} {
		c,_:=gin.CreateTestContext(httptest.NewRecorder())
		c.Request=httptest.NewRequest("GET","/api/v1/ai/sales-forecast"+tc.query,nil)
		got,ok:=aiHorizon(c)
		if got!=tc.want||ok!=tc.ok {t.Errorf("query %q: got (%d,%v), want (%d,%v)",tc.query,got,ok,tc.want,tc.ok)}
	}
}

func TestMedianAI(t *testing.T) {
	if got:=medianAI([]float64{8,10,6});got!=8 {t.Fatalf("median = %v, want 8",got)}
	if got:=medianAI([]float64{2,4,6,8});got!=5 {t.Fatalf("median = %v, want 5",got)}
	if got:=medianAI(nil);got!=0 {t.Fatalf("empty median = %v, want 0",got)}
}

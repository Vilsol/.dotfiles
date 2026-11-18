package main

import (
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
)

func TestFetchUsageShapes(t *testing.T) {
	cases := []struct {
		name, body                       string
		fiveUtil, fiveReset, sevenUtil string
	}{
		{
			name:      "with five_hour",
			body:      `{"five_hour":{"utilization":42.0,"resets_at":"2026-01-01T05:00:00+00:00"},"seven_day":{"utilization":25.0,"resets_at":"2026-01-02T00:00:00+00:00"}}`,
			fiveUtil:  "42.0",
			fiveReset: "2026-01-01T05:00:00+00:00",
			sevenUtil: "25.0",
		},
		{
			name:      "five_hour null",
			body:      `{"five_hour":null,"seven_day":{"utilization":25.0,"resets_at":"2026-01-02T00:00:00+00:00"},"limits":[]}`,
			sevenUtil: "25.0",
		},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
				w.Write([]byte(c.body))
			}))
			defer srv.Close()
			defer func(old string) { usageURL = old }(usageURL)
			usageURL = srv.URL

			dir := t.TempDir()
			creds := filepath.Join(dir, ".credentials.json")
			if err := os.WriteFile(creds, []byte(`{"claudeAiOauth":{"accessToken":"x"}}`), 0o600); err != nil {
				t.Fatal(err)
			}
			u := fetchUsage(creds, filepath.Join(dir, "usage-cache.json"))
			if u.auth != "ok" || u.fiveUtil != c.fiveUtil || u.fiveReset != c.fiveReset || u.sevenUtil != c.sevenUtil {
				t.Errorf("got auth=%q five=%q/%q seven=%q, want ok five=%q/%q seven=%q",
					u.auth, u.fiveUtil, u.fiveReset, u.sevenUtil, c.fiveUtil, c.fiveReset, c.sevenUtil)
			}
		})
	}
}

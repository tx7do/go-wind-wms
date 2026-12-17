package logging

import (
	"strings"
	"testing"
)

func TestSanitizeAuditRequestBody_MasksSensitiveKeys(t *testing.T) {
	in := []byte(`{"username":"admin","password":"p@ss","profile":{"apiKey":"k","nickname":"n"},"items":[{"token":"t"}]}`)
	out := sanitizeAuditRequestBody(in)

	for _, leaked := range []string{"p@ss", `"k"`, `"t"`} {
		if strings.Contains(out, leaked) {
			t.Fatalf("敏感值 %s 未遮蔽: %s", leaked, out)
		}
	}
	for _, kept := range []string{"admin", "nickname", `"n"`} {
		if !strings.Contains(out, kept) {
			t.Fatalf("非敏感值 %s 被误删: %s", kept, out)
		}
	}
	if strings.Count(out, redactedMarker) != 3 {
		t.Fatalf("应遮蔽 3 处，实际: %s", out)
	}
}

func TestSanitizeAuditRequestBody_TruncatesLongBody(t *testing.T) {
	body := []byte(strings.Repeat("a", maxAuditBodySnapshot+100))
	out := sanitizeAuditRequestBody(body)
	if len(out) > maxAuditBodySnapshot+64 {
		t.Fatalf("超长体未截断，长度 %d", len(out))
	}
	if !strings.HasSuffix(out, "...[truncated]") {
		t.Fatal("截断应补标记")
	}
}

func TestSanitizeAuditRequestBody_Empty(t *testing.T) {
	if got := sanitizeAuditRequestBody(nil); got != "" {
		t.Fatalf("空体应返回空串，实际 %q", got)
	}
}

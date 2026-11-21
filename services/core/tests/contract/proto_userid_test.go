// Package contract holds tests that guard sealed cross-service contracts.
package contract

import (
	"bytes"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"runtime"
	"sort"
	"strings"
	"testing"

	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/descriptorpb"
)

// aiProtoPrefix selects the files the rule applies to inside the compiled image.
// The image also contains imported files such as google/protobuf/timestamp.proto.
const aiProtoPrefix = "smartfinance/ai/"

// forbiddenField matches field names that identify a user or a device (FR-045).
// The AI service is user-agnostic: quotas and attribution stay in core.
var forbiddenField = regexp.MustCompile(`(?i)user_?id|phone|device_?id|msisdn`)

// forbiddenFields returns one entry per field under aiProtoPrefix whose name
// matches forbiddenField, as "file: Message.Nested.field", sorted. It also
// returns how many files under the prefix it looked at.
func forbiddenFields(set *descriptorpb.FileDescriptorSet) (found []string, files int) {
	for _, f := range set.GetFile() {
		if !strings.HasPrefix(f.GetName(), aiProtoPrefix) {
			continue
		}
		files++
		for _, m := range f.GetMessageType() {
			found = append(found, scanMessage(f.GetName(), m.GetName(), m)...)
		}
	}
	sort.Strings(found)
	return found, files
}

func scanMessage(file, path string, m *descriptorpb.DescriptorProto) []string {
	var found []string
	for _, fld := range m.GetField() {
		if forbiddenField.MatchString(fld.GetName()) {
			found = append(found, fmt.Sprintf("%s: %s.%s", file, path, fld.GetName()))
		}
	}
	for _, nested := range m.GetNestedType() {
		found = append(found, scanMessage(file, path+"."+nested.GetName(), nested)...)
	}
	return found
}

func field(name string) *descriptorpb.FieldDescriptorProto {
	return &descriptorpb.FieldDescriptorProto{Name: proto.String(name)}
}

func TestForbiddenFieldsMatcher(t *testing.T) {
	t.Parallel()

	rejected := []string{"user_id", "userId", "UserID", "owner_user_id", "phone", "phone_number", "device_id", "deviceId", "msisdn", "MSISDN"}
	for _, name := range rejected {
		if !forbiddenField.MatchString(name) {
			t.Errorf("%q should be rejected", name)
		}
	}

	allowed := []string{"request_id", "item_id", "merchant_text", "message", "amount_bucket", "contributor_hmac", "bank_id", "service_version"}
	for _, name := range allowed {
		if forbiddenField.MatchString(name) {
			t.Errorf("%q should be allowed", name)
		}
	}
}

func TestForbiddenFieldsWalksNestedMessagesAndFiltersFiles(t *testing.T) {
	t.Parallel()

	set := &descriptorpb.FileDescriptorSet{
		File: []*descriptorpb.FileDescriptorProto{
			{
				Name: proto.String("smartfinance/ai/v1/clean.proto"),
				MessageType: []*descriptorpb.DescriptorProto{
					{Name: proto.String("Item"), Field: []*descriptorpb.FieldDescriptorProto{field("item_id"), field("merchant_text")}},
				},
			},
			{
				Name: proto.String("smartfinance/ai/v1/leaky.proto"),
				MessageType: []*descriptorpb.DescriptorProto{
					{
						Name:  proto.String("Outer"),
						Field: []*descriptorpb.FieldDescriptorProto{field("user_id")},
						NestedType: []*descriptorpb.DescriptorProto{
							{Name: proto.String("Inner"), Field: []*descriptorpb.FieldDescriptorProto{field("phone_number"), field("note")}},
						},
					},
				},
			},
			{
				// Outside the AI packages: must be ignored even though it matches.
				Name: proto.String("other/v1/other.proto"),
				MessageType: []*descriptorpb.DescriptorProto{
					{Name: proto.String("Other"), Field: []*descriptorpb.FieldDescriptorProto{field("user_id")}},
				},
			},
		},
	}

	found, files := forbiddenFields(set)
	want := []string{
		"smartfinance/ai/v1/leaky.proto: Outer.Inner.phone_number",
		"smartfinance/ai/v1/leaky.proto: Outer.user_id",
	}
	if files != 2 {
		t.Errorf("files scanned = %d, want 2", files)
	}
	if strings.Join(found, "\n") != strings.Join(want, "\n") {
		t.Errorf("found %q, want %q", found, want)
	}
}

// protoDir returns the repository's proto/ directory, found relative to this file.
func protoDir(t *testing.T) string {
	t.Helper()
	_, thisFile, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("cannot locate the test file")
	}
	// services/core/tests/contract -> repository root
	return filepath.Join(filepath.Dir(thisFile), "..", "..", "..", "..", "proto")
}

// TestAIProtosCarryNoUserIdentifiers compiles proto/ with buf and fails if any
// message under smartfinance/ai/ has a field naming a user, phone or device.
func TestAIProtosCarryNoUserIdentifiers(t *testing.T) {
	t.Parallel()

	bufPath, err := exec.LookPath("buf")
	if err != nil {
		// In CI a missing tool must not turn a contract guard into a silent pass.
		if os.Getenv("CI") != "" {
			t.Fatalf("buf not found on PATH in CI: %v", err)
		}
		t.Skip("buf not installed; skipping proto contract check")
	}

	var stdout, stderr bytes.Buffer
	cmd := exec.Command(bufPath, "build", "-o", "-")
	cmd.Dir = protoDir(t)
	cmd.Stdout = &stdout
	cmd.Stderr = &stderr
	if err := cmd.Run(); err != nil {
		t.Fatalf("buf build failed: %v\n%s", err, stderr.String())
	}

	// An image is wire-compatible with FileDescriptorSet (field 1 is the file list).
	var set descriptorpb.FileDescriptorSet
	if err := proto.Unmarshal(stdout.Bytes(), &set); err != nil {
		t.Fatalf("cannot parse buf output: %v", err)
	}

	found, files := forbiddenFields(&set)
	if files == 0 {
		t.Fatalf("no files under %s in the buf image; the check would pass vacuously", aiProtoPrefix)
	}
	for _, f := range found {
		t.Errorf("forbidden identifier field (FR-045): %s", f)
	}
}

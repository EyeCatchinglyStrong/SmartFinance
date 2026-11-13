package main

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"os"
	"path/filepath"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/catalog"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	ucatalog "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/catalog"
)

const catalogUsage = `usage:
  api catalog validate [--dir catalog/templates]
  api catalog publish  [--dir catalog/templates] [--dry-run] [--out FILE]

validate  checks schema, RE2 safety, taxonomy references and every fixture.
publish   validates, then signs and stores bundle version latest+1.
          Needs CORE_DATABASE_URL, CATALOG_SIGNING_KEY_FILE and CATALOG_KEY_ID.
          --dry-run signs without touching the database (the bundle keeps the
          bundle_version written in the files); --out writes the signed bundle
          as JSON.
`

const defaultCatalogDir = "catalog/templates"

// catalogSource adapts the infrastructure catalog package to the use case's
// Source port.
type catalogSource struct{}

func (catalogSource) Validate(dir string) (ucatalog.Report, error) {
	b, err := catalog.Load(catalog.Options{Dir: dir})
	if err != nil {
		return ucatalog.Report{}, err
	}
	if errs := catalog.RunFixtures(b); len(errs) > 0 {
		return ucatalog.Report{}, fmt.Errorf("%d fixture(s) failed: %w", len(errs), errors.Join(errs...))
	}
	r := ucatalog.Report{Banks: len(b.Banks), Templates: len(b.Templates)}
	for _, t := range b.Templates {
		r.Fixtures += len(t.Fixtures)
	}
	return r, nil
}

func (catalogSource) Assemble(dir string, version int) (ucatalog.Assembled, error) {
	b, err := catalog.Load(catalog.Options{Dir: dir})
	if err != nil {
		return ucatalog.Assembled{}, err
	}
	if version > 0 {
		b.BundleVersion = version
	}
	canonical, err := catalog.Canonicalize(b)
	if err != nil {
		return ucatalog.Assembled{}, err
	}
	return ucatalog.Assembled{Version: b.BundleVersion, TaxonomyVersion: b.TaxonomyVersion, Canonical: canonical}, nil
}

// signedBundleFile is the JSON written by `publish --out`. Both byte fields
// are base64url without padding, matching what the API serves: devices verify
// the signature over the decoded `bundle` bytes without re-canonicalizing.
type signedBundleFile struct {
	BundleVersion   int    `json:"bundle_version"`
	TaxonomyVersion int    `json:"taxonomy_version"`
	KeyID           string `json:"key_id"`
	Bundle          string `json:"bundle"`
	Signature       string `json:"signature"`
}

func toSignedBundleFile(r *ucatalog.PublishResult) signedBundleFile {
	enc := base64.RawURLEncoding
	return signedBundleFile{
		BundleVersion:   r.Version,
		TaxonomyVersion: r.TaxonomyVersion,
		KeyID:           r.KeyID,
		Bundle:          enc.EncodeToString(r.Canonical),
		Signature:       enc.EncodeToString(r.Signature),
	}
}

type catalogArgs struct {
	dir    string
	dryRun bool
	out    string
}

func parseCatalogArgs(name string, args []string) (catalogArgs, error) {
	fs := flag.NewFlagSet("catalog "+name, flag.ContinueOnError)
	fs.SetOutput(io.Discard)
	var a catalogArgs
	fs.StringVar(&a.dir, "dir", defaultCatalogDir, "template directory")
	if name == "publish" {
		fs.BoolVar(&a.dryRun, "dry-run", false, "sign without storing")
		fs.StringVar(&a.out, "out", "", "write the signed bundle JSON to this file")
	}
	if err := fs.Parse(args); err != nil {
		return a, err
	}
	if fs.NArg() != 0 {
		return a, fmt.Errorf("unexpected argument %q", fs.Arg(0))
	}
	return a, nil
}

// runCatalogValidate prints a summary or the list of problems and returns the
// exit code.
func runCatalogValidate(uc *ucatalog.ValidateUseCase, dir string, stdout, stderr io.Writer) int {
	rep, err := uc.Run(dir)
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "catalog invalid:\n%v\n", err)
		return 1
	}
	_, _ = fmt.Fprintf(stdout, "catalog ok: %d banks, %d templates, %d fixtures\n", rep.Banks, rep.Templates, rep.Fixtures)
	return 0
}

// runCatalogPublish publishes (or dry-runs) and writes --out when asked.
func runCatalogPublish(ctx context.Context, uc *ucatalog.PublishUseCase, a catalogArgs, stdout, stderr io.Writer) int {
	res, err := uc.Run(ctx, ucatalog.PublishOptions{Dir: a.dir, DryRun: a.dryRun})
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "publish failed:\n%v\n", err)
		return 1
	}
	if a.out != "" {
		data, merr := json.MarshalIndent(toSignedBundleFile(res), "", "  ")
		if merr == nil {
			merr = os.MkdirAll(filepath.Dir(a.out), 0o750)
		}
		if merr == nil {
			merr = os.WriteFile(a.out, append(data, '\n'), 0o600)
		}
		if merr != nil {
			_, _ = fmt.Fprintf(stderr, "write %s: %v\n", a.out, merr)
			return 1
		}
	}
	verb := "published"
	if !res.Stored {
		verb = "signed (dry run, not stored)"
	}
	_, _ = fmt.Fprintf(stdout, "%s bundle version %d (taxonomy %d) with key %s\n", verb, res.Version, res.TaxonomyVersion, res.KeyID)
	return 0
}

// runCatalogCommand handles `api catalog ...`. args excludes the program name
// and the word "catalog".
func runCatalogCommand(ctx context.Context, args []string, getenv func(string) string, stdout, stderr io.Writer) int {
	if len(args) == 0 || (args[0] != "validate" && args[0] != "publish") {
		_, _ = fmt.Fprint(stderr, catalogUsage)
		return 2
	}
	name := args[0]
	a, err := parseCatalogArgs(name, args[1:])
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "%v\n\n%s", err, catalogUsage)
		return 2
	}
	if name == "validate" {
		return runCatalogValidate(ucatalog.NewValidateUseCase(catalogSource{}), a.dir, stdout, stderr)
	}

	keyBytes, err := readSecretFile(getenv("CATALOG_SIGNING_KEY_FILE"), "CATALOG_SIGNING_KEY_FILE")
	if err != nil {
		_, _ = fmt.Fprintln(stderr, err)
		return 1
	}
	priv, err := catalog.ParsePrivateKey(keyBytes)
	if err != nil {
		_, _ = fmt.Fprintln(stderr, err)
		return 1
	}
	signer, err := catalog.NewSigner(getenv("CATALOG_KEY_ID"), priv)
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "CATALOG_KEY_ID: %v\n", err)
		return 1
	}

	if a.dryRun {
		return runCatalogPublish(ctx, ucatalog.NewPublishUseCase(nil, catalogSource{}, signer), a, stdout, stderr)
	}
	cfg, err := bootstrap.LoadConfig()
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "configuration: %v\n", err)
		return 1
	}
	if cfg.CoreDatabaseURL == "" {
		_, _ = fmt.Fprintln(stderr, "CORE_DATABASE_URL is not set")
		return 1
	}
	db, err := persistence.NewGORMDatabase(cfg.CoreDatabaseURL)
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "database: %v\n", err)
		return 1
	}
	if sqlDB, derr := db.DB(); derr == nil {
		defer func() { _ = sqlDB.Close() }()
	}
	return runCatalogPublish(ctx, ucatalog.NewPublishUseCase(persistence.NewUnitOfWork(db), catalogSource{}, signer), a, stdout, stderr)
}

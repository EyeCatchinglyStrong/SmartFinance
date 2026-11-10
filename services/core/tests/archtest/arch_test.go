package archtest

import (
	"fmt"
	"go/ast"
	"go/token"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"

	"golang.org/x/tools/go/packages"
)

// Violation represents an architectural or typing rule violation.
type Violation struct {
	Package    string
	File       string
	Line       int
	Identifier string
	Rule       string
	Message    string
}

func (v Violation) String() string {
	if v.File != "" && v.Line > 0 {
		return fmt.Sprintf("[%s] %s:%d: identifier=%q package=%s: %s", v.Rule, v.File, v.Line, v.Identifier, v.Package, v.Message)
	}
	return fmt.Sprintf("[%s] identifier=%q package=%s: %s", v.Rule, v.Identifier, v.Package, v.Message)
}

// ImportRule defines an architectural boundary rule for package imports.
type ImportRule struct {
	Layer       string
	Description string
	Matches     func(pkgPath string) bool
	CheckImport func(pkgPath string, impPath string) error
}

// DefaultImportRules encodes the Clean Architecture import matrix from backend-architecture.md §2.
var DefaultImportRules = []ImportRule{
	{
		Layer:       "kernel",
		Description: "Kernel may import standard library and github.com/google/uuid only (FR-011, research R3/R5)",
		Matches: func(pkgPath string) bool {
			return strings.Contains(pkgPath, "/internal/kernel")
		},
		CheckImport: func(pkgPath string, impPath string) error {
			if isStdLib(impPath) {
				return nil
			}
			if impPath == "github.com/google/uuid" || strings.HasPrefix(impPath, "github.com/google/uuid/") {
				return nil
			}
			if strings.Contains(impPath, "/internal/kernel") {
				return nil
			}
			return fmt.Errorf("kernel package %s imports forbidden package %s (only stdlib and uuid permitted)", pkgPath, impPath)
		},
	},
	{
		Layer:       "domain",
		Description: "Domain may import internal/kernel and standard library only; no usecase, infrastructure, presentation, wire, gin, or gorm",
		Matches: func(pkgPath string) bool {
			return strings.Contains(pkgPath, "/internal/domain") || strings.Contains(pkgPath, "/testdata/domain") || strings.Contains(pkgPath, "domain_gin")
		},
		CheckImport: func(pkgPath string, impPath string) error {
			if isStdLib(impPath) {
				return nil
			}
			if strings.Contains(impPath, "/internal/kernel") {
				return nil
			}
			if strings.Contains(impPath, "/internal/domain") {
				return nil
			}
			if strings.Contains(impPath, "gin") {
				return fmt.Errorf("domain package %s imports web framework %s", pkgPath, impPath)
			}
			if strings.Contains(impPath, "gorm") {
				return fmt.Errorf("domain package %s imports ORM framework %s", pkgPath, impPath)
			}
			if strings.Contains(impPath, "/internal/infrastructure") {
				return fmt.Errorf("domain package %s imports infrastructure package %s", pkgPath, impPath)
			}
			if strings.Contains(impPath, "/internal/usecase") {
				return fmt.Errorf("domain package %s imports usecase package %s", pkgPath, impPath)
			}
			if strings.Contains(impPath, "/internal/presentation") {
				return fmt.Errorf("domain package %s imports presentation package %s", pkgPath, impPath)
			}
			return fmt.Errorf("domain package %s imports forbidden package %s (only stdlib, kernel, and domain permitted)", pkgPath, impPath)
		},
	},
	{
		Layer:       "usecase",
		Description: "Usecase may import internal/domain, internal/kernel, and standard library; no infrastructure, presentation, wire, gin, gorm, pgx, or amqp",
		Matches: func(pkgPath string) bool {
			return strings.Contains(pkgPath, "/internal/usecase") || strings.Contains(pkgPath, "/testdata/usecase") || strings.Contains(pkgPath, "usecase_gorm")
		},
		CheckImport: func(pkgPath string, impPath string) error {
			if strings.Contains(impPath, "/internal/infrastructure") {
				return fmt.Errorf("usecase package %s imports infrastructure package %s", pkgPath, impPath)
			}
			if strings.Contains(impPath, "/internal/presentation") {
				return fmt.Errorf("usecase package %s imports presentation package %s", pkgPath, impPath)
			}
			if strings.Contains(impPath, "/wire") || strings.Contains(impPath, "github.com/google/wire") {
				return fmt.Errorf("usecase package %s imports wire package %s", pkgPath, impPath)
			}
			if strings.Contains(impPath, "gin") {
				return fmt.Errorf("usecase package %s imports gin framework %s", pkgPath, impPath)
			}
			if strings.Contains(impPath, "gorm") {
				return fmt.Errorf("usecase package %s imports gorm framework %s", pkgPath, impPath)
			}
			if strings.Contains(impPath, "pgx") {
				return fmt.Errorf("usecase package %s imports pgx driver %s", pkgPath, impPath)
			}
			if strings.Contains(impPath, "amqp") || strings.Contains(impPath, "rabbitmq") {
				return fmt.Errorf("usecase package %s imports messaging library %s", pkgPath, impPath)
			}
			if isStdLib(impPath) || strings.Contains(impPath, "/internal/domain") || strings.Contains(impPath, "/internal/kernel") || strings.Contains(impPath, "/internal/usecase") {
				return nil
			}
			return fmt.Errorf("usecase package %s imports forbidden package %s", pkgPath, impPath)
		},
	},
	{
		Layer:       "presentation/controllers",
		Description: "Presentation and controllers must never import infrastructure/persistence directly",
		Matches: func(pkgPath string) bool {
			return strings.Contains(pkgPath, "/internal/presentation")
		},
		CheckImport: func(pkgPath string, impPath string) error {
			if strings.Contains(impPath, "/internal/infrastructure/persistence") {
				return fmt.Errorf("presentation package %s imports persistence package %s (controllers must never query DB directly)", pkgPath, impPath)
			}
			return nil
		},
	},
	{
		Layer:       "worker",
		Description: "Worker packages must never import presentation packages",
		Matches: func(pkgPath string) bool {
			return strings.Contains(pkgPath, "/internal/infrastructure/rabbitmq/consumers") ||
				strings.Contains(pkgPath, "/internal/infrastructure/outbox") ||
				strings.Contains(pkgPath, "/cmd/worker") ||
				(strings.Contains(pkgPath, "/worker") && !strings.Contains(pkgPath, "/wire"))
		},
		CheckImport: func(pkgPath string, impPath string) error {
			if strings.Contains(impPath, "/internal/presentation") {
				return fmt.Errorf("worker package %s imports presentation package %s", pkgPath, impPath)
			}
			return nil
		},
	},
	{
		Layer:       "infrastructure",
		Description: "Infrastructure must never import presentation or usecase packages",
		Matches: func(pkgPath string) bool {
			return strings.Contains(pkgPath, "/internal/infrastructure") && !strings.Contains(pkgPath, "/tests/")
		},
		CheckImport: func(pkgPath string, impPath string) error {
			if strings.Contains(impPath, "/internal/presentation") {
				return fmt.Errorf("infrastructure package %s imports presentation package %s", pkgPath, impPath)
			}
			if strings.Contains(impPath, "/internal/usecase") {
				return fmt.Errorf("infrastructure package %s imports usecase package %s", pkgPath, impPath)
			}
			return nil
		},
	},
}

var (
	moneyNameRegex      = regexp.MustCompile(`(?i)(amount|balance|price|money|total|limit|minor)`)
	confidenceNameRegex = regexp.MustCompile(`(?i)confidence`)
)

func isStdLib(pkgPath string) bool {
	firstSlash := strings.Index(pkgPath, "/")
	if firstSlash == -1 {
		return !strings.Contains(pkgPath, ".")
	}
	return !strings.Contains(pkgPath[:firstSlash], ".")
}

// FindModuleRoot finds the directory containing services/core go.mod.
func FindModuleRoot() string {
	dir, err := os.Getwd()
	if err != nil {
		return "."
	}
	for {
		if _, err := os.Stat(filepath.Join(dir, "go.mod")); err == nil {
			return dir
		}
		parent := filepath.Dir(dir)
		if parent == dir {
			return "."
		}
		dir = parent
	}
}

// LoadPackages loads Go packages with syntax trees and type information.
func LoadPackages(rootDir string, patterns ...string) ([]*packages.Package, error) {
	cfg := &packages.Config{
		Mode: packages.NeedName |
			packages.NeedFiles |
			packages.NeedImports |
			packages.NeedSyntax |
			packages.NeedTypes |
			packages.NeedTypesInfo,
		Dir:   rootDir,
		Tests: false,
	}
	return packages.Load(cfg, patterns...)
}

// CheckImportViolations validates packages against the provided import rules.
func CheckImportViolations(pkgs []*packages.Package, rules []ImportRule) []Violation {
	var violations []Violation

	for _, pkg := range pkgs {
		for _, rule := range rules {
			if !rule.Matches(pkg.PkgPath) {
				continue
			}

			for impPath := range pkg.Imports {
				if err := rule.CheckImport(pkg.PkgPath, impPath); err != nil {
					file := ""
					line := 0
					if len(pkg.GoFiles) > 0 {
						file = pkg.GoFiles[0]
					}
					// Check syntax to find precise import position if available
					if pkg.Fset != nil {
						for _, f := range pkg.Syntax {
							for _, imp := range f.Imports {
								unquoted := strings.Trim(imp.Path.Value, `"`)
								if unquoted == impPath {
									pos := pkg.Fset.Position(imp.Pos())
									file = pos.Filename
									line = pos.Line
									break
								}
							}
						}
					}

					violations = append(violations, Violation{
						Package:    pkg.PkgPath,
						File:       file,
						Line:       line,
						Identifier: impPath,
						Rule:       rule.Layer,
						Message:    err.Error(),
					})
				}
			}
		}
	}

	return violations
}

func isFloatExpr(expr ast.Expr) (bool, string) {
	switch t := expr.(type) {
	case *ast.Ident:
		if t.Name == "float32" || t.Name == "float64" {
			return true, t.Name
		}
	case *ast.StarExpr:
		return isFloatExpr(t.X)
	case *ast.ArrayType:
		return isFloatExpr(t.Elt)
	}
	return false, ""
}

func exprString(expr ast.Expr) string {
	switch e := expr.(type) {
	case *ast.Ident:
		return e.Name
	case *ast.StarExpr:
		return "*" + exprString(e.X)
	case *ast.SelectorExpr:
		return exprString(e.X) + "." + e.Sel.Name
	case *ast.ArrayType:
		return "[]" + exprString(e.Elt)
	default:
		return ""
	}
}

// CheckFloatMoneyViolations walks the AST of packages in internal/kernel and internal/domain,
// failing on any float32/float64 field or parameter whose name or type matches money keywords (confidence allowed).
func CheckFloatMoneyViolations(pkgs []*packages.Package) []Violation {
	var violations []Violation

	for _, pkg := range pkgs {
		// Only check kernel and domain packages
		isTargetLayer := strings.Contains(pkg.PkgPath, "/internal/kernel") ||
			strings.Contains(pkg.PkgPath, "/internal/domain") ||
			strings.Contains(pkg.PkgPath, "/testdata/") // allow test fixtures to be checked

		if !isTargetLayer {
			continue
		}

		fset := pkg.Fset
		if fset == nil {
			fset = token.NewFileSet()
		}

		for _, file := range pkg.Syntax {
			pos := fset.Position(file.Pos())
			if strings.HasSuffix(pos.Filename, "_test.go") {
				continue
			}

			checkFieldList := func(fields *ast.FieldList, kind string) {
				if fields == nil {
					return
				}
				for _, field := range fields.List {
					isFloat, typeName := isFloatExpr(field.Type)
					if !isFloat {
						continue
					}

					if len(field.Names) == 0 {
						rawName := exprString(field.Type)
						if moneyNameRegex.MatchString(rawName) && !confidenceNameRegex.MatchString(rawName) {
							p := fset.Position(field.Pos())
							violations = append(violations, Violation{
								Package:    pkg.PkgPath,
								File:       p.Filename,
								Line:       p.Line,
								Identifier: rawName,
								Rule:       "no-float-money",
								Message:    fmt.Sprintf("%s has floating-point type %s; monetary values must use int64 minor units per INV-7", kind, typeName),
							})
						}
					} else {
						for _, name := range field.Names {
							if confidenceNameRegex.MatchString(name.Name) {
								continue
							}
							if moneyNameRegex.MatchString(name.Name) || moneyNameRegex.MatchString(typeName) {
								p := fset.Position(name.Pos())
								violations = append(violations, Violation{
									Package:    pkg.PkgPath,
									File:       p.Filename,
									Line:       p.Line,
									Identifier: name.Name,
									Rule:       "no-float-money",
									Message:    fmt.Sprintf("%s %s has floating-point type %s; monetary values must use int64 minor units per INV-7", kind, name.Name, typeName),
								})
							}
						}
					}
				}
			}

			ast.Inspect(file, func(n ast.Node) bool {
				switch node := n.(type) {
				case *ast.TypeSpec:
					isFloat, typeName := isFloatExpr(node.Type)
					if isFloat {
						identName := node.Name.Name
						if moneyNameRegex.MatchString(identName) && !confidenceNameRegex.MatchString(identName) {
							p := fset.Position(node.Pos())
							violations = append(violations, Violation{
								Package:    pkg.PkgPath,
								File:       p.Filename,
								Line:       p.Line,
								Identifier: identName,
								Rule:       "no-float-money",
								Message:    fmt.Sprintf("type %s defined as floating-point type %s; monetary values must use int64 minor units per INV-7", identName, typeName),
							})
						}
					}

				case *ast.StructType:
					checkFieldList(node.Fields, "struct field")

				case *ast.FuncDecl:
					if node.Type != nil {
						checkFieldList(node.Type.Params, "function parameter")
						checkFieldList(node.Type.Results, "function return value")
					}

				case *ast.FuncType:
					checkFieldList(node.Params, "parameter")
					checkFieldList(node.Results, "return value")
				}
				return true
			})
		}
	}

	return violations
}

// TestImportMatrix verifies that all internal packages adhere to Clean Architecture import boundaries.
func TestImportMatrix(t *testing.T) {
	root := FindModuleRoot()
	pkgs, err := LoadPackages(root, "./internal/...")
	if err != nil {
		t.Fatalf("failed to load internal packages: %v", err)
	}
	if len(pkgs) == 0 {
		t.Fatal("no internal packages found to verify")
	}

	for _, rule := range DefaultImportRules {
		t.Run(rule.Layer, func(t *testing.T) {
			violations := CheckImportViolations(pkgs, []ImportRule{rule})
			if len(violations) > 0 {
				for _, v := range violations {
					t.Errorf("architectural violation: %s", v)
				}
			}
		})
	}
}

// TestFloatMoneyRule verifies that no struct field, function parameter, or type in kernel and domain
// uses float32 or float64 for monetary identifiers (confidence allowed) per INV-7 and FR-011.
func TestFloatMoneyRule(t *testing.T) {
	root := FindModuleRoot()
	pkgs, err := LoadPackages(root, "./internal/kernel/...", "./internal/domain/...")
	if err != nil {
		t.Fatalf("failed to load kernel and domain packages: %v", err)
	}
	if len(pkgs) == 0 {
		t.Fatal("no kernel or domain packages found to verify")
	}

	violations := CheckFloatMoneyViolations(pkgs)
	if len(violations) > 0 {
		for _, v := range violations {
			t.Errorf("float money violation: %s", v)
		}
	}
}

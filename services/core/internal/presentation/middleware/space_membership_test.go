package middleware

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type stubMemberLookup struct {
	members map[string]*entities.SpaceMember
}

func (s stubMemberLookup) GetMemberByUserID(_ context.Context, spaceID, userID uuidv7.UUID) (*entities.SpaceMember, error) {
	m, ok := s.members[spaceID.String()+"|"+userID.String()]
	if !ok {
		return nil, postgres.ErrNotFound
	}
	return m, nil
}

func TestSpaceMembershipMiddleware_And_RequireSpaceRole(t *testing.T) {
	gin.SetMode(gin.TestMode)

	spaceID := uuidv7.New()
	ownerUserID := uuidv7.New()
	memberUserID := uuidv7.New()
	outsiderUserID := uuidv7.New()

	lookup := stubMemberLookup{
		members: map[string]*entities.SpaceMember{
			spaceID.String() + "|" + ownerUserID.String(): {
				ID:      uuidv7.New(),
				SpaceID: spaceID,
				UserID:  &ownerUserID,
				Role:    entities.SpaceRoleOwner,
				Kind:    entities.SpaceMemberKindUser,
			},
			spaceID.String() + "|" + memberUserID.String(): {
				ID:      uuidv7.New(),
				SpaceID: spaceID,
				UserID:  &memberUserID,
				Role:    entities.SpaceRoleMember,
				Kind:    entities.SpaceMemberKindUser,
			},
		},
	}

	makeRouter := func(uid string, requireOwner bool) *gin.Engine {
		r := gin.New()
		r.Use(func(c *gin.Context) {
			if uid != "" {
				c.Set("user_id", uid)
			}
			c.Next()
		})
		grp := r.Group("/v1/spaces/:space_id", SpaceMembershipMiddleware(lookup))
		if requireOwner {
			grp.POST("/rotate", RequireSpaceRole(entities.SpaceRoleOwner), func(c *gin.Context) {
				c.Status(http.StatusOK)
			})
		} else {
			grp.GET("", func(c *gin.Context) {
				m, ok := SpaceMemberFromContext(c)
				if !ok || m == nil {
					c.Status(http.StatusInternalServerError)
					return
				}
				c.Status(http.StatusOK)
			})
		}
		return r
	}

	t.Run("unauthenticated returns 401", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/v1/spaces/"+spaceID.String(), nil)
		rec := httptest.NewRecorder()
		makeRouter("", false).ServeHTTP(rec, req)
		if rec.Code != http.StatusUnauthorized {
			t.Fatalf("expected 401, got %d", rec.Code)
		}
	})

	t.Run("non-member returns 404", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/v1/spaces/"+spaceID.String(), nil)
		rec := httptest.NewRecorder()
		makeRouter(outsiderUserID.String(), false).ServeHTTP(rec, req)
		if rec.Code != http.StatusNotFound {
			t.Fatalf("expected 404 for non-member, got %d", rec.Code)
		}
	})

	t.Run("member can access space endpoint", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/v1/spaces/"+spaceID.String(), nil)
		rec := httptest.NewRecorder()
		makeRouter(memberUserID.String(), false).ServeHTTP(rec, req)
		if rec.Code != http.StatusOK {
			t.Fatalf("expected 200 for member, got %d", rec.Code)
		}
	})

	t.Run("member hitting owner-only route returns 403", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodPost, "/v1/spaces/"+spaceID.String()+"/rotate", nil)
		rec := httptest.NewRecorder()
		makeRouter(memberUserID.String(), true).ServeHTTP(rec, req)
		if rec.Code != http.StatusForbidden {
			t.Fatalf("expected 403 for non-owner, got %d", rec.Code)
		}
	})

	t.Run("owner hitting owner-only route returns 200", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodPost, "/v1/spaces/"+spaceID.String()+"/rotate", nil)
		rec := httptest.NewRecorder()
		makeRouter(ownerUserID.String(), true).ServeHTTP(rec, req)
		if rec.Code != http.StatusOK {
			t.Fatalf("expected 200 for owner, got %d", rec.Code)
		}
	})
}

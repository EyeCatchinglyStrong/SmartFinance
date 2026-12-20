package middleware

import (
	"context"
	"errors"
	"net/http"
	"strings"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

const (
	contextKeySpaceMember = "space_member"
	contextKeySpaceID     = "space_id"
)

// SpaceMemberLookup resolves an active member for (spaceID, userID).
type SpaceMemberLookup interface {
	GetMemberByUserID(ctx context.Context, spaceID, userID uuidv7.UUID) (*entities.SpaceMember, error)
}

func writeProblem(c *gin.Context, status int, slug, detail string) {
	c.Header("Content-Type", "application/problem+json")
	c.AbortWithStatusJSON(status, gin.H{
		"type":       "https://smartfinance.local/problems/" + slug,
		"title":      http.StatusText(status),
		"status":     status,
		"detail":     detail,
		"instance":   c.Request.URL.Path,
		"request_id": c.GetString("request_id"),
	})
	c.Header("Content-Type", "application/problem+json")
}

// SpaceMembershipMiddleware verifies the authenticated user is an active member of :space_id.
// Non-members receive 404 to avoid leaking space existence (013 FR-002).
func SpaceMembershipMiddleware(lookup SpaceMemberLookup) gin.HandlerFunc {
	return func(c *gin.Context) {
		rawUID := strings.TrimSpace(c.GetString("user_id"))
		if rawUID == "" {
			writeProblem(c, http.StatusUnauthorized, "unauthorized", "authenticated user required")
			return
		}
		userID, err := uuidv7.Parse(rawUID)
		if err != nil {
			writeProblem(c, http.StatusUnauthorized, "unauthorized", "invalid user identity")
			return
		}

		spaceID, err := uuidv7.Parse(strings.TrimSpace(c.Param("space_id")))
		if err != nil {
			writeProblem(c, http.StatusNotFound, "space-not-found", "space not found")
			return
		}

		if lookup == nil {
			writeProblem(c, http.StatusServiceUnavailable, "service-unavailable", "space membership lookup unavailable")
			return
		}

		member, err := lookup.GetMemberByUserID(c.Request.Context(), spaceID, userID)
		if err != nil {
			if errors.Is(err, postgres.ErrNotFound) {
				writeProblem(c, http.StatusNotFound, "space-not-found", "space not found")
				return
			}
			writeProblem(c, http.StatusInternalServerError, "internal-error", "failed to verify space membership")
			return
		}

		c.Set(contextKeySpaceMember, member)
		c.Set(contextKeySpaceID, spaceID)
		c.Next()
	}
}

// RequireSpaceRole enforces that the authenticated SpaceMember holds one of the allowed roles (returns 403 otherwise).
func RequireSpaceRole(allowed ...entities.SpaceRole) gin.HandlerFunc {
	return func(c *gin.Context) {
		member, ok := SpaceMemberFromContext(c)
		if !ok || member == nil {
			writeProblem(c, http.StatusNotFound, "space-not-found", "space not found")
			return
		}
		for _, role := range allowed {
			if member.Role == role {
				c.Next()
				return
			}
		}
		writeProblem(c, http.StatusForbidden, "forbidden", "insufficient space role")
	}
}

// SpaceMemberFromContext extracts the authenticated SpaceMember set by SpaceMembershipMiddleware.
func SpaceMemberFromContext(c *gin.Context) (*entities.SpaceMember, bool) {
	v, exists := c.Get(contextKeySpaceMember)
	if !exists {
		return nil, false
	}
	m, ok := v.(*entities.SpaceMember)
	return m, ok
}

// Package usecase_gorm is a seeded bad fixture representing a usecase package that illegally imports gorm.
package usecase_gorm

import (
	_ "gorm.io/gorm"
)

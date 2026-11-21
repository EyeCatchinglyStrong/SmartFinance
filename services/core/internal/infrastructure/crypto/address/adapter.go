package address

import ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"

// ValidatorAdapter adapts address.Validate to the domain AddressValidator port.
type ValidatorAdapter struct{}

// NewValidatorAdapter creates a new ValidatorAdapter.
func NewValidatorAdapter() ports.AddressValidator {
	return &ValidatorAdapter{}
}

// Validate checks whether the public address is valid for network and ensures no secrets are submitted.
func (v *ValidatorAdapter) Validate(network, address string) (bool, bool, error) {
	res, err := Validate(network, address)
	if err != nil {
		return false, res.RefusedSecret, err
	}
	return res.Valid, res.RefusedSecret, nil
}

// ValidateAndNormalize validates the address and returns its canonical normalized form.
func (v *ValidatorAdapter) ValidateAndNormalize(network, address string) (string, bool, bool, error) {
	res, err := Validate(network, address)
	if err != nil {
		return "", false, res.RefusedSecret, err
	}
	return res.Normalized, res.Valid, res.RefusedSecret, nil
}

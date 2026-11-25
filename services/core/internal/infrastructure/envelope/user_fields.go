package envelope

// UserFieldCipher encrypts and decrypts user-scoped sync replica fields
// using AES-256-GCM with AAD = `user_id|table|id|field` (016 R4).
type UserFieldCipher struct{}

// NewUserFieldCipher constructs a UserFieldCipher.
func NewUserFieldCipher() *UserFieldCipher {
	return &UserFieldCipher{}
}

func userFieldAAD(userID, table, id, field string) []byte {
	return []byte(userID + "|" + table + "|" + id + "|" + field)
}

// Encrypt encrypts plaintext under the user's 32-byte DEK bound to (userID, table, id, field).
func (c *UserFieldCipher) Encrypt(dek []byte, userID, table, id, field string, plaintext []byte) ([]byte, error) {
	if len(dek) != 32 {
		return nil, ErrInvalidKey
	}
	return sealGCM(dek, plaintext, userFieldAAD(userID, table, id, field))
}

// Decrypt decrypts ciphertext under the user's 32-byte DEK bound to (userID, table, id, field).
func (c *UserFieldCipher) Decrypt(dek []byte, userID, table, id, field string, ciphertext []byte) ([]byte, error) {
	if len(dek) != 32 {
		return nil, ErrInvalidKey
	}
	return openGCM(dek, ciphertext, userFieldAAD(userID, table, id, field))
}

"""Text normalization and merchant keys.

The merchant key is the join key of every knowledge level (cache, dictionary,
retrieval, feedback). Two spellings of the same merchant must map to the same key,
so everything that varies between banks, keyboards, and terminals is folded here.
"""

from smartfinance_ai.normalization.merchant import MerchantKey, merchant_key
from smartfinance_ai.normalization.text import normalize_digits, normalize_text

__all__ = ["MerchantKey", "merchant_key", "normalize_digits", "normalize_text"]

// Independent of the asset so a missing or invalid signature never causes
// us to trust sender IDs, patterns or templates from an unverified bundle.
const fallbackCatalog = <String, dynamic>{
  'bundle_version': 0,
  'taxonomy_version': 1,
  'templates': <Map<String, dynamic>>[],
  'banks': [
    {
      'bank_id': 'bank-mellat',
      'senders': ['BankMellat', '+98200033'],
      'packages': ['com.pmb.mobile'],
    },
    {
      'bank_id': 'blubank',
      'senders': ['BluBank', '+989000258'],
      'packages': ['com.samanpr.blu'],
    },
    {
      'bank_id': 'bank-melli',
      'senders': ['BankMelli', '+983000941'],
      'packages': ['com.bmi.bam'],
    },
    {
      'bank_id': 'bank-saman',
      'senders': ['SamanBank', '+9820000'],
      'packages': ['ir.samanpr.mobibank'],
    },
    {
      'bank_id': 'bank-sepah',
      'senders': ['BankSepah', '+98200027'],
      'packages': ['ir.sepah.mobile'],
    },
    {
      'bank_id': 'bank-en',
      'senders': ['ENBank', '+98200062740'],
      'packages': ['ir.enbank.mobile'],
    },
  ],
  'ignore': [
    {
      'pattern':
          r'(رمز\s*(?:پویا|یکبار[ ‌-]*مصرف)|کد\s*(?:تایید|تأیید|ورود)|OTP)',
      'purge_body': true,
    },
  ],
};

package enums

// Single-source enumerations per data-model.md §6

type UserRole string

const (
	UserRoleUser  UserRole = "user"
	UserRoleAdmin UserRole = "admin"
)

type ActorType string

const (
	ActorTypeUser   ActorType = "user"
	ActorTypeAdmin  ActorType = "admin"
	ActorTypeDevice ActorType = "device"
	ActorTypeSystem ActorType = "system"
)

type OutboxStatus string

const (
	OutboxStatusPending   OutboxStatus = "pending"
	OutboxStatusPublished OutboxStatus = "published"
	OutboxStatusFailed    OutboxStatus = "failed"
)

type CategoryKind string

const (
	CategoryKindExpense  CategoryKind = "expense"
	CategoryKindIncome   CategoryKind = "income"
	CategoryKindTransfer CategoryKind = "transfer"
	CategoryKindNeutral  CategoryKind = "neutral"
	CategoryKindAny      CategoryKind = "any"
)

type AccountKind string

const (
	AccountKindCard    AccountKind = "card"
	AccountKindDeposit AccountKind = "deposit"
	AccountKindCash    AccountKind = "cash"
)

type Direction string

const (
	DirectionDebit  Direction = "debit"
	DirectionCredit Direction = "credit"
)

type TxnType string

const (
	TxnTypePurchase    TxnType = "purchase"
	TxnTypeTransferIn  TxnType = "transfer_in"
	TxnTypeTransferOut TxnType = "transfer_out"
	TxnTypeAtm         TxnType = "atm"
	TxnTypeFee         TxnType = "fee"
	TxnTypeSalary      TxnType = "salary"
	TxnTypeRefund      TxnType = "refund"
	TxnTypeOther       TxnType = "other"
)

type TxnStatus string

const (
	TxnStatusAuto        TxnStatus = "auto"
	TxnStatusNeedsReview TxnStatus = "needs_review"
	TxnStatusConfirmed   TxnStatus = "confirmed"
)

type TxnSource string

const (
	TxnSourceSms          TxnSource = "sms"
	TxnSourceNotification TxnSource = "notification"
	TxnSourceManual       TxnSource = "manual"
)

type ClassLevel string

const (
	ClassLevelUserRule      ClassLevel = "user_rule"
	ClassLevelDeterministic ClassLevel = "deterministic"
	ClassLevelDictionary    ClassLevel = "dictionary"
	ClassLevelCache         ClassLevel = "cache"
	ClassLevelRetrieval     ClassLevel = "retrieval"
	ClassLevelLLM           ClassLevel = "llm"
	ClassLevelManual        ClassLevel = "manual"
	ClassLevelNone          ClassLevel = "none"
)

type RuleOrigin string

const (
	RuleOriginUser    RuleOrigin = "user"
	RuleOriginLearned RuleOrigin = "learned"
)

type RawChannel string

const (
	RawChannelSms          RawChannel = "sms"
	RawChannelNotification RawChannel = "notification"
)

type ParseStatus string

const (
	ParseStatusPending  ParseStatus = "pending"
	ParseStatusParsed   ParseStatus = "parsed"
	ParseStatusFallback ParseStatus = "fallback"
	ParseStatusIgnored  ParseStatus = "ignored"
	ParseStatusFailed   ParseStatus = "failed"
)

type CryptoChain string

const (
	CryptoChainEvm     CryptoChain = "evm"
	CryptoChainBitcoin CryptoChain = "bitcoin"
	CryptoChainTron    CryptoChain = "tron"
)

type CryptoNetwork string

const (
	CryptoNetworkEthereum CryptoNetwork = "ethereum"
	CryptoNetworkArbitrum CryptoNetwork = "arbitrum"
	CryptoNetworkPolygon  CryptoNetwork = "polygon"
	CryptoNetworkBsc      CryptoNetwork = "bsc"
	CryptoNetworkBitcoin  CryptoNetwork = "bitcoin"
	CryptoNetworkTron     CryptoNetwork = "tron"
)

type NotificationKind string

const (
	NotificationKindBudgetThreshold NotificationKind = "budget_threshold"
	NotificationKindReviewNeeded    NotificationKind = "review_needed"
	NotificationKindIncomeReceived  NotificationKind = "income_received"
	NotificationKindTemplateUpdated NotificationKind = "template_updated"
	NotificationKindBackupCompleted NotificationKind = "backup_completed"
	NotificationKindSecurity        NotificationKind = "security"
)

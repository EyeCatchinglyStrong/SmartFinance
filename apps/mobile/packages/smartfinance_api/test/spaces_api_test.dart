import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';


/// tests for SpacesApi
void main() {
  final instance = SmartfinanceApi().getSpacesApi();

  group(SpacesApi, () {
    // Add a placeholder member by nickname (owner only)
    //
    //Future<SpaceMember> addPlaceholderMember(String spaceId, AddPlaceholderRequest addPlaceholderRequest) async
    test('test addPlaceholderMember', () async {
      // TODO
    });

    // Receiver confirms the payment (idempotent)
    //
    //Future<Settlement> confirmSettlement(String spaceId, String settlementId) async
    test('test confirmSettlement', () async {
      // TODO
    });

    // Record a payment between two members (pending until the receiver confirms)
    //
    //Future<Settlement> createSettlement(String idempotencyKey, String spaceId, CreateSettlementRequest createSettlementRequest) async
    test('test createSettlement', () async {
      // TODO
    });

    // Create a space; the caller becomes owner and an invite code is issued
    //
    //Future<SpaceDetail> createSpace(String idempotencyKey, CreateSpaceRequest createSpaceRequest) async
    test('test createSpace', () async {
      // TODO
    });

    // Record a shared expense with its split (shares must sum to the total)
    //
    //Future<SpaceExpense> createSpaceExpense(String idempotencyKey, String spaceId, CreateSpaceExpenseRequest createSpaceExpenseRequest) async
    test('test createSpaceExpense', () async {
      // TODO
    });

    // Delete the space (owner only; all balances must be zero)
    //
    //Future deleteSpace(String spaceId) async
    test('test deleteSpace', () async {
      // TODO
    });

    // Soft-delete an expense (its creator or the owner)
    //
    //Future deleteSpaceExpense(String spaceId, String expenseId) async
    test('test deleteSpaceExpense', () async {
      // TODO
    });

    // Suggested transfers that zero all balances (greedy, at most n-1 transfers)
    //
    //Future<SettlementPlan> getSettlementPlan(String spaceId) async
    test('test getSettlementPlan', () async {
      // TODO
    });

    // Space detail with members, balances and the first page of expenses (404 for non-members)
    //
    //Future<SpaceDetail> getSpace(String spaceId) async
    test('test getSpace', () async {
      // TODO
    });

    // Join with an invite code, optionally claiming a placeholder member
    //
    //Future<SpaceDetail> joinSpace(JoinSpaceRequest joinSpaceRequest) async
    test('test joinSpace', () async {
      // TODO
    });

    // Expenses, newest first, cursor-paginated (50 per page)
    //
    //Future<SpaceExpensePage> listSpaceExpenses(String spaceId, { String cursor }) async
    test('test listSpaceExpenses', () async {
      // TODO
    });

    // Spaces the caller belongs to, with the caller's signed balance in each
    //
    //Future<SpaceList> listSpaces() async
    test('test listSpaces', () async {
      // TODO
    });

    // Leave (self) or remove a member (owner); the member's balance must be zero
    //
    //Future removeSpaceMember(String spaceId, String memberId) async
    test('test removeSpaceMember', () async {
      // TODO
    });

    // Issue a new invite code and invalidate the old one (owner only)
    //
    //Future<SpaceInvite> rotateSpaceInvite(String spaceId) async
    test('test rotateSpaceInvite', () async {
      // TODO
    });

    // Rename or transfer ownership (owner only)
    //
    //Future<SpaceDetail> updateSpace(String spaceId, UpdateSpaceRequest updateSpaceRequest) async
    test('test updateSpace', () async {
      // TODO
    });

  });
}

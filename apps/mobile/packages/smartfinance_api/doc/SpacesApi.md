# smartfinance_api.api.SpacesApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**addPlaceholderMember**](SpacesApi.md#addplaceholdermember) | **POST** /v1/spaces/{space_id}/members | Add a placeholder member by nickname (owner only)
[**confirmSettlement**](SpacesApi.md#confirmsettlement) | **POST** /v1/spaces/{space_id}/settlements/{settlement_id}:confirm | Receiver confirms the payment (idempotent)
[**createSettlement**](SpacesApi.md#createsettlement) | **POST** /v1/spaces/{space_id}/settlements | Record a payment between two members (pending until the receiver confirms)
[**createSpace**](SpacesApi.md#createspace) | **POST** /v1/spaces | Create a space; the caller becomes owner and an invite code is issued
[**createSpaceExpense**](SpacesApi.md#createspaceexpense) | **POST** /v1/spaces/{space_id}/expenses | Record a shared expense with its split (shares must sum to the total)
[**deleteSpace**](SpacesApi.md#deletespace) | **DELETE** /v1/spaces/{space_id} | Delete the space (owner only; all balances must be zero)
[**deleteSpaceExpense**](SpacesApi.md#deletespaceexpense) | **DELETE** /v1/spaces/{space_id}/expenses/{expense_id} | Soft-delete an expense (its creator or the owner)
[**getSettlementPlan**](SpacesApi.md#getsettlementplan) | **GET** /v1/spaces/{space_id}/settlement-plan | Suggested transfers that zero all balances (greedy, at most n-1 transfers)
[**getSpace**](SpacesApi.md#getspace) | **GET** /v1/spaces/{space_id} | Space detail with members, balances and the first page of expenses (404 for non-members)
[**joinSpace**](SpacesApi.md#joinspace) | **POST** /v1/spaces/join | Join with an invite code, optionally claiming a placeholder member
[**listSpaceExpenses**](SpacesApi.md#listspaceexpenses) | **GET** /v1/spaces/{space_id}/expenses | Expenses, newest first, cursor-paginated (50 per page)
[**listSpaces**](SpacesApi.md#listspaces) | **GET** /v1/spaces | Spaces the caller belongs to, with the caller&#39;s signed balance in each
[**removeSpaceMember**](SpacesApi.md#removespacemember) | **DELETE** /v1/spaces/{space_id}/members/{member_id} | Leave (self) or remove a member (owner); the member&#39;s balance must be zero
[**rotateSpaceInvite**](SpacesApi.md#rotatespaceinvite) | **POST** /v1/spaces/{space_id}/invite-code:rotate | Issue a new invite code and invalidate the old one (owner only)
[**updateSpace**](SpacesApi.md#updatespace) | **PATCH** /v1/spaces/{space_id} | Rename or transfer ownership (owner only)


# **addPlaceholderMember**
> SpaceMember addPlaceholderMember(spaceId, addPlaceholderRequest)

Add a placeholder member by nickname (owner only)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final AddPlaceholderRequest addPlaceholderRequest = {"nickname":"رضا"}; // AddPlaceholderRequest | 

try {
    final response = api.addPlaceholderMember(spaceId, addPlaceholderRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->addPlaceholderMember: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **spaceId** | **String**|  | 
 **addPlaceholderRequest** | [**AddPlaceholderRequest**](AddPlaceholderRequest.md)|  | 

### Return type

[**SpaceMember**](SpaceMember.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **confirmSettlement**
> Settlement confirmSettlement(spaceId, settlementId)

Receiver confirms the payment (idempotent)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final String settlementId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    final response = api.confirmSettlement(spaceId, settlementId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->confirmSettlement: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **spaceId** | **String**|  | 
 **settlementId** | **String**|  | 

### Return type

[**Settlement**](Settlement.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createSettlement**
> Settlement createSettlement(idempotencyKey, spaceId, createSettlementRequest)

Record a payment between two members (pending until the receiver confirms)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String idempotencyKey = idempotencyKey_example; // String | 
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final CreateSettlementRequest createSettlementRequest = {"from_member_id":"0193b000-0000-7000-8000-0000000000a3","to_member_id":"0193b000-0000-7000-8000-0000000000a1","amount":{"amount_minor":"1200000","currency":"IRR"},"method":"card_to_card"}; // CreateSettlementRequest | 

try {
    final response = api.createSettlement(idempotencyKey, spaceId, createSettlementRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->createSettlement: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **idempotencyKey** | **String**|  | 
 **spaceId** | **String**|  | 
 **createSettlementRequest** | [**CreateSettlementRequest**](CreateSettlementRequest.md)|  | 

### Return type

[**Settlement**](Settlement.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createSpace**
> SpaceDetail createSpace(idempotencyKey, createSpaceRequest)

Create a space; the caller becomes owner and an invite code is issued

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String idempotencyKey = idempotencyKey_example; // String | 
final CreateSpaceRequest createSpaceRequest = {"name":"سفر شمال","my_nickname":"شما"}; // CreateSpaceRequest | 

try {
    final response = api.createSpace(idempotencyKey, createSpaceRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->createSpace: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **idempotencyKey** | **String**|  | 
 **createSpaceRequest** | [**CreateSpaceRequest**](CreateSpaceRequest.md)|  | 

### Return type

[**SpaceDetail**](SpaceDetail.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createSpaceExpense**
> SpaceExpense createSpaceExpense(idempotencyKey, spaceId, createSpaceExpenseRequest)

Record a shared expense with its split (shares must sum to the total)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String idempotencyKey = idempotencyKey_example; // String | 
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final CreateSpaceExpenseRequest createSpaceExpenseRequest = {"description":"ویلا و اقامتگاه (۲ شب)","total":{"amount_minor":"6000000","currency":"IRR"},"paid_by_member_id":"0193b000-0000-7000-8000-0000000000a1","occurred_at":"2026-11-10T18:00:00Z","split_type":"equal","participants":[{"member_id":"0193b000-0000-7000-8000-0000000000a1"},{"member_id":"0193b000-0000-7000-8000-0000000000a2"},{"member_id":"0193b000-0000-7000-8000-0000000000a3"},{"member_id":"0193b000-0000-7000-8000-0000000000a4"}]}; // CreateSpaceExpenseRequest | 

try {
    final response = api.createSpaceExpense(idempotencyKey, spaceId, createSpaceExpenseRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->createSpaceExpense: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **idempotencyKey** | **String**|  | 
 **spaceId** | **String**|  | 
 **createSpaceExpenseRequest** | [**CreateSpaceExpenseRequest**](CreateSpaceExpenseRequest.md)|  | 

### Return type

[**SpaceExpense**](SpaceExpense.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deleteSpace**
> deleteSpace(spaceId)

Delete the space (owner only; all balances must be zero)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    api.deleteSpace(spaceId);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->deleteSpace: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **spaceId** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deleteSpaceExpense**
> deleteSpaceExpense(spaceId, expenseId)

Soft-delete an expense (its creator or the owner)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final String expenseId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    api.deleteSpaceExpense(spaceId, expenseId);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->deleteSpaceExpense: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **spaceId** | **String**|  | 
 **expenseId** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getSettlementPlan**
> SettlementPlan getSettlementPlan(spaceId)

Suggested transfers that zero all balances (greedy, at most n-1 transfers)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    final response = api.getSettlementPlan(spaceId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->getSettlementPlan: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **spaceId** | **String**|  | 

### Return type

[**SettlementPlan**](SettlementPlan.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getSpace**
> SpaceDetail getSpace(spaceId)

Space detail with members, balances and the first page of expenses (404 for non-members)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    final response = api.getSpace(spaceId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->getSpace: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **spaceId** | **String**|  | 

### Return type

[**SpaceDetail**](SpaceDetail.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **joinSpace**
> SpaceDetail joinSpace(joinSpaceRequest)

Join with an invite code, optionally claiming a placeholder member

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final JoinSpaceRequest joinSpaceRequest = {"invite_code":"7KQ2M9XA","nickname":"رضا","claim_member_id":"0193b000-0000-7000-8000-0000000000a3"}; // JoinSpaceRequest | 

try {
    final response = api.joinSpace(joinSpaceRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->joinSpace: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **joinSpaceRequest** | [**JoinSpaceRequest**](JoinSpaceRequest.md)|  | 

### Return type

[**SpaceDetail**](SpaceDetail.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listSpaceExpenses**
> SpaceExpensePage listSpaceExpenses(spaceId, cursor)

Expenses, newest first, cursor-paginated (50 per page)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final String cursor = cursor_example; // String | 

try {
    final response = api.listSpaceExpenses(spaceId, cursor);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->listSpaceExpenses: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **spaceId** | **String**|  | 
 **cursor** | **String**|  | [optional] 

### Return type

[**SpaceExpensePage**](SpaceExpensePage.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listSpaces**
> SpaceList listSpaces()

Spaces the caller belongs to, with the caller's signed balance in each

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();

try {
    final response = api.listSpaces();
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->listSpaces: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**SpaceList**](SpaceList.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **removeSpaceMember**
> removeSpaceMember(spaceId, memberId)

Leave (self) or remove a member (owner); the member's balance must be zero

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final String memberId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    api.removeSpaceMember(spaceId, memberId);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->removeSpaceMember: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **spaceId** | **String**|  | 
 **memberId** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **rotateSpaceInvite**
> SpaceInvite rotateSpaceInvite(spaceId)

Issue a new invite code and invalidate the old one (owner only)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    final response = api.rotateSpaceInvite(spaceId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->rotateSpaceInvite: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **spaceId** | **String**|  | 

### Return type

[**SpaceInvite**](SpaceInvite.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updateSpace**
> SpaceDetail updateSpace(spaceId, updateSpaceRequest)

Rename or transfer ownership (owner only)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSpacesApi();
final String spaceId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final UpdateSpaceRequest updateSpaceRequest = {"name":"سفر شمال و رامسر"}; // UpdateSpaceRequest | 

try {
    final response = api.updateSpace(spaceId, updateSpaceRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SpacesApi->updateSpace: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **spaceId** | **String**|  | 
 **updateSpaceRequest** | [**UpdateSpaceRequest**](UpdateSpaceRequest.md)|  | 

### Return type

[**SpaceDetail**](SpaceDetail.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)


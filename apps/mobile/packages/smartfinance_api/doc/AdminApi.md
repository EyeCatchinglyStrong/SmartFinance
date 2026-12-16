# smartfinance_api.api.AdminApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**adminChangePassword**](AdminApi.md#adminchangepassword) | **POST** /admin/v1/auth/password | Change the admin password (required after a one-time password)
[**adminCreateDraft**](AdminApi.md#admincreatedraft) | **POST** /admin/v1/template-drafts | Create a draft from an active template, a proposal, or empty (new bank format)
[**adminDeleteDraft**](AdminApi.md#admindeletedraft) | **DELETE** /admin/v1/template-drafts/{draft_id} | Discard the draft
[**adminGetDraft**](AdminApi.md#admingetdraft) | **GET** /admin/v1/template-drafts/{draft_id} | Draft detail
[**adminListBundles**](AdminApi.md#adminlistbundles) | **GET** /admin/v1/bundles | Published bundle history (version, hash, key id, publisher, time)
[**adminListDrafts**](AdminApi.md#adminlistdrafts) | **GET** /admin/v1/template-drafts | Open template drafts
[**adminListProposals**](AdminApi.md#adminlistproposals) | **GET** /admin/v1/proposals | Open AI template proposals (clusters with &gt;&#x3D; 3 devices)
[**adminListTemplates**](AdminApi.md#adminlisttemplates) | **GET** /admin/v1/templates | Templates of the active bundle with aggregate health (k &gt;&#x3D; 5 devices for match rates)
[**adminLogin**](AdminApi.md#adminlogin) | **POST** /admin/v1/auth/login | Email + password + TOTP sign-in. Sets the refresh cookie; returns a 10-minute admin access token.
[**adminLogout**](AdminApi.md#adminlogout) | **POST** /admin/v1/auth/logout | Revoke the refresh family and clear the cookie
[**adminProposalSamples**](AdminApi.md#adminproposalsamples) | **GET** /admin/v1/proposals/{proposal_id}/samples | Representative skeletons for the proposal&#39;s cluster (placeholders only)
[**adminPublishBundle**](AdminApi.md#adminpublishbundle) | **POST** /admin/v1/bundles:publish | Validate, sign (Ed25519) and publish bundle N+1 from the active bundle plus drafts. Requires catalog_publisher and a fresh TOTP.
[**adminQuality**](AdminApi.md#adminquality) | **GET** /admin/v1/quality | Aggregate classification quality, latency and cost (INV-9)
[**adminRefresh**](AdminApi.md#adminrefresh) | **POST** /admin/v1/auth/refresh | Rotate the refresh cookie and issue a new access token
[**adminRejectProposal**](AdminApi.md#adminrejectproposal) | **POST** /admin/v1/proposals/{proposal_id}:reject | Reject with a reason; mutes the cluster for 30 days
[**adminTestDraft**](AdminApi.md#admintestdraft) | **POST** /admin/v1/template-drafts/{draft_id}:test | Run the Go validator (RE2 compile, size limit, fixtures, taxonomy ids) and cluster samples against the draft
[**adminUpdateDraft**](AdminApi.md#adminupdatedraft) | **PUT** /admin/v1/template-drafts/{draft_id} | Save the draft YAML (optimistic concurrency via version)
[**getAdminStats**](AdminApi.md#getadminstats) | **GET** /admin/v1/stats | Aggregate counts only (no per-user data, INV-9). Requires role&#x3D;admin, aud&#x3D;admin.


# **adminChangePassword**
> adminChangePassword(adminPasswordChange)

Change the admin password (required after a one-time password)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();
final AdminPasswordChange adminPasswordChange = ; // AdminPasswordChange | 

try {
    api.adminChangePassword(adminPasswordChange);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminChangePassword: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **adminPasswordChange** | [**AdminPasswordChange**](AdminPasswordChange.md)|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminCreateDraft**
> TemplateDraft adminCreateDraft(createDraftRequest)

Create a draft from an active template, a proposal, or empty (new bank format)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();
final CreateDraftRequest createDraftRequest = {"source":"proposal","proposal_id":"0193d000-0000-7000-8000-000000000301"}; // CreateDraftRequest | 

try {
    final response = api.adminCreateDraft(createDraftRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminCreateDraft: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **createDraftRequest** | [**CreateDraftRequest**](CreateDraftRequest.md)|  | 

### Return type

[**TemplateDraft**](TemplateDraft.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminDeleteDraft**
> adminDeleteDraft(draftId)

Discard the draft

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();
final String draftId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    api.adminDeleteDraft(draftId);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminDeleteDraft: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **draftId** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminGetDraft**
> TemplateDraft adminGetDraft(draftId)

Draft detail

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();
final String draftId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    final response = api.adminGetDraft(draftId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminGetDraft: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **draftId** | **String**|  | 

### Return type

[**TemplateDraft**](TemplateDraft.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminListBundles**
> AdminListBundles200Response adminListBundles()

Published bundle history (version, hash, key id, publisher, time)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();

try {
    final response = api.adminListBundles();
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminListBundles: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**AdminListBundles200Response**](AdminListBundles200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminListDrafts**
> AdminListDrafts200Response adminListDrafts()

Open template drafts

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();

try {
    final response = api.adminListDrafts();
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminListDrafts: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**AdminListDrafts200Response**](AdminListDrafts200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminListProposals**
> AdminListProposals200Response adminListProposals()

Open AI template proposals (clusters with >= 3 devices)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();

try {
    final response = api.adminListProposals();
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminListProposals: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**AdminListProposals200Response**](AdminListProposals200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminListTemplates**
> AdminTemplateList adminListTemplates()

Templates of the active bundle with aggregate health (k >= 5 devices for match rates)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();

try {
    final response = api.adminListTemplates();
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminListTemplates: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**AdminTemplateList**](AdminTemplateList.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminLogin**
> AdminSession adminLogin(adminLoginRequest)

Email + password + TOTP sign-in. Sets the refresh cookie; returns a 10-minute admin access token.

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();
final AdminLoginRequest adminLoginRequest = {"email":"operator@example.com","password":"correct horse battery staple","totp":"492039"}; // AdminLoginRequest | 

try {
    final response = api.adminLogin(adminLoginRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminLogin: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **adminLoginRequest** | [**AdminLoginRequest**](AdminLoginRequest.md)|  | 

### Return type

[**AdminSession**](AdminSession.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminLogout**
> adminLogout()

Revoke the refresh family and clear the cookie

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();

try {
    api.adminLogout();
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminLogout: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminProposalSamples**
> AdminProposalSamples200Response adminProposalSamples(proposalId)

Representative skeletons for the proposal's cluster (placeholders only)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();
final String proposalId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    final response = api.adminProposalSamples(proposalId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminProposalSamples: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **proposalId** | **String**|  | 

### Return type

[**AdminProposalSamples200Response**](AdminProposalSamples200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminPublishBundle**
> BundleInfo adminPublishBundle(publishBundleRequest)

Validate, sign (Ed25519) and publish bundle N+1 from the active bundle plus drafts. Requires catalog_publisher and a fresh TOTP.

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();
final PublishBundleRequest publishBundleRequest = {"draft_ids":["0193d000-0000-7000-8000-000000000401"],"totp":"118204","expected_active_version":42}; // PublishBundleRequest | 

try {
    final response = api.adminPublishBundle(publishBundleRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminPublishBundle: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **publishBundleRequest** | [**PublishBundleRequest**](PublishBundleRequest.md)|  | 

### Return type

[**BundleInfo**](BundleInfo.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminQuality**
> QualityStats adminQuality(window)

Aggregate classification quality, latency and cost (INV-9)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();
final String window = window_example; // String | 

try {
    final response = api.adminQuality(window);
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminQuality: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **window** | **String**|  | [optional] [default to '24h']

### Return type

[**QualityStats**](QualityStats.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminRefresh**
> AdminSession adminRefresh()

Rotate the refresh cookie and issue a new access token

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();

try {
    final response = api.adminRefresh();
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminRefresh: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**AdminSession**](AdminSession.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminRejectProposal**
> adminRejectProposal(proposalId, adminRejectProposalRequest)

Reject with a reason; mutes the cluster for 30 days

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();
final String proposalId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final AdminRejectProposalRequest adminRejectProposalRequest = ; // AdminRejectProposalRequest | 

try {
    api.adminRejectProposal(proposalId, adminRejectProposalRequest);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminRejectProposal: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **proposalId** | **String**|  | 
 **adminRejectProposalRequest** | [**AdminRejectProposalRequest**](AdminRejectProposalRequest.md)|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminTestDraft**
> DraftTestResult adminTestDraft(draftId)

Run the Go validator (RE2 compile, size limit, fixtures, taxonomy ids) and cluster samples against the draft

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();
final String draftId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    final response = api.adminTestDraft(draftId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminTestDraft: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **draftId** | **String**|  | 

### Return type

[**DraftTestResult**](DraftTestResult.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminUpdateDraft**
> TemplateDraft adminUpdateDraft(draftId, updateDraftRequest)

Save the draft YAML (optimistic concurrency via version)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();
final String draftId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final UpdateDraftRequest updateDraftRequest = ; // UpdateDraftRequest | 

try {
    final response = api.adminUpdateDraft(draftId, updateDraftRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->adminUpdateDraft: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **draftId** | **String**|  | 
 **updateDraftRequest** | [**UpdateDraftRequest**](UpdateDraftRequest.md)|  | 

### Return type

[**TemplateDraft**](TemplateDraft.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getAdminStats**
> AdminStats getAdminStats()

Aggregate counts only (no per-user data, INV-9). Requires role=admin, aud=admin.

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAdminApi();

try {
    final response = api.getAdminStats();
    print(response);
} on DioException catch (e) {
    print('Exception when calling AdminApi->getAdminStats: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**AdminStats**](AdminStats.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)


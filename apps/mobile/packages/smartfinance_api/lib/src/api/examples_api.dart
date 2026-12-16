//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

import 'dart:async';

import 'package:built_value/json_object.dart';
import 'package:built_value/serializer.dart';
import 'package:dio/dio.dart';

import 'package:smartfinance_api/src/model/allocate_money_request.dart';
import 'package:smartfinance_api/src/model/allocate_money_response.dart';
import 'package:smartfinance_api/src/model/problem.dart';

class ExamplesApi {

  final Dio _dio;

  final Serializers _serializers;

  const ExamplesApi(this._dio, this._serializers);

  /// Split an amount into parts by integer ratios
  /// Copy-from reference for new endpoints. Exercises Receive[T] binding, validation, a use case, the Money kernel, and localized problem documents. Only routed when APP_ENV is not &#x60;production&#x60;. 
  ///
  /// Parameters:
  /// * [allocateMoneyRequest] 
  /// * [acceptLanguage] - Preferred language for problem documents. `fa` (default) or `en`.
  /// * [xRequestId] - Caller-supplied correlation ID. Replaced if it does not match the pattern.
  /// * [cancelToken] - A [CancelToken] that can be used to cancel the operation
  /// * [headers] - Can be used to add additional headers to the request
  /// * [extras] - Can be used to add flags to the request
  /// * [validateStatus] - A [ValidateStatus] callback that can be used to determine request success based on the HTTP status of the response
  /// * [onSendProgress] - A [ProgressCallback] that can be used to get the send progress
  /// * [onReceiveProgress] - A [ProgressCallback] that can be used to get the receive progress
  ///
  /// Returns a [Future] containing a [Response] with a [AllocateMoneyResponse] as data
  /// Throws [DioException] if API call or serialization fails
  Future<Response<AllocateMoneyResponse>> allocateMoneyExample({ 
    required AllocateMoneyRequest allocateMoneyRequest,
    String? acceptLanguage,
    String? xRequestId,
    CancelToken? cancelToken,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? extra,
    ValidateStatus? validateStatus,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    final _path = r'/v1/_examples/money:allocate';
    final _options = Options(
      method: r'POST',
      headers: <String, dynamic>{
        if (acceptLanguage != null) r'Accept-Language': acceptLanguage,
        if (xRequestId != null) r'X-Request-Id': xRequestId,
        ...?headers,
      },
      extra: <String, dynamic>{
        'secure': <Map<String, String>>[],
        ...?extra,
      },
      contentType: 'application/json',
      validateStatus: validateStatus,
    );

    dynamic _bodyData;

    try {
      const _type = FullType(AllocateMoneyRequest);
      _bodyData = _serializers.serialize(allocateMoneyRequest, specifiedType: _type);

    } catch(error, stackTrace) {
      throw DioException(
         requestOptions: _options.compose(
          _dio.options,
          _path,
        ),
        type: DioExceptionType.unknown,
        error: error,
        stackTrace: stackTrace,
      );
    }

    final _response = await _dio.request<Object>(
      _path,
      data: _bodyData,
      options: _options,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );

    AllocateMoneyResponse? _responseData;

    try {
      final rawResponse = _response.data;
      _responseData = rawResponse == null ? null : _serializers.deserialize(
        rawResponse,
        specifiedType: const FullType(AllocateMoneyResponse),
      ) as AllocateMoneyResponse;

    } catch (error, stackTrace) {
      throw DioException(
        requestOptions: _response.requestOptions,
        response: _response,
        type: DioExceptionType.unknown,
        error: error,
        stackTrace: stackTrace,
      );
    }

    return Response<AllocateMoneyResponse>(
      data: _responseData,
      headers: _response.headers,
      isRedirect: _response.isRedirect,
      requestOptions: _response.requestOptions,
      redirects: _response.redirects,
      statusCode: _response.statusCode,
      statusMessage: _response.statusMessage,
      extra: _response.extra,
    );
  }

}

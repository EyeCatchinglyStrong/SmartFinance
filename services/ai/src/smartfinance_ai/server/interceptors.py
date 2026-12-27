"""Server interceptors: the caller's ids for every log line, then one span per unary RPC."""

from collections.abc import Awaitable, Callable
from typing import TYPE_CHECKING, Any

import grpc
from opentelemetry.context import attach
from opentelemetry.trace import Span, SpanKind

from smartfinance_ai.observability.request_context import REQUEST_ID_HEADER, bind_request_id
from smartfinance_ai.observability.tracing import extract_context, mark_failed, span

if TYPE_CHECKING:  # generic only in the stubs
    _Handler = grpc.RpcMethodHandler[Any, Any]

# Probes every few seconds, and nothing in them to look at.
_UNTRACED_PREFIX = "/grpc.health."

# OpenTelemetry's rule for a server: these mean the service failed, not the request.
_SERVER_FAULTS = {
    code.value[0]: code.name
    for code in (
        grpc.StatusCode.UNKNOWN,
        grpc.StatusCode.DEADLINE_EXCEEDED,
        grpc.StatusCode.UNIMPLEMENTED,
        grpc.StatusCode.INTERNAL,
        grpc.StatusCode.UNAVAILABLE,
        grpc.StatusCode.DATA_LOSS,
    )
}


def _record_status(current: Span, code: int) -> None:
    current.set_attribute("rpc.grpc.status_code", code)
    if code in _SERVER_FAULTS:
        mark_failed(current, _SERVER_FAULTS[code])


def _code_of(context: grpc.aio.ServicerContext[Any, Any]) -> int:
    code: grpc.StatusCode | int | None = context.code()
    if isinstance(code, grpc.StatusCode):
        return int(code.value[0])
    return int(code or 0)  # the C core reports a plain int, None until one is set


def _metadata(details: grpc.HandlerCallDetails, *names: str) -> dict[str, str]:
    return {
        key: value
        for key, value in details.invocation_metadata or ()
        if key in names and isinstance(value, str)
    }


class RequestContextInterceptor(grpc.aio.ServerInterceptor):  # type: ignore[type-arg]
    """Binds the request id and the caller's trace to the RPC's task. First in the list.

    Nothing is unbound afterwards, on purpose. The task ends with the RPC, and the last to
    log in it is grpc itself, about an exception that got past every handler: that line
    needs the ids most.
    """

    async def intercept_service(
        self,
        continuation: Callable[[grpc.HandlerCallDetails], Awaitable["_Handler"]],
        handler_call_details: grpc.HandlerCallDetails,
    ) -> "_Handler":
        metadata = _metadata(handler_call_details, REQUEST_ID_HEADER, "traceparent", "tracestate")
        bind_request_id(metadata.get(REQUEST_ID_HEADER, ""))
        attach(extract_context(metadata))
        return await continuation(handler_call_details)


class TracingInterceptor(grpc.aio.ServerInterceptor):  # type: ignore[type-arg]
    async def intercept_service(
        self,
        continuation: Callable[[grpc.HandlerCallDetails], Awaitable["_Handler"]],
        handler_call_details: grpc.HandlerCallDetails,
    ) -> "_Handler":
        handler = await continuation(handler_call_details)
        method: str = handler_call_details.method
        if handler is None or handler.unary_unary is None or method.startswith(_UNTRACED_PREFIX):
            return handler

        behaviour: Any = handler.unary_unary
        name = method.lstrip("/")
        service, _, rpc = name.rpartition("/")
        attributes = {"rpc.system": "grpc", "rpc.service": service, "rpc.method": rpc}
        carrier = _metadata(handler_call_details, "traceparent", "tracestate")

        async def traced(request: Any, context: grpc.aio.ServicerContext[Any, Any]) -> Any:
            with span(
                name,
                kind=SpanKind.SERVER,
                attributes=attributes,
                context=extract_context(carrier),
                expected=(grpc.aio.AbortError,),
            ) as current:
                try:
                    response = await behaviour(request, context)
                except grpc.aio.AbortError:
                    _record_status(current, _code_of(context))
                    raise
                except Exception:
                    current.set_attribute("rpc.grpc.status_code", grpc.StatusCode.UNKNOWN.value[0])
                    raise
                _record_status(current, _code_of(context))
                return response

        return grpc.unary_unary_rpc_method_handler(
            traced,
            request_deserializer=handler.request_deserializer,
            response_serializer=handler.response_serializer,
        )

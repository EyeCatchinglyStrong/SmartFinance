"""Guards on the generated gRPC contract (proto/smartfinance/ai/v1).

These catch accidental contract drift in code review: renamed RPCs, enums without an
UNSPECIFIED zero value, and lost field presence.
"""

import pytest
from google.protobuf.descriptor import EnumDescriptor, FileDescriptor

from smartfinance.ai.v1 import (
    classifier_pb2,
    classifier_pb2_grpc,
    knowledge_pb2,
    knowledge_pb2_grpc,
    types_pb2,
)

FILES: list[FileDescriptor] = [
    types_pb2.DESCRIPTOR,
    classifier_pb2.DESCRIPTOR,
    knowledge_pb2.DESCRIPTOR,
]


def _all_enums() -> list[EnumDescriptor]:
    enums: list[EnumDescriptor] = []
    for file in FILES:
        enums.extend(file.enum_types_by_name.values())
        for message in file.message_types_by_name.values():
            enums.extend(message.enum_types)
    return enums


def test_all_files_share_the_versioned_package() -> None:
    assert {f.package for f in FILES} == {"smartfinance.ai.v1"}


@pytest.mark.parametrize("enum", _all_enums(), ids=lambda e: e.name)
def test_every_enum_has_unspecified_zero_value(enum: EnumDescriptor) -> None:
    zero = enum.values_by_number[0]
    assert zero.name.endswith("_UNSPECIFIED")


def test_classifier_service_shape() -> None:
    service = classifier_pb2.DESCRIPTOR.services_by_name["ClassifierService"]
    method = service.methods_by_name["Classify"]

    assert method.input_type.name == "ClassifyRequest"
    assert method.output_type.name == "ClassifyResponse"
    assert hasattr(classifier_pb2_grpc, "ClassifierServiceServicer")


def test_knowledge_service_shape() -> None:
    service = knowledge_pb2.DESCRIPTOR.services_by_name["KnowledgeService"]

    assert "GetDictionaryDelta" in service.methods_by_name
    assert hasattr(knowledge_pb2_grpc, "KnowledgeServiceServicer")


def test_admin_service_shape() -> None:
    service = knowledge_pb2.DESCRIPTOR.services_by_name["KnowledgeAdminService"]

    assert set(service.methods_by_name) == {"ListConflicts", "ResolveConflict", "RevertPromotion"}
    assert hasattr(knowledge_pb2_grpc, "KnowledgeAdminServiceServicer")


def test_classify_request_roundtrip() -> None:
    request = classifier_pb2.ClassifyRequest(
        items=[
            classifier_pb2.ClassifyItem(
                item_id="t1",
                merchant_text="اسنپ",
                direction=types_pb2.DIRECTION_DEBIT,
                amount_bucket=5,
                bank_id="bank-melli",
                transaction_type=types_pb2.TRANSACTION_TYPE_PURCHASE,
                channel=types_pb2.CHANNEL_SMS,
                locale="fa-IR",
            )
        ],
        taxonomy_version=1,
        request_id="req-1",
    )

    decoded = classifier_pb2.ClassifyRequest.FromString(request.SerializeToString())

    assert decoded == request
    assert decoded.items[0].merchant_text == "اسنپ"


def test_amount_bucket_distinguishes_absent_from_zero() -> None:
    absent = classifier_pb2.ClassifyItem(item_id="a")
    zero = classifier_pb2.ClassifyItem(item_id="b", amount_bucket=0)

    assert not absent.HasField("amount_bucket")
    assert zero.HasField("amount_bucket")


def test_request_carries_no_user_identity() -> None:
    """INV-1/INV-2: the AI service must stay user-agnostic by construction."""
    forbidden = {"user_id", "device_id", "account_number", "card_number", "balance", "raw_text"}
    for file in FILES:
        for message in file.message_types_by_name.values():
            assert forbidden.isdisjoint(message.fields_by_name), message.full_name

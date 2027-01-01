"""End-to-end check of the deployed image, from the outside, the way core uses it.

`make e2e` starts ai-api and ai-worker from the real image next to real Postgres, Redis,
and RabbitMQ, then runs this. Exits non-zero on the first thing that does not hold.
"""

import asyncio
import base64
import hashlib
import json
import subprocess
import sys
import time
import urllib.request
import uuid
from collections.abc import Awaitable, Callable
from typing import Any

import aio_pika
import grpc
from aio_pika.abc import AbstractChannel, AbstractQueue
from grpc_health.v1 import health_pb2, health_pb2_grpc

from smartfinance.ai.v1 import (
    admin_pb2,
    admin_pb2_grpc,
    classifier_pb2,
    classifier_pb2_grpc,
    knowledge_pb2,
    knowledge_pb2_grpc,
    types_pb2,
)

GRPC_TARGET = "127.0.0.1:50061"
API_METRICS = "http://127.0.0.1:59100/metrics"
WORKER_METRICS = "http://127.0.0.1:59101/metrics"
RABBITMQ_URL = "amqp://guest:guest@127.0.0.1:55672/"
COMPOSE = ("docker", "compose", "-f", "docker-compose.test.yml", "-p", "smartfinance-ai-test")

CARD = "6037 9912 3456 7893"


def step(message: str) -> None:
    print(f"ok  {message}", flush=True)


def check(condition: object, message: str) -> None:
    if not condition:
        raise AssertionError(message)


async def until(what: str, probe: Callable[[], Awaitable[Any]], timeout_s: float = 60.0) -> Any:
    deadline = asyncio.get_running_loop().time() + timeout_s
    last: BaseException | None = None
    while asyncio.get_running_loop().time() < deadline:
        try:
            result = await probe()
            if result:
                return result
        except grpc.aio.AioRpcError as exc:
            last = exc
        await asyncio.sleep(0.5)
    raise AssertionError(f"timed out waiting for {what}; last error: {last}")


def _metric(url: str, name: str) -> float:
    """Sum of a metric across its label sets."""
    with urllib.request.urlopen(url, timeout=5) as response:  # noqa: S310 - fixed local URL
        body = response.read().decode()
    total = 0.0
    for line in body.splitlines():
        if line.startswith(name) and not line.startswith("#"):
            total += float(line.rsplit(" ", 1)[1])
    return total


def _contributor(who: str) -> str:
    """The HMAC as core puts it in an event: 32 bytes, base64."""
    return base64.b64encode(hashlib.sha256(who.encode()).digest()).decode()


def _item(item_id: str, text: str) -> classifier_pb2.ClassifyItem:
    return classifier_pb2.ClassifyItem(
        item_id=item_id, merchant_text=text, direction=types_pb2.DIRECTION_DEBIT
    )


async def _publish(channel: AbstractChannel, event_type: str, data: dict[str, Any]) -> None:
    body = {
        "specversion": "1.0",
        "id": str(uuid.uuid4()),
        "source": "e2e",
        "type": event_type,
        "data": data,
    }
    exchange = await channel.get_exchange("sf.events")
    await exchange.publish(
        aio_pika.Message(json.dumps(body, ensure_ascii=False).encode()), routing_key=event_type
    )


async def _next_of(observer: AbstractQueue, event_type: str, timeout_s: float = 90.0) -> Any:
    deadline = asyncio.get_running_loop().time() + timeout_s
    while asyncio.get_running_loop().time() < deadline:
        message = await observer.get(fail=False)
        if message is None:
            await asyncio.sleep(0.1)
            continue
        await message.ack()
        body = json.loads(message.body)
        if body.get("type") == event_type:
            return body
    raise AssertionError(f"no {event_type} event")


async def service_checks(llm: bool) -> None:
    async with grpc.aio.insecure_channel(GRPC_TARGET) as channel:
        health = health_pb2_grpc.HealthStub(channel)

        async def serving() -> bool:
            response = await health.Check(health_pb2.HealthCheckRequest(service=""))
            return bool(response.status == health_pb2.HealthCheckResponse.SERVING)

        await until("ai-api to serve", serving, 120)
        step("gRPC health reports SERVING")

        classifier = classifier_pb2_grpc.ClassifierServiceStub(channel)
        known, leaked = (
            await classifier.Classify(
                classifier_pb2.ClassifyRequest(
                    items=[_item("a", "SNAPP"), _item("b", f"SNAPP {CARD}")], taxonomy_version=1
                )
            )
        ).predictions
        check(known.category_id == "transport.ride_hailing", f"known merchant: {known}")
        check(known.level == types_pb2.LEVEL_DICTIONARY, "known merchant answered by dictionary")
        check(leaked.category_id == known.category_id, "PII in the text changes nothing")
        check(CARD not in str(leaked), "PII never comes back")
        step("Classify answers from the dictionary and the PII gate holds")

        (variant,) = (
            await classifier.Classify(
                classifier_pb2.ClassifyRequest(items=[_item("c", "فروشگاههای زنجیره ای رفاه")])
            )
        ).predictions
        check(variant.category_id == "food.groceries", f"spelling variant: {variant}")
        check("multilingual-e5-small" in variant.model_id, f"provenance: {variant.model_id}")
        step(f"real embedding model resolves an unseen variant ({variant.confidence:.2f})")

        knowledge = knowledge_pb2_grpc.KnowledgeServiceStub(channel)
        search = await knowledge.SemanticSearch(
            knowledge_pb2.SemanticSearchRequest(query="کجا قهوه خوردم", limit=3)
        )
        check(search.categories[0].category_id == "food.cafe", f"search: {search}")
        step("SemanticSearch means what the sentence means")

        refused = await knowledge.Answer(
            knowledge_pb2.AnswerRequest(question="پایتخت فرانسه کجاست")
        )
        check(not refused.answered, "out-of-scope question refused")
        answered = await knowledge.Answer(
            knowledge_pb2.AnswerRequest(question="پیامک های بانکی من به سرور فرستاده میشه؟")
        )
        check(answered.answered, f"in-scope question answered: {answered}")
        check(answered.citations[0].doc_id == "privacy-sms", f"cites: {answered.citations}")
        check(answered.extractive != llm, f"llm configured={llm}: {answered}")
        step(f"Answer refuses, then cites its source ({'LLM' if llm else 'extractive'})")

        if llm:
            (unseen,) = (
                await classifier.Classify(
                    classifier_pb2.ClassifyRequest(items=[_item("d", "کتابفروشی شهر کتاب")]),
                    timeout=240,
                )
            ).predictions
            check(unseen.prompt_version.startswith("classify@"), f"provenance: {unseen}")
            step(f"real LLM answered with provenance: {unseen.category_id} ({unseen.model_id})")


async def worker_checks() -> str:
    connection = await aio_pika.connect_robust(RABBITMQ_URL)
    merchant = "کافه " + "".join(chr(ord("a") + int(c, 16)) for c in uuid.uuid4().hex[:10])
    async with connection:
        channel = await connection.channel(publisher_confirms=True)
        exchange = await channel.declare_exchange(
            "sf.events", aio_pika.ExchangeType.TOPIC, durable=True
        )
        observer = await channel.declare_queue(exclusive=True)
        await observer.bind(exchange, "#")

        await _publish(
            channel,
            "classify.job.requested",
            {
                "jobId": "e2e-job",
                "items": [
                    {"itemId": str(n), "merchantText": "SNAPP", "direction": "DIRECTION_DEBIT"}
                    for n in range(120)
                ],
                "taxonomyVersion": 1,
                "allowLlm": False,
            },
        )
        done = await _next_of(observer, "classify.job.completed")
        check(len(done["data"]["predictions"]) == 120, "whole backfill answered")
        step("backfill job round trip through RabbitMQ (120 items)")

        contributors = [_contributor(f"{merchant}{n}") for n in range(5)]
        for contributor in contributors:
            await _publish(
                channel,
                "feedback.submitted",
                {
                    "merchantText": merchant,
                    "toCategoryId": "food.cafe",
                    "contributorHmac": contributor,
                },
            )
        updated = await _next_of(observer, "dictionary.updated")
        version = updated["data"]["dictionaryVersion"]
        check(version > 0, "dictionary version announced")
        step(f"5 votes promoted a merchant, dictionary v{version} announced")

        await _publish(channel, "user.deleted", {"contributorHmac": contributors[0]})

        async def erased() -> bool:
            return _sql("SELECT count(*) FROM ai.votes") == "4"

        await until("the votes of a deleted user to go", erased)
        step("user.deleted erased the votes of that user and nobody else's")

        await exchange.publish(aio_pika.Message(b"garbage"), routing_key="feedback.submitted")
        dlq = await channel.declare_queue("ai.feedback.dlq", durable=True)

        async def dead_lettered() -> bool:
            message = await dlq.get(fail=False)
            if message is None:
                return False
            await message.ack()
            return True

        await until("the dead-letter queue", dead_lettered)
        step("a malformed event went to the dead-letter queue, the worker lives on")
    return merchant


async def promotion_reaches_the_api(merchant: str) -> None:
    async with grpc.aio.insecure_channel(GRPC_TARGET) as channel:
        classifier = classifier_pb2_grpc.ClassifierServiceStub(channel)

        async def promoted() -> bool:
            (prediction,) = (
                await classifier.Classify(
                    classifier_pb2.ClassifyRequest(items=[_item("p", merchant)])
                )
            ).predictions
            return (
                prediction.level == types_pb2.LEVEL_DICTIONARY
                and prediction.category_id == "food.cafe"
            )

        await until("ai-api to pick up the promotion", promoted, 30)
        step("the promotion made in ai-worker is served by ai-api")

        knowledge = knowledge_pb2_grpc.KnowledgeServiceStub(channel)
        delta = await knowledge.GetDictionaryDelta(knowledge_pb2.GetDictionaryDeltaRequest())
        check(any(e.category_id == "food.cafe" for e in delta.entries), "served to devices too")


async def restart_keeps_what_was_learned(merchant: str) -> None:
    subprocess.run([*COMPOSE, "restart", "ai-api"], check=True, capture_output=True)  # noqa: S603
    async with grpc.aio.insecure_channel(GRPC_TARGET) as channel:
        classifier = classifier_pb2_grpc.ClassifierServiceStub(channel)

        async def still_there() -> bool:
            (prediction,) = (
                await classifier.Classify(
                    classifier_pb2.ClassifyRequest(items=[_item("r", merchant)])
                )
            ).predictions
            return prediction.level == types_pb2.LEVEL_DICTIONARY

        await until("ai-api back after restart", still_there, 120)
    step("the promotion survived an ai-api restart")


async def admin_checks(merchant: str) -> None:
    """Decisions made through ai-api reach ai-worker, which only reads them back."""
    connection = await aio_pika.connect_robust(RABBITMQ_URL)
    async with connection, grpc.aio.insecure_channel(GRPC_TARGET) as grpc_channel:
        channel = await connection.channel(publisher_confirms=True)
        exchange = await channel.get_exchange("sf.events")
        observer = await channel.declare_queue(exclusive=True)
        await observer.bind(exchange, "classify.job.completed")
        classifier = classifier_pb2_grpc.ClassifierServiceStub(grpc_channel)
        admin = knowledge_pb2_grpc.KnowledgeAdminServiceStub(grpc_channel)

        async def answer(text: str) -> classifier_pb2.Prediction:
            (prediction,) = (
                await classifier.Classify(classifier_pb2.ClassifyRequest(items=[_item("x", text)]))
            ).predictions
            return prediction

        async def worker_answer(text: str) -> Any:
            job = {"jobId": "e2e", "items": [{"itemId": "1", "merchantText": text}]}
            await _publish(channel, "classify.job.requested", job)
            return (await _next_of(observer, "classify.job.completed"))["data"]["predictions"][0]

        key = (await answer(merchant)).merchant_key
        reverted = await admin.RevertPromotion(
            knowledge_pb2.RevertPromotionRequest(merchant_key=key)
        )
        check(reverted.reverted and reverted.dictionary_version > 0, f"revert: {reverted}")
        check((await answer(merchant)).level != types_pb2.LEVEL_DICTIONARY, "reverted in ai-api")
        again = await admin.RevertPromotion(knowledge_pb2.RevertPromotionRequest(merchant_key=key))
        check(not again.reverted, "repeating a revert does nothing")

        async def worker_saw_revert() -> bool:
            return bool((await worker_answer(merchant))["level"] != "LEVEL_DICTIONARY")

        await until("ai-worker to pick up the revert", worker_saw_revert, 30)
        step("RevertPromotion took effect in ai-api and in ai-worker")

        disputed = "کافه " + "".join(chr(ord("a") + int(c, 16)) for c in uuid.uuid4().hex[:10])
        secrets = [_contributor(f"{disputed}{n}") for n in range(6)]
        for n, contributor in enumerate(secrets):
            to = "food.cafe" if n < 3 else "food.restaurant"
            await _publish(
                channel,
                "feedback.submitted",
                {"merchantText": disputed, "toCategoryId": to, "contributorHmac": contributor},
            )
        disputed_key = (await answer(disputed)).merchant_key

        async def queued() -> Any:
            listed = await admin.ListConflicts(knowledge_pb2.ListConflictsRequest(limit=200))
            found = [c for c in listed.conflicts if c.merchant_key == disputed_key]
            return (found, listed) if found else None

        (conflict,), listed = await until("the conflict queue", queued, 30)
        check(sorted(v.votes for v in conflict.votes) == [3, 3], f"votes: {conflict}")
        wire = listed.SerializeToString()
        raw = [base64.b64decode(s) for s in secrets]
        leaks = [form for r in raw for form in (r, r.hex().encode()) if form in wire]
        check(not leaks, "no contributor on the wire (INV-9)")

        resolved = await admin.ResolveConflict(
            knowledge_pb2.ResolveConflictRequest(
                merchant_key=disputed_key, category_id="food.groceries"
            )
        )
        check(resolved.resolved and resolved.dictionary_version > 0, f"resolve: {resolved}")
        decided = await answer(disputed)
        check(decided.category_id == "food.groceries", f"decision served: {decided}")
        check(decided.level == types_pb2.LEVEL_DICTIONARY, "decision is a dictionary entry")

        async def worker_saw_decision() -> bool:
            # protojson leaves an empty field out: no answer yet has no categoryId at all.
            return bool((await worker_answer(disputed)).get("categoryId") == "food.groceries")

        await until("ai-worker to pick up the decision", worker_saw_decision, 30)
        step("ListConflicts holds only counts, and ResolveConflict reached both roles")


def _sql(query: str) -> str:
    psql = ("psql", "-U", "sf_ai", "-d", "sf_ai_test", "-At", "-c", query)
    return subprocess.run(  # noqa: S603
        [*COMPOSE, "exec", "-T", "postgres", *psql], check=True, capture_output=True, text=True
    ).stdout.strip()


def call_log_checks() -> None:
    def count(where: str) -> int:
        return int(_sql("SELECT count(*) FROM ai.classification_log t WHERE " + where))  # noqa: S608 - fixed

    deadline = time.monotonic() + 30
    while count("merchant_text = 'SNAPP'") < 120:
        check(time.monotonic() < deadline, "the 120 backfill items reached the call log")
        time.sleep(1)
    digits = CARD.replace(" ", "")
    check(count(f"replace(t::text, ' ', '') LIKE '%{digits}%'") == 0, "no card in the call log")
    check(count("merchant_text = 'SNAPP <CARD>'") > 0, "the item with a card is there, redacted")
    check(count("date_trunc('hour', logged_at) <> logged_at") == 0, "times are cut to the hour")
    check(_metric(API_METRICS, "classification_log_entries_total") > 0, "api writes it")
    check(_metric(WORKER_METRICS, "classification_log_entries_total") > 0, "worker writes it")
    step("both roles write the call log, scrubbed and with no precise time")


def metric_checks() -> None:
    check(_metric(API_METRICS, "classify_predictions_total") > 0, "api metrics")
    check(_metric(API_METRICS, "pii_gate_hits_total") > 0, "pii hits counted")
    check(_metric(WORKER_METRICS, "worker_events_total") > 0, "worker metrics")
    check(_metric(WORKER_METRICS, "feedback_outcomes_total") >= 5, "feedback metrics")
    step("Prometheus metrics are served by both roles")


async def induction_checks() -> None:
    """Three devices send one unknown format, and only then an admin sees its structure."""
    async with grpc.aio.insecure_channel(GRPC_TARGET) as channel:
        induction = admin_pb2_grpc.TemplateInductionServiceStub(channel)
        bank = "bank-" + "".join(chr(ord("a") + int(c, 16)) for c in uuid.uuid4().hex[:10])

        def skeleton(device: int, merchant: str) -> admin_pb2.Skeleton:
            text = f"برداشت <AMT> ریال\nفروشگاه {merchant}"
            return admin_pb2.Skeleton(
                bank_id=bank,
                sender_id="E2E",
                skeleton_text=text,
                contributor_hmac=hashlib.sha256(f"{bank}{device}".encode()).digest(),
                skeleton_hash=hashlib.sha256(text.encode()).hexdigest(),
            )

        async def submit(*skeletons: admin_pb2.Skeleton) -> admin_pb2.SubmitSkeletonsResponse:
            return await induction.SubmitSkeletons(
                admin_pb2.SubmitSkeletonsRequest(skeletons=skeletons)
            )

        cluster = hashlib.sha256(f"{bank}\nبرداشت <AMOUNT> | <TEXT>".encode()).hexdigest()[:32]
        request = admin_pb2.ListClusterSamplesRequest(cluster_id=cluster)
        first = await submit(skeleton(1, "لمیز"), skeleton(2, "ویونا"), skeleton(3, CARD))
        check((first.accepted, first.rejected_pii) == (2, 1), f"two kept, one refused: {first}")
        check((await submit(skeleton(1, "لمیز"))).duplicates == 1, "sent before")
        try:
            await induction.ListClusterSamples(request)
        except grpc.aio.AioRpcError as exc:
            check(exc.code() is grpc.StatusCode.NOT_FOUND, f"two devices: {exc.code()}")
        else:
            raise AssertionError("a cluster of two devices is visible")
        await submit(skeleton(3, "رئال"))
        (sample,) = (await induction.ListClusterSamples(request)).samples
        check(sample.device_count == 3, f"three devices: {sample}")
        check(sample.skeleton_text == "برداشت <AMOUNT> ریال\nفروشگاه <TEXT>", f"sample: {sample}")
    step("skeletons are gated, clustered, and shown from the third device on")


async def main() -> int:
    llm = "--llm" in sys.argv
    await service_checks(llm)
    merchant = await worker_checks()
    await promotion_reaches_the_api(merchant)
    metric_checks()
    call_log_checks()
    await restart_keeps_what_was_learned(merchant)
    await admin_checks(merchant)
    await induction_checks()
    print("\nall end-to-end checks passed")
    return 0


if __name__ == "__main__":
    sys.exit(asyncio.run(main()))

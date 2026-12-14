"""payments-api: demo payments service for the platform.

State is kept in memory and no real money moves. The service exists to exercise
the platform end to end: health probes, Prometheus metrics, a non-root
read-only container, and a signed image built by CI.
"""

import os
import time
import uuid
from decimal import Decimal

from fastapi import FastAPI, HTTPException, Request, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest
from pydantic import BaseModel, Field

APP_VERSION = os.getenv("APP_VERSION", "dev")

# Same metric name and labels the platform's PrometheusRule alerts on.
REQUESTS = Counter("http_requests_total", "HTTP requests", ["method", "path", "status"])
LATENCY = Histogram("http_request_duration_seconds", "HTTP request latency", ["method", "path"])
PAYMENTS = Counter("payments_created_total", "Payments accepted", ["currency"])

app = FastAPI(title="payments-api", version=APP_VERSION)

_payments: dict[str, dict] = {}


class PaymentIn(BaseModel):
    amount: Decimal = Field(gt=0, max_digits=12, decimal_places=2)
    currency: str = Field(pattern=r"^[A-Z]{3}$")
    reference: str = Field(min_length=1, max_length=64)


class PaymentOut(PaymentIn):
    id: str
    status: str


@app.middleware("http")
async def record_metrics(request: Request, call_next):
    start = time.perf_counter()
    response = await call_next(request)
    # Use the route template (/payments/{payment_id}), not the raw path,
    # so metric cardinality stays bounded.
    route = request.scope.get("route")
    path = getattr(route, "path", "unmatched")
    LATENCY.labels(request.method, path).observe(time.perf_counter() - start)
    REQUESTS.labels(request.method, path, str(response.status_code)).inc()
    return response


@app.get("/healthz")
def healthz() -> dict:
    return {"status": "ok"}


@app.get("/readyz")
def readyz() -> dict:
    return {"status": "ready", "version": APP_VERSION}


@app.get("/metrics")
def metrics() -> Response:
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)


@app.post("/payments", status_code=201, response_model=PaymentOut)
def create_payment(payment: PaymentIn) -> PaymentOut:
    payment_id = str(uuid.uuid4())
    record = {**payment.model_dump(), "id": payment_id, "status": "accepted"}
    _payments[payment_id] = record
    PAYMENTS.labels(payment.currency).inc()
    return PaymentOut(**record)


@app.get("/payments/{payment_id}", response_model=PaymentOut)
def get_payment(payment_id: str) -> PaymentOut:
    record = _payments.get(payment_id)
    if record is None:
        raise HTTPException(status_code=404, detail="payment not found")
    return PaymentOut(**record)

from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_probes():
    assert client.get("/healthz").json() == {"status": "ok"}
    assert client.get("/readyz").json()["status"] == "ready"


def test_create_and_get_payment():
    created = client.post("/payments", json={"amount": "10.50", "currency": "EUR", "reference": "INV-1"})
    assert created.status_code == 201
    body = created.json()
    assert body["status"] == "accepted"

    fetched = client.get(f"/payments/{body['id']}")
    assert fetched.status_code == 200
    assert fetched.json()["reference"] == "INV-1"


def test_rejects_invalid_payment():
    assert client.post("/payments", json={"amount": "-1", "currency": "EUR", "reference": "x"}).status_code == 422
    assert client.post("/payments", json={"amount": "1", "currency": "euro", "reference": "x"}).status_code == 422


def test_unknown_payment_is_404():
    assert client.get("/payments/does-not-exist").status_code == 404


def test_metrics_use_route_templates():
    client.get("/payments/abc")
    text = client.get("/metrics").text
    assert 'http_requests_total{method="GET",path="/payments/{payment_id}",status="404"}' in text
    assert "payments_created_total" in text

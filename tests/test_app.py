import pytest

from fastapi.testclient import TestClient
from app import main


@pytest.fixture
def client(tmp_path, monkeypatch):
    monkeypatch.setattr(
        main, "DB_PATH", tmp_path / "test.db"
    )

    with TestClient(main.app) as test_client:
        yield test_client


def payload():
    return {
        "title": "VPN connection issue",
        "department": "IT",
        "description": "VPN is not connecting.",
        "priority": "HIGH"
    }


def test_health(client):
    response = client.get("/api/health")
    assert response.status_code == 200
    assert response.json()["status"] == "healthy"


def test_dashboard_page(client):
    response = client.get("/")
    assert response.status_code == 200
    assert "Resolve smarter" in response.text


def test_static_assets(client):
    assert client.get(
        "/static/style.css"
    ).status_code == 200

    assert client.get(
        "/static/app.js"
    ).status_code == 200


def test_create_ticket(client):
    response = client.post(
        "/api/tickets", json=payload()
    )

    assert response.status_code == 201
    assert response.json()["status"] == "OPEN"


def test_list_tickets(client):
    client.post("/api/tickets", json=payload())

    response = client.get("/api/tickets")

    assert response.status_code == 200
    assert len(response.json()) == 1


def test_invalid_priority(client):
    data = payload()
    data["priority"] = "INVALID"

    assert client.post(
        "/api/tickets", json=data
    ).status_code == 422


def test_invalid_department(client):
    data = payload()
    data["department"] = "INVALID"

    assert client.post(
        "/api/tickets", json=data
    ).status_code == 422


def test_invalid_title(client):
    data = payload()
    data["title"] = " "

    assert client.post(
        "/api/tickets", json=data
    ).status_code == 422


def test_resolve_ticket(client):
    ticket = client.post(
        "/api/tickets", json=payload()
    ).json()

    response = client.patch(
        f"/api/tickets/{ticket['id']}/resolve"
    )

    assert response.status_code == 200
    assert response.json()["status"] == "RESOLVED"
    assert response.json()["resolved_at"]


def test_missing_ticket(client):
    assert client.patch(
        "/api/tickets/99999/resolve"
    ).status_code == 404


def test_dashboard_statistics(client):
    ticket = client.post(
        "/api/tickets", json=payload()
    ).json()

    stats = client.get("/api/dashboard").json()

    assert stats["total"] == 1
    assert stats["open"] == 1
    assert stats["high_priority"] == 1

    client.patch(
        f"/api/tickets/{ticket['id']}/resolve"
    )

    stats = client.get("/api/dashboard").json()

    assert stats["resolved"] == 1
    assert stats["open"] == 0
    assert stats["high_priority"] == 0


def test_sql_input_safety(client):
    data = payload()
    data["title"] = "Test'); DROP TABLE tickets;--"

    response = client.post(
        "/api/tickets", json=data
    )

    assert response.status_code == 201
    assert response.json()["title"] == data["title"]

    assert client.get(
        "/api/tickets"
    ).status_code == 200

    assert len(
        client.get("/api/tickets").json()
    ) == 1

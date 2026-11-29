
import uuid
from unittest.mock import MagicMock

import app as chat_app


def test_health(monkeypatch):
    monkeypatch.setenv("GIT_SHA", "test123")

    client = chat_app.app.test_client()
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json["status"] == "ok"
    assert response.json["commit"] == "test123"


def test_invalid_conversation():
    client = chat_app.app.test_client()

    response = client.post("/api/chat", json={
        "conversation_id": "wrong-id",
        "message": "Hello"
})

    assert response.status_code == 400


def test_empty_message():
    client = chat_app.app.test_client()

    response = client.post("/api/chat", json={
        "conversation_id": str(uuid.uuid4()),
        "message": ""
})

    assert response.status_code == 400


def test_chat(monkeypatch):
    # Korvataan tietokanta testiversiolla
    connection = MagicMock()
    cursor = connection.__enter__.return_value.cursor.return_value.__enter__.return_value
    cursor.fetchall.return_value = ()

    monkeypatch.setattr(chat_app, "database", lambda: connection)

    # Korvataan Ollaman vastaus testivastauksella
    model_response = MagicMock()
    model_response.json.return_value = {
        "message": {"content": "Hello from AI"}}

    monkeypatch.setattr(
        chat_app.requests,
        "post",
        lambda *args, **kwargs: model_response)

    chat_id = str(uuid.uuid4())
    client = chat_app.app.test_client()

    response = client.post("/api/chat", json={
        "conversation_id": chat_id,
        "message": "Hello"})

    assert response.status_code == 200
    assert response.json["reply"] == "Hello from AI"

    # Tarkistetaan, että molemmat viestit tallennetaan
    cursor.executemany.assert_called_once()
    saved_messages = cursor.executemany.call_args.args[1]

    assert saved_messages == [
        (chat_id, "user", "Hello"),
        (chat_id, "assistant", "Hello from AI")
    ]

    connection.__enter__.return_value.commit.assert_called_once()

def test_history(monkeypatch):
    connection = MagicMock()
    cursor = connection.__enter__.return_value.cursor.return_value.__enter__.return_value

    cursor.fetchall.return_value = (
        {"role": "assistant", "content": "Hi"},
        {"role": "user", "content": "Hello"})

    monkeypatch.setattr(chat_app, "database", lambda: connection)

    chat_id = str(uuid.uuid4())
    client = chat_app.app.test_client()

    response = client.get("/api/history/" + chat_id)

    assert response.status_code == 200
    assert response.json["messages"] == [
        {"role": "user", "content": "Hello"},
        {"role": "assistant", "content": "Hi"}]


def test_ci_failure_demo():
    actual = 1
    expected = 2
    assert actual == expected

import os
import uuid

import pymysql
import requests
from flask import Flask, jsonify, render_template, request

app = Flask(__name__)

MODEL = "qwen2.5:0.5b-instruct"
OLLAMA_URL = "http://127.0.0.1:11434/api/chat"


def database():
    return pymysql.connect(
        host="127.0.0.1",
        user="week5chat",
        password=os.environ["WEEK5_DB_PASSWORD"],
        database="week5_chat",
        charset="utf8mb4",
        cursorclass=pymysql.cursors.DictCursor,
    )


def valid_conversation_id(value):
    try:
        return str(uuid.UUID(value)) == value
    except (ValueError, AttributeError, TypeError):
        return False


@app.get("/")
def index():
    return render_template("index.html")


@app.get("/health")
def health():
    return jsonify(
        status="ok",
        commit=os.getenv("GIT_SHA", "development"),
    )


@app.get("/api/history/<conversation_id>")
def history(conversation_id):
    if not valid_conversation_id(conversation_id):
        return jsonify(error="Invalid conversation ID"), 400

    with database() as conn, conn.cursor() as cursor:
        cursor.execute(
            """
                SELECT role, content
                FROM messages
                WHERE conversation_id = %s
                ORDER BY id DESC
                LIMIT 100
                """,
            (conversation_id,),
        )
        messages = cursor.fetchall()

    messages = list(reversed(messages))
    return jsonify(messages=messages)


@app.post("/api/chat")
def chat():
    data = request.get_json(silent=True) or {}
    conversation_id = data.get("conversation_id")
    message = data.get("message")

    if not valid_conversation_id(conversation_id):
        return jsonify(error="Invalid conversation ID"), 400

    if not isinstance(message, str) or not message.strip():
        return jsonify(error="Message is required"), 400

    message = message.strip()

    if len(message) > 2000:
        return jsonify(error="Message is too long"), 400

    with database() as conn, conn.cursor() as cursor:
        cursor.execute(
            """
                SELECT role, content
                FROM messages
                WHERE conversation_id = %s
                ORDER BY id DESC
                LIMIT 10
                """,
            (conversation_id,),
        )
        previous_messages = cursor.fetchall()

    previous_messages = list(reversed(previous_messages))

    try:
        response = requests.post(
            OLLAMA_URL,
            json={
                "model": MODEL,
                "messages": previous_messages
                + [{"role": "user", "content": message}],
                "stream": False,
                "options": {"num_predict": 180},
            },
            timeout=120,
        )
        response.raise_for_status()
        answer = response.json()["message"]["content"]

    except (requests.RequestException, KeyError, ValueError):
        return jsonify(error="Model request failed"), 502

    with database() as conn:
        with conn.cursor() as cursor:
            cursor.executemany(
                """
                INSERT INTO messages
                    (conversation_id, role, content)
                VALUES (%s, %s, %s)
                """,
                [
                    (conversation_id, "user", message),
                    (conversation_id, "assistant", answer),
                ],
            )
        conn.commit()

    return jsonify(reply=answer)

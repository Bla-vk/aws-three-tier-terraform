import json
import os
import socket

import boto3
import pymysql
from flask import Flask, jsonify, request

app = Flask(__name__)

DB_HOST = os.environ("DB_HOST")
DB_USER = os.environ("DB_USER")
DB_SECRET_ARN = os.environ("DB_SECRET_ARN")

_credentials = None
_table_ready = False

def get_db_credentials():
  """Read the database login from Secrets Manager once, then reuse it."""
  global _credentials
  if _credentials is None:
    client = boto3.client("secretsmanager")
    secret = client.get_secret_value(SecretId=DB_SECRET_ARN)
    _credentials = json.loads(secret["SecretString"])
  return _credentials


def get_connection():
    """Open a new database connection, refreshing the password once if it was rotated."""
    global _credentials
    for attempt in range(2):
        credentials = get_credentials()
        try:
            return pymysql.connect(
                host=DB_HOST,
                user=credentials["username"],
                password=credentials["password"],
                database=DB_NAME,
                connect_timeout=5,
                cursorclass=pymysql.cursors.DictCursor,
            )
        except pymysql.err.OperationalError as error:
            if error.args[0] == 1045 and attempt == 0:
                _credentials = None
                continue
            raise


def run(query, params=None, fetch=False):
    """Run one query on its own connection and commit it."""
    connection = get_connection()
    try:
        with connection.cursor() as cursor:
            cursor.execute(query, params)
            rows = cursor.fetchall() if fetch else None
        connection.commit()
        return rows
    finally:
        connection.close()


def ensure_table():
    """Create the table if it does not exist. Safe if two servers do it at once."""
    global _table_ready
    if _table_ready:
        return
    run(
        "CREATE TABLE IF NOT EXISTS notes ("
        "id INT AUTO_INCREMENT PRIMARY KEY, "
        "text VARCHAR(500) NOT NULL, "
        "written_by VARCHAR(100) NOT NULL, "
        "created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP)"
    )
    _table_ready = True


@app.errorhandler(pymysql.MySQLError)
def database_error(error):
    return jsonify(error="database unavailable"), 503


@app.get("/health")
def health():
    # Deliberately does not touch the database, so a database problem
    # does not make the load balancer remove every server.
    return jsonify(status="ok")


@app.get("/")
def index():
    try:
        run("SELECT 1")
        database = "ok"
    except Exception:
        database = "unreachable"
    return jsonify(hostname=socket.gethostname(), database=database)


@app.post("/notes")
def add_note():
    data = request.get_json(silent=True) or {}
    text = str(data.get("text", "")).strip()
    if not text or len(text) > 500:
        return jsonify(error="text is required, up to 500 characters"), 400
    ensure_table()
    run(
        "INSERT INTO notes (text, written_by) VALUES (%s, %s)",
        (text, socket.gethostname()),
    )
    return jsonify(status="saved"), 201


@app.get("/notes")
def list_notes():
    ensure_table()
    rows = run(
        "SELECT id, text, written_by, created_at FROM notes ORDER BY id DESC LIMIT 50",
        fetch=True,
    )
    for row in rows:
        row["created_at"] = row["created_at"].isoformat()
    return jsonify(rows)
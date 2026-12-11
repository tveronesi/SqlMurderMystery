import hmac
import os
import secrets
import sqlite3
from contextlib import contextmanager
from urllib.parse import urlparse

from flask import Flask, jsonify, render_template, request, session

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", secrets.token_hex(32))
app.config.update(
    SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_SAMESITE="Lax",
)

DB_PATH = "sql-murder-mystery.db"

QUERY_LIMIT = 500


@app.before_request
def protect_api():
    if request.method != "POST" or not request.path.startswith("/api/"):
        return None

    origin = request.headers.get("Origin")
    referer = request.headers.get("Referer")
    if origin:
        if urlparse(origin).netloc != request.host:
            return jsonify({"error": "Forbidden: invalid origin"}), 403
    elif referer:
        if urlparse(referer).netloc != request.host:
            return jsonify({"error": "Forbidden: invalid referer"}), 403
    else:
        return jsonify({"error": "Forbidden: missing origin"}), 403

    if request.headers.get("X-Requested-With") != "XMLHttpRequest":
        return jsonify({"error": "Forbidden: invalid request"}), 403

    token = session.get("csrf_token")
    sent = request.headers.get("X-CSRF-Token", "")
    if not token or not hmac.compare_digest(token, sent):
        return jsonify({"error": "Forbidden: invalid CSRF token"}), 403

    return None


@contextmanager
def get_db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    try:
        yield conn
    finally:
        conn.close()


@app.route("/")
def index():
    if "csrf_token" not in session:
        session["csrf_token"] = secrets.token_hex(32)
    with get_db() as conn:
        tables = conn.execute(
            "SELECT name, sql FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"
        ).fetchall()
    schema = {row["name"]: row["sql"] for row in tables}
    return render_template("index.html", schema=schema, csrf_token=session["csrf_token"])


@app.route("/api/query", methods=["POST"])
def query():
    sql = request.json.get("sql", "").strip()
    if not sql:
        return jsonify({"error": "Empty query"}), 400

    sql_upper = sql.upper().strip()
    if sql_upper.startswith("INSERT") or sql_upper.startswith("UPDATE") or sql_upper.startswith("DELETE") or sql_upper.startswith("DROP") or sql_upper.startswith("ALTER") or sql_upper.startswith("CREATE"):
        return jsonify({"error": "Only SELECT queries are allowed. Use the Check Solution button for your answer."}), 400

    with get_db() as conn:
        try:
            cursor = conn.execute(sql)
            rows = cursor.fetchmany(QUERY_LIMIT)
            columns = [desc[0] for desc in cursor.description] if cursor.description else []
            truncated = len(rows) == QUERY_LIMIT
            return jsonify({
                "columns": columns,
                "rows": [list(row) for row in rows],
                "truncated": truncated,
            })
        except sqlite3.Error as e:
            return jsonify({"error": str(e)}), 400


@app.route("/api/solution", methods=["POST"])
def solution():
    name = request.json.get("name", "").strip()
    if not name:
        return jsonify({"error": "Enter a suspect name"}), 400

    with get_db() as conn:
        try:
            conn.execute("DELETE FROM solution")
            conn.execute("INSERT INTO solution (user, value) VALUES (1, ?)", (name,))
            result = conn.execute("SELECT user, value FROM solution").fetchone()
            return jsonify({
                "correct": result["user"] == 0,
                "message": result["value"],
            })
        except sqlite3.Error as e:
            return jsonify({"error": str(e)}), 400


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 5000))
    app.run(host="0.0.0.0", port=port, debug=True)

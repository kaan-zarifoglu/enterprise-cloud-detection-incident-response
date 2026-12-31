"""T-05 notification adapter. Construct the WSGI app behind trusted authentication."""

import json
import re
import sqlite3
import time
from contextlib import closing
from dataclasses import dataclass
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
from http.client import HTTPSConnection
from pathlib import Path
from urllib.parse import urlsplit


GUID = r"[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}"
WORKSPACE = re.compile(
    rf"/subscriptions/{GUID}/resourcegroups/[^/\s]+"
    r"/providers/microsoft\.operationalinsights/workspaces/[^/\s]+"
)
FIELDS = {"IncidentReference", "Severity", "CreatedUtc", "Detection"}
MAX_BODY_BYTES = 4096
MAX_ATTEMPTS = 3


@dataclass(frozen=True)
class DeliveryResponse:
    status: int
    retry_after: str | None = None


class HttpsDelivery:
    """POST to a fixed HTTPS endpoint without redirects or implicit retries."""

    def __init__(self, url, authorization=None, timeout=10):
        self.target = urlsplit(url)
        if (
            self.target.scheme != "https"
            or not self.target.hostname
            or self.target.username is not None
            or self.target.password is not None
            or self.target.fragment
        ):
            raise ValueError("Configure an HTTPS delivery endpoint without user info")
        self.authorization = authorization
        self.timeout = timeout

    def __call__(self, key, payload):
        path = self.target.path or "/"
        if self.target.query:
            path += "?" + self.target.query
        headers = {"Content-Type": "application/json", "Idempotency-Key": key}
        if self.authorization is not None:
            headers["Authorization"] = self.authorization
        with closing(HTTPSConnection(self.target.hostname, self.target.port, timeout=self.timeout)) as conn:
            conn.request("POST", path, body=json.dumps(payload).encode("utf-8"), headers=headers)
            response = conn.getresponse()
            return DeliveryResponse(response.status, response.getheader("Retry-After"))


class NotificationAdapter:
    """Use one disk-backed SQLite database shared by all workers on one host."""

    def __init__(
        self, database, workspace_id, deliver, *, sleep=time.sleep,
        max_retry_wait=5, retry_confirmed_429=False, require_existing=False,
    ):
        self.database = Path(database).absolute().as_uri() + ("?mode=rw" if require_existing else "?mode=rwc")
        workspace_id = workspace_id.lower()
        if not WORKSPACE.fullmatch(workspace_id):
            raise ValueError("Configure the canonical Security workspace ARM ID")
        self.key_pattern = re.compile(
            rf"{re.escape(workspace_id)}/providers/microsoft\.securityinsights/incidents/({GUID})"
        )
        self.deliver = deliver
        self.sleep = sleep
        self.max_retry_wait = max_retry_wait
        self.retry_confirmed_429 = retry_confirmed_429
        with closing(self.connect()) as conn, conn:
            if require_existing:
                conn.execute("""
                    SELECT incident_key, incident_reference, status, attempts, reason, updated_utc
                    FROM notification LIMIT 0
                """)
                return
            conn.execute("""
                CREATE TABLE IF NOT EXISTS notification (
                    incident_key TEXT PRIMARY KEY NOT NULL,
                    incident_reference INTEGER NOT NULL,
                    status TEXT NOT NULL CHECK (status IN ('Pending', 'Accepted', 'ManualReview')),
                    attempts INTEGER NOT NULL DEFAULT 0,
                    reason TEXT NOT NULL,
                    updated_utc TEXT NOT NULL
                )
            """)

    def connect(self):
        return sqlite3.connect(self.database, uri=True, timeout=5)

    def submit(self, key, payload):
        key = key.lower()
        match = self.key_pattern.fullmatch(key)
        if not match or match[1] == "00000000-0000-0000-0000-000000000000" or not valid_payload(payload):
            return 400, "InvalidNotification"

        # Commit before the first network call. The primary key arbitrates concurrent claims.
        with closing(self.connect()) as conn, conn:
            claim = conn.execute("""
                INSERT INTO notification VALUES (?, ?, 'Pending', 0, 'AwaitingDelivery', ?)
                ON CONFLICT(incident_key) DO NOTHING
            """, (key, payload["IncidentReference"], utc_now()))
            if claim.rowcount == 0:
                status, reference = conn.execute(
                    "SELECT status, incident_reference FROM notification WHERE incident_key = ?", (key,)
                ).fetchone()
                if reference != payload["IncidentReference"]:
                    return 409, "ReferenceConflict"
                if status == "Accepted":
                    return 204, "ReplaySuppressed"
                return 409, "ReconciliationRequired"

        for attempt in range(1, MAX_ATTEMPTS + 1):
            self.record(key, "Pending", attempt, "DeliveryInProgress")
            try:
                response = self.deliver(key, payload)
            except Exception:
                # The receiver may have accepted the request before the connection failed.
                return self.manual_review(key, attempt, "DeliveryUncertain")

            if 200 <= response.status < 300:
                self.record(key, "Accepted", attempt, "DownstreamAcknowledged")
                return 202, "Accepted"
            if response.status != 429:
                reason = "DownstreamRejected" if response.status in (400, 401, 403, 404) else "DeliveryUncertain"
                return self.manual_review(key, attempt, reason)
            if not self.retry_confirmed_429:
                return self.manual_review(key, attempt, "UnconfirmedThrottling")
            if attempt == MAX_ATTEMPTS:
                return self.manual_review(key, attempt, "RetryLimitReached")
            wait = retry_delay(response.retry_after, attempt)
            if wait is None or wait > self.max_retry_wait:
                return self.manual_review(key, attempt, "RetryDelayOutOfBudget")
            self.sleep(wait)

    def manual_review(self, key, attempt, reason):
        self.record(key, "ManualReview", attempt, reason)
        return 502, reason

    def record(self, key, status, attempt, reason):
        with closing(self.connect()) as conn, conn:
            conn.execute("""
                UPDATE notification
                SET status = ?, attempts = ?, reason = ?, updated_utc = ?
                WHERE incident_key = ?
            """, (status, attempt, reason, utc_now(), key))


def valid_payload(payload):
    if not isinstance(payload, dict) or set(payload) != FIELDS:
        return False
    reference = payload["IncidentReference"]
    created_at = payload["CreatedUtc"]
    if (
        type(reference) is not int
        or not 1 <= reference <= 2_147_483_647
        or payload["Detection"] != "T-05"
        or payload["Severity"] not in ("Informational", "Low", "Medium", "High")
        or not isinstance(created_at, str)
        or not re.fullmatch(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|\+00:00)", created_at)
    ):
        return False
    try:
        # Python 3.10 accepts three or six fractional digits. Truncate sub-microsecond precision.
        normalized = re.sub(r"\.(\d+)", lambda m: "." + m[1][:6].ljust(6, "0"), created_at)
        datetime.fromisoformat(normalized.replace("Z", "+00:00"))
    except ValueError:
        return False
    return True


def utc_now():
    return datetime.now(timezone.utc).isoformat()


def retry_delay(value, attempt):
    if value is None:
        return attempt
    value = value.strip()
    if re.fullmatch(r"[0-9]{1,9}", value):
        return int(value)
    try:
        until = parsedate_to_datetime(value)
        if until.tzinfo is not None:
            return max(0, (until - datetime.now(timezone.utc)).total_seconds())
    except (ValueError, OverflowError):
        pass
    return None


class NotificationApp:
    """WSGI endpoint. REMOTE_USER must be set by trusted Entra authentication middleware."""

    def __init__(self, adapter, identity):
        if not identity:
            raise ValueError("Configure the allowed playbook identity")
        self.adapter = adapter
        self.identity = identity

    def __call__(self, environ, start_response):
        status, outcome = self.handle_request(environ)
        if status == 204:
            start_response("204 No Content", [])
            return [b""]
        labels = {
            202: "Accepted", 400: "Bad Request", 403: "Forbidden", 404: "Not Found",
            405: "Method Not Allowed", 409: "Conflict", 415: "Unsupported Media Type",
            502: "Bad Gateway", 503: "Service Unavailable",
        }
        body = json.dumps({"outcome": outcome}).encode("utf-8")
        headers = [("Content-Type", "application/json"), ("Content-Length", str(len(body)))]
        if status == 405:
            headers.append(("Allow", "POST"))
        start_response(f"{status} {labels[status]}", headers)
        return [body]

    def handle_request(self, environ):
        if environ.get("PATH_INFO") != "/notifications":
            return 404, "UnknownPath"
        if environ.get("REQUEST_METHOD") != "POST":
            return 405, "UsePost"
        if environ.get("REMOTE_USER") != self.identity:
            return 403, "IdentityNotAllowed"
        if environ.get("CONTENT_TYPE", "").split(";", 1)[0].strip().lower() != "application/json":
            return 415, "ExpectedJson"
        try:
            length = int(environ.get("CONTENT_LENGTH") or "0")
            if not 1 <= length <= MAX_BODY_BYTES:
                return 400, "InvalidBodyLength"
            raw = environ["wsgi.input"].read(length)
            if len(raw) != length:
                return 400, "IncompleteBody"
            payload = json.loads(raw)
        except (ValueError, RecursionError):
            return 400, "InvalidJson"
        try:
            return self.adapter.submit(environ.get("HTTP_IDEMPOTENCY_KEY", ""), payload)
        except sqlite3.Error:
            return 503, "DeliveryStateUnavailable"

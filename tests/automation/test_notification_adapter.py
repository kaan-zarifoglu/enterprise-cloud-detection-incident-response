import importlib
import io
import json
import sqlite3
import subprocess
import sys
import tempfile
import threading
import unittest
from concurrent.futures import ThreadPoolExecutor
from contextlib import closing
from pathlib import Path
from unittest.mock import Mock, call, patch
from wsgiref.util import setup_testing_defaults


STACK = Path(__file__).resolve().parents[2] / "terraform/stacks/04-soar-automation"
sys.path.insert(0, str(STACK))
adapter_module = importlib.import_module("notification_adapter")
DeliveryResponse = adapter_module.DeliveryResponse
NotificationAdapter = adapter_module.NotificationAdapter
NotificationApp = adapter_module.NotificationApp
WORKSPACE = (
    "/subscriptions/00000000-0000-4000-8000-000000000001"
    "/resourceGroups/fixture/providers/Microsoft.OperationalInsights/workspaces/security"
)
KEY = WORKSPACE + "/providers/Microsoft.SecurityInsights/incidents/00000000-0000-4000-8000-000000000002"
PAYLOAD = {
    "IncidentReference": 42, "Severity": "Medium",
    "CreatedUtc": "2026-01-15T00:45:00.1234567Z", "Detection": "T-05",
}


class NotificationAdapterTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.database = Path(directory.name) / "delivery.sqlite3"

    def adapter(self, deliver, **kwargs):
        return NotificationAdapter(self.database, WORKSPACE, deliver, **kwargs)

    def state(self):
        with closing(sqlite3.connect(self.database)) as conn:
            return conn.execute(
                "SELECT status, attempts, reason FROM notification"
            ).fetchall()

    def child_delivery(self, exit_during_delivery=False):
        program = """
import json, os, sys
from notification_adapter import DeliveryResponse, NotificationAdapter

database, workspace, key, payload, interrupted = sys.argv[1:]
def deliver(*args):
    if interrupted == 'True':
        os._exit(17)
    return DeliveryResponse(202)
adapter = NotificationAdapter(database, workspace, deliver)
print(adapter.submit(key, json.loads(payload)))
"""
        return subprocess.run(
            [sys.executable, "-B", "-c", program, str(self.database), WORKSPACE, KEY,
             json.dumps(PAYLOAD), str(exit_during_delivery)],
            cwd=STACK, capture_output=True, text=True, timeout=15,
        )

    def test_acceptance_and_replay_after_process_exit(self):
        initial = self.child_delivery()
        self.assertEqual(initial.returncode, 0, initial.stderr)
        self.assertEqual(initial.stdout.strip(), "(202, 'Accepted')")
        deliver = Mock()
        adapter = self.adapter(deliver)
        self.assertEqual(adapter.submit(KEY.upper(), PAYLOAD), (204, "ReplaySuppressed"))
        self.assertEqual(adapter.submit(KEY, dict(PAYLOAD, IncidentReference=21)), (409, "ReferenceConflict"))
        self.assertEqual(self.state(), [("Accepted", 1, "DownstreamAcknowledged")])
        deliver.assert_not_called()

    def test_concurrent_claim_and_pending_replay(self):
        started = threading.Event()
        release = threading.Event()

        def deliver(key, payload):
            started.set()
            if not release.wait(5):
                raise TimeoutError()
            return DeliveryResponse(202)

        send = Mock(side_effect=deliver)
        first = self.adapter(send)
        second = self.adapter(send)
        with ThreadPoolExecutor(max_workers=1) as pool:
            result = pool.submit(first.submit, KEY, PAYLOAD)
            try:
                self.assertTrue(started.wait(5))
                self.assertEqual(second.submit(KEY, PAYLOAD), (409, "ReconciliationRequired"))
            finally:
                release.set()
            self.assertEqual(result.result(timeout=5), (202, "Accepted"))
        send.assert_called_once_with(KEY.lower(), PAYLOAD)

    def test_process_interruption_does_not_repeat_send(self):
        interrupted = self.child_delivery(exit_during_delivery=True)
        self.assertEqual(interrupted.returncode, 17, interrupted.stderr)
        deliver = Mock()
        self.assertEqual(self.adapter(deliver).submit(KEY, PAYLOAD), (409, "ReconciliationRequired"))
        self.assertEqual(self.state(), [("Pending", 1, "DeliveryInProgress")])
        deliver.assert_not_called()

    def test_confirmed_throttling_then_success(self):
        deliver = Mock(side_effect=[DeliveryResponse(429, "2"), DeliveryResponse(202)])
        sleep = Mock()
        adapter = self.adapter(deliver, sleep=sleep, retry_confirmed_429=True)
        self.assertEqual(adapter.submit(KEY, PAYLOAD), (202, "Accepted"))
        self.assertEqual(deliver.call_args_list, [call(KEY.lower(), PAYLOAD)] * 2)
        sleep.assert_called_once_with(2)
        self.assertEqual(self.state(), [("Accepted", 2, "DownstreamAcknowledged")])

    def test_persistent_throttling_stops_at_three_attempts(self):
        deliver = Mock(return_value=DeliveryResponse(429))
        sleep = Mock()
        adapter = self.adapter(deliver, sleep=sleep, retry_confirmed_429=True)
        self.assertEqual(adapter.submit(KEY, PAYLOAD), (502, "RetryLimitReached"))
        self.assertEqual(deliver.call_count, 3)
        self.assertEqual(sleep.call_args_list, [call(1), call(2)])
        self.assertEqual(self.state(), [("ManualReview", 3, "RetryLimitReached")])

    def test_unconfirmed_throttling_is_not_retried(self):
        deliver = Mock(return_value=DeliveryResponse(429, "1"))
        self.assertEqual(self.adapter(deliver).submit(KEY, PAYLOAD), (502, "UnconfirmedThrottling"))
        deliver.assert_called_once()

    def test_retry_after_beyond_wait_budget_goes_to_manual_review(self):
        deliver = Mock(return_value=DeliveryResponse(429, "60"))
        sleep = Mock()
        adapter = self.adapter(deliver, sleep=sleep, retry_confirmed_429=True)
        self.assertEqual(adapter.submit(KEY, PAYLOAD), (502, "RetryDelayOutOfBudget"))
        deliver.assert_called_once()
        sleep.assert_not_called()

    def test_forbidden_timeout_and_server_failure_persist_manual_review(self):
        for number, response, reason in [
            (3, DeliveryResponse(403), "DownstreamRejected"),
            (4, TimeoutError("synthetic delivery timeout"), "DeliveryUncertain"),
            (5, DeliveryResponse(500), "DeliveryUncertain"),
        ]:
            with self.subTest(reason=reason, case=number):
                key = KEY[:-1] + str(number)
                deliver = Mock(side_effect=[response])
                self.assertEqual(self.adapter(deliver).submit(key, PAYLOAD), (502, reason))
                self.assertEqual(self.adapter(deliver).submit(key, PAYLOAD), (409, "ReconciliationRequired"))
                deliver.assert_called_once()
        self.assertCountEqual(
            self.state(),
            [("ManualReview", 1, "DownstreamRejected"), ("ManualReview", 1, "DeliveryUncertain")] +
            [("ManualReview", 1, "DeliveryUncertain")],
        )

    def test_http_contract_and_input_validation(self):
        deliver = Mock(return_value=DeliveryResponse(202))
        app = NotificationApp(self.adapter(deliver), "fixture-playbook")
        self.assertEqual(self.request(app, user="other")[0], "403 Forbidden")
        self.assertEqual(self.request(app, user="", headers={"HTTP_REMOTE_USER": "fixture-playbook"})[0],
                         "403 Forbidden")
        self.assertEqual(self.request(app, key=KEY.replace("/security/", "/other/"))[0], "400 Bad Request")
        self.assertEqual(self.request(app, payload=dict(PAYLOAD, Extra="excluded"))[0], "400 Bad Request")
        self.assertEqual(self.request(app, payload=dict(PAYLOAD, CreatedUtc="2026-02-31T12:00:00Z"))[0],
                         "400 Bad Request")
        self.assertEqual(self.request(app, headers={"CONTENT_LENGTH": "4097"})[0], "400 Bad Request")
        self.assertEqual(self.state(), [])
        self.assertEqual(self.request(app), ("202 Accepted", b'{"outcome": "Accepted"}'))
        self.assertEqual(self.request(app), ("204 No Content", b""))
        deliver.assert_called_once_with(KEY.lower(), PAYLOAD)

    def test_database_failure_after_downstream_ack_leaves_pending_claim(self):
        deliver = Mock(return_value=DeliveryResponse(202))
        adapter = self.adapter(deliver)
        record = adapter.record

        def fail_final_write(key, status, attempt, reason):
            if status == "Accepted":
                raise sqlite3.OperationalError("synthetic write failure")
            record(key, status, attempt, reason)

        app = NotificationApp(adapter, "fixture-playbook")
        with patch.object(adapter, "record", side_effect=fail_final_write):
            self.assertEqual(self.request(app)[0], "503 Service Unavailable")
        self.assertEqual(self.request(app)[0], "409 Conflict")
        self.assertEqual(self.state(), [("Pending", 1, "DeliveryInProgress")])
        deliver.assert_called_once()

    def test_https_transport_uses_fixed_endpoint_and_preserves_retry_after(self):
        with patch.object(adapter_module, "HTTPSConnection") as connection:
            client = connection.return_value
            client.getresponse.return_value.status = 429
            client.getresponse.return_value.getheader.return_value = "2"
            send = adapter_module.HttpsDelivery("https://example.invalid/soc", timeout=1)
            self.assertEqual(send(KEY, PAYLOAD), DeliveryResponse(429, "2"))
            args = client.request.call_args
            self.assertEqual(args.args, ("POST", "/soc"))
            self.assertEqual(args.kwargs["headers"]["Idempotency-Key"], KEY)
            self.assertEqual(json.loads(args.kwargs["body"]), PAYLOAD)
            client.close.assert_called_once()

    @staticmethod
    def request(app, user="fixture-playbook", key=KEY, payload=PAYLOAD, headers=None):
        data = json.dumps(payload).encode()
        environ = {}
        setup_testing_defaults(environ)
        environ.update(
            PATH_INFO="/notifications", REQUEST_METHOD="POST", REMOTE_USER=user,
            CONTENT_TYPE="application/json", CONTENT_LENGTH=str(len(data)),
            HTTP_IDEMPOTENCY_KEY=key,
        )
        environ["wsgi.input"] = io.BytesIO(data)
        environ.update(headers or {})
        response = Mock()
        body = b"".join(app(environ, response))
        return response.call_args.args[0], body


if __name__ == "__main__":
    unittest.main()

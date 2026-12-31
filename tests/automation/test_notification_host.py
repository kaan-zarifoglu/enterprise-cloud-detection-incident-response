import io
import json
import os
import sqlite3
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch
from wsgiref.util import setup_testing_defaults

# Reuse the synthetic incident and stack import path from the adapter tests.
from test_notification_adapter import KEY, PAYLOAD, WORKSPACE

from host.adapter_host import APP_ROLE, EntraVerifier, caller_is_allowed, create_app, initialize


TENANT = "00000000-0000-4000-8000-000000000003"
API = "00000000-0000-4000-8000-000000000004"
CLIENT = "00000000-0000-4000-8000-000000000005"
IDENTITY = "00000000-0000-4000-8000-000000000006"


class HostTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.database = self.root / "delivery.sqlite3"
        self.settings = {
            "SOAR_STATE_DIRECTORY": str(self.root),
            "SOAR_WORKSPACE_ID": WORKSPACE,
            "SOAR_PLAYBOOK_OBJECT_ID": IDENTITY,
            "SOAR_SOC_URL": "https://soc.example.invalid/inbox",
            "CREDENTIALS_DIRECTORY": str(self.root),
        }
        (self.root / "soc-authorization").write_text("Bearer fixture-soc-credential", encoding="utf-8")
        self.verifier = Mock()
        self.verifier.verify.side_effect = lambda token: token == "valid-fixture"
        self.mount = patch("host.adapter_host.os.path.ismount", return_value=True)
        self.mount.start()
        self.addCleanup(self.mount.stop)

    def bootstrap(self):
        with patch.dict(os.environ, self.settings):
            initialize()

    def request(self, app, authorization="Bearer valid-fixture", key=KEY):
        data = json.dumps(PAYLOAD).encode()
        environ = {}
        setup_testing_defaults(environ)
        environ.update(
            PATH_INFO="/notifications", REQUEST_METHOD="POST",
            HTTP_AUTHORIZATION=authorization, HTTP_IDEMPOTENCY_KEY=key,
            CONTENT_TYPE="application/json", CONTENT_LENGTH=str(len(data)),
            REMOTE_USER=IDENTITY, HTTP_X_MS_CLIENT_PRINCIPAL_ID=IDENTITY,
        )
        environ["wsgi.input"] = io.BytesIO(data)
        response = Mock()
        body = b"".join(app(environ, response))
        return response.call_args.args[0], body

    def test_soc_https_ack_and_replay_through_rebuilt_host(self):
        self.bootstrap()
        with patch("notification_adapter.HTTPSConnection") as https:
            connection = https.return_value
            connection.getresponse.return_value.status = 202
            self.assertEqual(self.request(create_app(self.settings, verifier=self.verifier))[0], "202 Accepted")
            self.assertEqual(
                self.request(create_app(self.settings, verifier=self.verifier)),
                ("204 No Content", b""),
            )
            https.assert_called_once_with("soc.example.invalid", None, timeout=10)
            request = connection.request.call_args
            self.assertEqual(request.args, ("POST", "/inbox"))
            self.assertEqual(request.kwargs["headers"]["Authorization"], "Bearer fixture-soc-credential")
            self.assertEqual(request.kwargs["headers"]["Idempotency-Key"], KEY.lower())
            self.assertEqual(json.loads(request.kwargs["body"]), PAYLOAD)
            connection.request.assert_called_once()

    def test_soc_rejection_is_visible_and_retry_does_not_send(self):
        self.bootstrap()
        with patch("notification_adapter.HTTPSConnection") as https:
            https.return_value.getresponse.return_value.status = 403
            app = create_app(self.settings, verifier=self.verifier)
            self.assertEqual(self.request(app), ("502 Bad Gateway", b'{"outcome": "DownstreamRejected"}'))
            self.assertEqual(self.request(app)[0], "409 Conflict")
            https.return_value.request.assert_called_once()

    def test_unauthenticated_and_signing_key_unavailable_do_not_send(self):
        self.bootstrap()
        deliver = Mock()
        app = create_app(self.settings, verifier=self.verifier, deliver=deliver)
        self.assertEqual(self.request(app, authorization="")[0], "401 Unauthorized")
        self.assertEqual(self.request(app, authorization="Bearer unauthorized")[0], "401 Unauthorized")
        self.verifier.verify.side_effect = ConnectionError("synthetic signing key outage")
        self.assertEqual(self.request(app)[0], "503 Service Unavailable")
        deliver.assert_not_called()

    def test_unmounted_missing_or_empty_database_prevents_start(self):
        with patch("host.adapter_host.os.path.ismount", return_value=False):
            with self.assertRaises(RuntimeError):
                create_app(self.settings, verifier=self.verifier, deliver=Mock())
        with self.assertRaises(sqlite3.OperationalError):
            create_app(self.settings, verifier=self.verifier, deliver=Mock())
        self.assertFalse(self.database.exists())
        self.database.touch()
        with self.assertRaises(sqlite3.OperationalError):
            create_app(self.settings, verifier=self.verifier, deliver=Mock())

    def test_lost_database_is_not_recreated_by_running_host(self):
        self.bootstrap()
        deliver = Mock()
        app = create_app(self.settings, verifier=self.verifier, deliver=deliver)
        self.database.unlink()
        self.assertEqual(self.request(app)[0], "503 Service Unavailable")
        self.assertFalse(self.database.exists())
        deliver.assert_not_called()

    def test_only_the_expected_app_token_claims_are_allowed(self):
        claims = {
            "ver": "2.0", "tid": TENANT, "azp": CLIENT, "oid": IDENTITY,
            "idtyp": "app", "roles": [APP_ROLE],
        }
        self.assertTrue(caller_is_allowed(claims, TENANT, CLIENT, IDENTITY))
        for field, value in {
            "ver": "1.0", "tid": API, "azp": API, "oid": API,
            "idtyp": "user", "roles": "Notifications.Submit", "scp": "Delegated",
        }.items():
            with self.subTest(field=field):
                self.assertFalse(caller_is_allowed(dict(claims, **{field: value}), TENANT, CLIENT, IDENTITY))

    def test_token_verification_is_wired_to_tenant_keyset_and_api_audience(self):
        jwt = Mock()
        jwt.PyJWKClientConnectionError = type("KeyConnectionError", (Exception,), {})
        jwt.InvalidTokenError = type("InvalidTokenError", (Exception,), {})
        jwt.PyJWKClientError = type("KeyError", (Exception,), {})
        jwt.decode.return_value = {
            "ver": "2.0", "tid": TENANT, "azp": CLIENT, "oid": IDENTITY,
            "idtyp": "app", "roles": [APP_ROLE],
        }
        with patch.dict("sys.modules", {"jwt": jwt}):
            verifier = EntraVerifier(TENANT, API, CLIENT, IDENTITY)
        self.assertTrue(verifier.verify("fixture-token"))
        jwt.PyJWKClient.assert_called_once_with(
            f"https://login.microsoftonline.com/{TENANT}/discovery/v2.0/keys", timeout=5
        )
        options = jwt.decode.call_args.kwargs
        self.assertEqual(options["issuer"], f"https://login.microsoftonline.com/{TENANT}/v2.0")
        self.assertEqual(options["audience"], API)
        self.assertEqual(options["algorithms"], ["RS256"])
        self.assertIn("exp", options["options"]["require"])
        jwt.decode.side_effect = jwt.InvalidTokenError()
        self.assertFalse(verifier.verify("fixture-token"))


if __name__ == "__main__":
    unittest.main()

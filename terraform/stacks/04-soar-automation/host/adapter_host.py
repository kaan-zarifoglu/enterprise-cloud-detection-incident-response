"""Run the notification adapter behind the lab VM's TLS reverse proxy."""

import os
import re
import sys
from pathlib import Path

from notification_adapter import GUID, HttpsDelivery, NotificationAdapter, NotificationApp


APP_ROLE = "Notifications.Submit"
DATABASE_NAME = "delivery.sqlite3"


class EntraVerifier:
    def __init__(self, tenant_id, api_client_id, playbook_client_id, playbook_object_id):
        # The offline host tests inject a verifier. Production startup requires PyJWT.
        import jwt

        self.jwt = jwt
        self.tenant_id = guid(tenant_id)
        self.api_client_id = guid(api_client_id)
        self.playbook_client_id = guid(playbook_client_id)
        self.playbook_object_id = guid(playbook_object_id)
        authority = f"https://login.microsoftonline.com/{self.tenant_id}"
        self.issuer = f"{authority}/v2.0"
        self.keys = jwt.PyJWKClient(f"{authority}/discovery/v2.0/keys", timeout=5)

    def verify(self, token):
        jwt = self.jwt
        try:
            signing_key = self.keys.get_signing_key_from_jwt(token)
            claims = jwt.decode(
                token, signing_key.key, algorithms=["RS256"],
                audience=self.api_client_id, issuer=self.issuer,
                options={"require": ["exp", "nbf", "iat", "iss", "aud"], "strict_aud": True},
            )
        except jwt.PyJWKClientConnectionError as exc:
            raise ConnectionError("Signing keys unavailable") from exc
        except (jwt.InvalidTokenError, jwt.PyJWKClientError):
            return False
        return caller_is_allowed(
            claims, self.tenant_id, self.playbook_client_id, self.playbook_object_id
        )


def guid(value):
    normalized = value.lower()
    if not re.fullmatch(GUID, normalized) or normalized == "00000000-0000-0000-0000-000000000000":
        raise ValueError("Configure a nonzero Entra GUID")
    return normalized


def caller_is_allowed(claims, tenant_id, client_id, object_id):
    roles = claims.get("roles")
    return (
        claims.get("ver") == "2.0"
        and claims.get("tid") == tenant_id
        and claims.get("azp") == client_id
        and claims.get("oid") == object_id
        and claims.get("idtyp") == "app"
        and "scp" not in claims
        and isinstance(roles, list)
        and APP_ROLE in roles
    )


class BearerAuthentication:
    def __init__(self, downstream, verifier, playbook_object_id):
        self.downstream = downstream
        self.verifier = verifier
        self.playbook_object_id = playbook_object_id

    def __call__(self, environ, start_response):
        authorization = environ.get("HTTP_AUTHORIZATION", "")
        scheme, _, token = authorization.partition(" ")
        if scheme.lower() == "bearer" and token and len(token) <= 8192:
            try:
                allowed = self.verifier.verify(token)
            except ConnectionError:
                start_response("503 Service Unavailable", [("Content-Length", "0")])
                return [b""]
            if allowed:
                trusted = dict(environ, REMOTE_USER=self.playbook_object_id)
                return self.downstream(trusted, start_response)
        start_response("401 Unauthorized", [("WWW-Authenticate", "Bearer"), ("Content-Length", "0")])
        return [b""]


def database_path(state_directory):
    root = Path(state_directory)
    if not root.is_absolute() or root.is_symlink() or not os.path.ismount(root):
        raise RuntimeError("The SOAR state directory must be a mounted local filesystem")
    return root / DATABASE_NAME


def create_app(environ=None, *, verifier=None, deliver=None):
    settings = os.environ if environ is None else environ
    database = database_path(settings["SOAR_STATE_DIRECTORY"])
    identity = guid(settings["SOAR_PLAYBOOK_OBJECT_ID"])
    if verifier is None:
        verifier = EntraVerifier(
            settings["SOAR_TENANT_ID"], settings["SOAR_API_CLIENT_ID"],
            settings["SOAR_PLAYBOOK_CLIENT_ID"], identity,
        )
    if deliver is None:
        credential = Path(settings["CREDENTIALS_DIRECTORY"]) / "soc-authorization"
        authorization = credential.read_text(encoding="utf-8").strip()
        if not authorization or "\n" in authorization or "\r" in authorization:
            raise ValueError("Provide one SOC Authorization header value")
        deliver = HttpsDelivery(settings["SOAR_SOC_URL"], authorization=authorization)
    adapter = NotificationAdapter(
        database, settings["SOAR_WORKSPACE_ID"], deliver, require_existing=True,
        retry_confirmed_429=settings.get("SOAR_RETRY_CONFIRMED_429") == "true",
    )
    return BearerAuthentication(NotificationApp(adapter, identity), verifier, identity)


def initialize():
    database = database_path(os.environ["SOAR_STATE_DIRECTORY"])
    if database.exists() or database.is_symlink():
        raise FileExistsError("SOAR state has already been initialized")
    # Claim the filename before initializing so two bootstrap runs cannot race.
    database.touch(mode=0o600, exist_ok=False)
    NotificationAdapter(database, os.environ["SOAR_WORKSPACE_ID"], None)


if __name__ == "__main__":
    if sys.argv[1:] != ["--initialize"]:
        sys.exit("Usage: python -m host.adapter_host --initialize")
    initialize()

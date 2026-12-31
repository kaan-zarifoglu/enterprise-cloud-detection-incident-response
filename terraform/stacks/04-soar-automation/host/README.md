# SOAR adapter host | deployment preparation

The lab design uses one Linux VM, an attached Azure managed data disk mounted at `/var/lib/cdir-soar`, and Nginx terminating HTTPS in front of Gunicorn on loopback. Keep the Sentinel automation rule and Logic App disabled through host setup. The owner writes the Terraform resource blocks.

## Entra and ingress

1. Register a single-tenant API using [entra-application.example.json](entra-application.example.json). Set its Application ID URI to `api://<adapter-application-client-id>` and require assignment on the API's enterprise application. Assign the application role `Notifications.Submit` to the Logic App managed identity only. Record the identity's application client ID and service principal object ID separately.
2. Populate [adapter.conf.example](adapter.conf.example) through protected configuration. The API version is v2. The Logic App's `notificationAdapterAudience` is the Application ID URI. The adapter verifies the API client GUID in the signed token's `aud` claim, plus issuer, time claims, tenant, client ID, object ID and app role. The app-only token must carry the configured optional `idtyp` claim.
3. Review DNS, HTTPS ingress from the Consumption playbook and outbound HTTPS to the tenant's signing-key service and SOC endpoint. Put the approved TLS certificate on the VM and adapt [nginx.conf.example](nginx.conf.example) to the lab hostname. Keep Gunicorn on `127.0.0.1:8080`. Set `notificationAdapterUri` to the approved HTTPS URL ending in `/notifications`. Restrict access logs to operational metadata and omit authorization headers and request bodies.

[Entra access tokens](https://learn.microsoft.com/en-us/entra/identity-platform/access-tokens) · [Access-token claims](https://learn.microsoft.com/en-us/entra/identity-platform/access-token-claims-reference) · [Optional claims](https://learn.microsoft.com/en-us/entra/identity-platform/optional-claims-reference)

## Persistent storage and service

Mount the dedicated data disk by filesystem UUID using ext4. Validate the expected device and filesystem before mounting. Put the `cdir-soar` service user's state directory and SQLite file on the mounted filesystem, with directory mode `0700` and database mode `0600`. Capture a consistent database backup and agree on the replay retention window. Use one VM and one mounted volume.

Install the application files under `/opt/cdir-soar` and install [requirements.txt](requirements.txt) into `/opt/cdir-soar/venv` using reviewed versions. Keep the application files read-only for the service user. Place the populated config at `/etc/cdir-soar/adapter.conf` and the SOC authorization value at `/etc/cdir-soar/soc-authorization` for systemd's credential loader. Install [cdir-soar.service](cdir-soar.service) after reviewing the mount and credential paths.

Initialize the database exactly once for a new lab volume. Run from `/opt/cdir-soar` as the service user, passing the mounted path and local workspace ID through `SOAR_STATE_DIRECTORY` and `SOAR_WORKSPACE_ID`:

```bash
./venv/bin/python -m host.adapter_host --initialize
```

On an existing environment, restore or reattach its database before starting the service. Normal startup requires a mounted volume and an initialized database. The live service opens SQLite in read-write mode without creating a replacement file. If the file disappears after startup, requests fail with HTTP 503. Stop the service and reconcile unresolved deliveries before any restore that could roll back accepted records.

[Azure managed data disk mounting](https://learn.microsoft.com/en-us/azure/virtual-machines/linux/disks-format-mount-data-disks-linux)

## SOC endpoint

Set `SOAR_SOC_URL` to the approved HTTPS endpoint and load one Authorization header value from the protected credential file. The request carries the four Phase 07 fields and the incident ARM ID in `Idempotency-Key`. Confirm that the gateway accepts this contract and that a 2xx response represents durable acceptance. If the chosen gateway requires a different authentication or payload contract, bind a gateway-specific client before activation. Leave HTTP 429 retries off until the gateway owner confirms that 429 means the message was never accepted.

## Offline evidence and live acceptance

Run the suite from the repository root:

```powershell
python -B -m unittest discover -s tests/automation -p "test_notification*.py" -v
```

Seven host tests passed alongside the eleven adapter tests. The host tests used a temporary SQLite file, simulated mount checks and mocked Entra verification and SOC HTTPS. They observed one outbound POST with the approved fields and idempotency key, HTTP 204 on replay after rebuilding the application, and HTTP 502 on a downstream 403 followed by HTTP 409 on replay. The suite also checked the Entra verification configuration, claim restrictions and startup refusal for missing or uninitialized storage.

| Live check | Acceptance evidence |
| --- | --- |
| Entra and TLS | A real token from the Logic App managed identity reaches the API. A missing token, a token for the wrong audience and a token from a different principal are denied. DNS, certificate chain and route work from the live playbook. |
| Volume and recovery | The expected disk is mounted, the service refuses to start without it, and an accepted incident stays deduplicated after a VM restart. Verify a consistent backup and the recovery procedure. |
| SOC gateway | Approve the actual endpoint, destination owner and credential. Verify one recipient receipt, a replay with no second receipt and a rejected delivery visible to the operator. Test 429 only if its semantics are confirmed. |
| End-to-end workflow | Verify the Sentinel rule, playbook connector and notification path on one approved T-05 incident. Record sanitized outcomes and return the rule to its agreed state after the lab. |

The operating-system service, TLS proxy, token signature verification against Entra and Azure deployment have not been executed in this offline validation.

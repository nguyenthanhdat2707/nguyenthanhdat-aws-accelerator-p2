import json
import logging
import os

import boto3


LOGGER = logging.getLogger()
LOGGER.setLevel(logging.INFO)

ecs = boto3.client("ecs")


def _candidate_secret_ids(event):
    detail = event.get("detail", {})
    request_parameters = detail.get("requestParameters", {})
    response_elements = detail.get("responseElements", {})
    additional_event_data = detail.get("additionalEventData", {})

    candidates = set()

    for value in (
        request_parameters.get("secretId"),
        request_parameters.get("secretID"),
        response_elements.get("arn"),
        response_elements.get("aRN"),
        additional_event_data.get("SecretId"),
    ):
        if value:
            candidates.add(value)

    for value in event.get("resources", []):
        if value:
            candidates.add(value)

    return candidates


def handler(event, _context):
    LOGGER.info("Received event: %s", json.dumps(event))

    target_secret_arn = os.environ["TARGET_SECRET_ARN"]
    target_secret_name = os.environ["TARGET_SECRET_NAME"]
    cluster_name = os.environ["ECS_CLUSTER_NAME"]
    service_names = [name for name in os.environ["ECS_SERVICE_NAMES"].split(",") if name]

    event_name = event.get("detail", {}).get("eventName")
    if event_name != "RotationSucceeded":
        LOGGER.info("Ignoring event %s.", event_name)
        return {"status": "ignored", "reason": "unexpected_event"}

    candidates = _candidate_secret_ids(event)
    LOGGER.info("Candidate secret ids: %s", sorted(candidates))

    if target_secret_arn not in candidates and target_secret_name not in candidates:
        LOGGER.info("Rotation event was not for the target secret.")
        return {"status": "ignored", "reason": "different_secret"}

    updated = []
    for service_name in service_names:
        ecs.update_service(
            cluster=cluster_name,
            service=service_name,
            forceNewDeployment=True,
        )
        updated.append(service_name)

    return {"status": "updated", "services": updated}

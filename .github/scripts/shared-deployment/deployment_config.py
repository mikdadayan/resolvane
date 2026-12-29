"""Validate, compare and export selected settings shared by deployment workflows."""

import hashlib
import json
import os
import re
import sys
from urllib.parse import urlsplit


def validate(value):
    if not isinstance(value, dict) or set(value) != {
        "account_id", "region", "backend", "backend_subnet_ids",
        "backend_security_group_ids", "backend_repository_url", "frontend",
    }:
        raise ValueError("Deployment output is missing or has an unexpected schema.")
    if value["account_id"] != "808291452215" or value["region"] != "eu-north-1":
        raise ValueError("Deployment output does not identify the testing account/region.")
    def require(pattern, item):
        if not isinstance(item, str) or not re.fullmatch(pattern, item):
            raise ValueError("Deployment output contains an invalid identifier.")
    for key, pattern in (("backend_subnet_ids", r"subnet-[0-9a-f]+"),
                         ("backend_security_group_ids", r"sg-[0-9a-f]+")):
        if not isinstance(value[key], list) or not value[key]:
            raise ValueError("Deployment output requires subnet and security-group identifiers.")
        for item in value[key]:
            require(pattern, item)
    backend = value["backend"]
    if not isinstance(backend, dict) or set(backend) != {"cluster_name", "service_name", "task_family", "container_name"}:
        raise ValueError("Deployment output has an invalid backend schema.")
    for item in backend.values():
        require(r"[A-Za-z0-9_-]{1,255}", item)
    require(r"808291452215\.dkr\.ecr\.eu-north-1\.amazonaws\.com/[a-z0-9_./-]+", value["backend_repository_url"])
    frontend = value["frontend"]
    if not isinstance(frontend, dict) or set(frontend) != {"bucket_name", "public_url"}:
        raise ValueError("Deployment output has an invalid frontend schema.")
    require(r"[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]", frontend["bucket_name"])
    require(r"https://[A-Za-z0-9.-]+(?::[0-9]{1,5})?", frontend["public_url"])
    url = urlsplit(frontend["public_url"])
    if url.scheme != "https" or not url.hostname or url.path or url.query or url.fragment or url.username or url.password:
        raise ValueError("Deployment output requires an HTTPS origin without a path.")
    return value


def fingerprint(component, config):
    if component == 'backend':
        selected = {k: config[k] for k in ('account_id', 'region', 'backend',
                    'backend_subnet_ids', 'backend_security_group_ids', 'backend_repository_url')}
        selected['public_url'] = config['frontend']['public_url']
    else:
        selected = {k: config[k] for k in ('account_id', 'region', 'frontend')}
    return hashlib.sha256(json.dumps(selected, sort_keys=True, separators=(',', ':')).encode()).hexdigest()


def main():
    try:
        value = validate(json.load(sys.stdin))
    except (ValueError, TypeError, KeyError):
        raise SystemExit("Invalid selected Terraform deployment output; no values were printed.")
    # No state, secret references or arbitrary Terraform outputs are exported.
    with open(os.environ["GITHUB_OUTPUT"], "a") as target:
        target.write("config=" + json.dumps(value, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    main()

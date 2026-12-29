"""Reject IAM administration outside this workflow's bounded application scope."""

import json
import os
import sys
from pathlib import Path


BOUNDARY_ARN = "arn:aws:iam::808291452215:policy/ResolvaneApplicationRoleBoundary"
EXECUTION_ROLE_NAME = "ECRresolvane-testing-task-execution"
ROLE_TYPES = {"aws_iam_role_policy", "aws_iam_role_policy_attachment"}


class PlanCheckError(ValueError):
    """A saved plan needs the separate administrative identity."""


def approved_role(values):
    if not isinstance(values, dict):
        return False
    name = values.get("name")
    path = values.get("path")
    return (
        isinstance(name, str)
        and bool(name)
        and isinstance(path, str)
        and values.get("permissions_boundary") == BOUNDARY_ARN
        and (
            (path == "/" and name.casefold() == EXECUTION_ROLE_NAME.casefold())
            or path.startswith("/resolvane/")
        )
    )


def module_resources(module):
    yield from module.get("resources", [])
    for child in module.get("child_modules", []):
        yield from module_resources(child)


def check_plan(plan):
    if not isinstance(plan, dict):
        raise PlanCheckError("Expected a Terraform saved-plan JSON object.")
    changes = plan.get("resource_changes", [])
    approved_names = set()
    for resource in module_resources(plan.get("planned_values", {}).get("root_module", {})):
        values = resource.get("values")
        if resource.get("type") == "aws_iam_role" and approved_role(values):
            approved_names.add(values["name"].casefold())
    # A deleted role is absent from planned_values, but its prior boundary matters.
    for resource in changes:
        if resource.get("type") == "aws_iam_role":
            for field in ("before", "after"):
                values = resource.get("change", {}).get(field)
                if approved_role(values):
                    approved_names.add(values["name"].casefold())

    blocked = []
    counts = {"create": 0, "update": 0, "delete": 0, "other": 0}
    for resource in changes:
        change = resource.get("change", {})
        actions = change.get("actions", [])
        if resource.get("mode", "managed") != "managed" or actions == ["no-op"]:
            continue
        for action in actions:
            if action in ("create", "update", "delete"):
                counts[action] += 1
            elif action not in ("no-op", "read"):
                counts["other"] += 1
        resource_type = resource.get("type", "")
        if not resource_type.startswith("aws_iam_"):
            continue
        snapshots = [change.get(field) for field in ("before", "after")]
        snapshots = [values for values in snapshots if values is not None]
        allowed = bool(snapshots)
        if resource_type == "aws_iam_role":
            allowed = allowed and all(approved_role(values) for values in snapshots)
        elif resource_type in ROLE_TYPES:
            allowed = allowed and all(
                isinstance(values.get("role"), str)
                and values["role"].casefold() in approved_names
                for values in snapshots
            )
        else:
            # CI managed policies/OIDC and other IAM administration are not
            # delegated to this identity, even though they share the state root.
            allowed = False
        if not allowed:
            blocked.append(resource.get("address", "unknown IAM resource"))
    if blocked:
        raise PlanCheckError(
            "Plan contains IAM administration outside the approved bounded roles. "
            "Use the local setup identity for these changes:\n- " + "\n- ".join(blocked)
        )
    counts["outputs"] = sum(
        change.get("actions", []) != ["no-op"]
        for change in plan.get("output_changes", {}).values()
    )
    return counts


def main():
    try:
        counts = check_plan(json.load(sys.stdin))
    except (json.JSONDecodeError, PlanCheckError) as error:
        print(str(error), file=sys.stderr)
        return 1
    lines = (
        "### Saved plan action check\n\n"
        f"- Resources to create: {counts['create']}\n"
        f"- Resources to update: {counts['update']}\n"
        f"- Resources to delete: {counts['delete']}\n"
        f"- Other state operations: {counts['other']}\n"
        f"- Output changes: {counts['outputs']}\n\n"
        "Bounded application-IAM checks passed. AWS permissions remain authoritative.\n"
    )
    print(lines)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with Path(summary).open("a") as target:
            target.write(lines)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

import copy
import importlib.util
import unittest
from pathlib import Path


SPEC = importlib.util.spec_from_file_location(
    "plan_check", Path(__file__).resolve().parents[1] / "check_terraform_apply_plan.py"
)
CHECK = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(CHECK)


def change(resource_type, before=None, after=None, actions=None):
    return {
        "address": f"module.iam.{resource_type}.example",
        "mode": "managed",
        "type": resource_type,
        "change": {"actions": actions or ["update"], "before": before, "after": after},
    }


class PlanCheckTests(unittest.TestCase):
    def setUp(self):
        self.role = {
            "name": CHECK.EXECUTION_ROLE_NAME,
            "path": "/",
            "permissions_boundary": CHECK.BOUNDARY_ARN,
        }
        self.plan = {
            "planned_values": {"root_module": {"child_modules": [{"resources": [
                {"type": "aws_iam_role", "values": self.role}
            ]}]}},
            "resource_changes": [],
        }

    def test_no_resource_changes_and_output_update(self):
        self.plan["output_changes"] = {"caller_arn": {"actions": ["update"]}}
        self.assertEqual(CHECK.check_plan(self.plan)["outputs"], 1)

    def test_unchanged_protected_resources_are_allowed(self):
        self.plan["resource_changes"] = [change("aws_iam_policy", after={}, actions=["no-op"])]
        self.assertEqual(CHECK.check_plan(self.plan)["update"], 0)

    def test_data_reads_are_not_mutations(self):
        resource = change("aws_iam_policy", after={}, actions=["read"])
        resource["mode"] = "data"
        self.plan["resource_changes"] = [resource]
        self.assertEqual(CHECK.check_plan(self.plan)["other"], 0)

    def test_normal_infrastructure_replace_counts_both_actions(self):
        self.plan["resource_changes"] = [change("aws_subnet", actions=["delete", "create"])]
        counts = CHECK.check_plan(self.plan)
        self.assertEqual((counts["create"], counts["delete"]), (1, 1))

    def test_bounded_execution_role_policy_changes_allowed(self):
        self.plan["resource_changes"] = [change("aws_iam_role_policy", after={"role": self.role["name"]})]
        self.assertEqual(CHECK.check_plan(self.plan)["update"], 1)

    def test_bounded_role_creation_and_attachment_allowed(self):
        role = {**self.role, "name": "resolvane-worker", "path": "/resolvane/"}
        self.plan["resource_changes"] = [
            change("aws_iam_role", after=role, actions=["create"]),
            change("aws_iam_role_policy_attachment", after={"role": role["name"]}, actions=["create"]),
        ]
        self.assertEqual(CHECK.check_plan(self.plan)["create"], 2)

    def test_bounded_role_deletion_and_policy_detachment_allowed(self):
        self.plan["planned_values"] = {}
        self.plan["resource_changes"] = [
            change("aws_iam_role_policy_attachment", before={"role": self.role["name"]}, actions=["delete"]),
            change("aws_iam_role", before=self.role, actions=["delete"]),
        ]
        self.assertEqual(CHECK.check_plan(self.plan)["delete"], 2)

    def test_unknown_attachment_target_rejected(self):
        self.plan["resource_changes"] = [change("aws_iam_role_policy_attachment", after={})]
        with self.assertRaises(CHECK.PlanCheckError):
            CHECK.check_plan(self.plan)

    def test_ci_role_policy_and_trust_changes_rejected(self):
        for role_name in ("github-resolvane-testing-deploy", "github-resolvane-testing-terraform-plan", "github-resolvane-testing-terraform-apply"):
            for resource in (
                change("aws_iam_role", after={"name": role_name, "path": "/"}),
                change("aws_iam_role_policy", after={"role": role_name}),
                change("aws_iam_role_policy_attachment", after={"role": role_name}),
            ):
                with self.subTest(role=role_name, kind=resource["type"]):
                    self.plan["resource_changes"] = [resource]
                    with self.assertRaises(CHECK.PlanCheckError):
                        CHECK.check_plan(self.plan)

    def test_boundary_removal_or_replacement_rejected(self):
        for boundary in (None, "arn:aws:iam::aws:policy/AdministratorAccess"):
            self.plan["resource_changes"] = [change("aws_iam_role", before=self.role, after={**self.role, "permissions_boundary": boundary})]
            with self.assertRaises(CHECK.PlanCheckError):
                CHECK.check_plan(self.plan)

    def test_role_outside_approved_path_rejected(self):
        self.plan["resource_changes"] = [change("aws_iam_role", after={**self.role, "name": "other", "path": "/other/"})]
        with self.assertRaises(CHECK.PlanCheckError):
            CHECK.check_plan(self.plan)

    def test_managed_policy_oidc_and_user_administration_rejected(self):
        for resource_type in ("aws_iam_policy", "aws_iam_openid_connect_provider", "aws_iam_user"):
            self.plan["resource_changes"] = [change(resource_type, after={})]
            with self.assertRaises(CHECK.PlanCheckError):
                CHECK.check_plan(self.plan)

    def test_error_does_not_expose_plan_values(self):
        secret = "sensitive-fixture-value"
        self.plan["resource_changes"] = [change("aws_iam_policy", after={"policy": secret})]
        with self.assertRaises(CHECK.PlanCheckError) as caught:
            CHECK.check_plan(self.plan)
        self.assertNotIn(secret, str(caught.exception))

    def test_existing_unbounded_role_requires_setup_identity(self):
        before = copy.deepcopy(self.role)
        before["permissions_boundary"] = None
        self.plan["resource_changes"] = [change("aws_iam_role", before=before, after=self.role)]
        with self.assertRaises(CHECK.PlanCheckError):
            CHECK.check_plan(self.plan)


if __name__ == "__main__":
    unittest.main()

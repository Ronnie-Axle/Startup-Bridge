import os
import unittest

os.environ.setdefault(
    "DATABASE_URL", "postgresql+asyncpg://test:test@localhost/startup_bridge_test"
)
os.environ.setdefault("SECRET_KEY", "test-secret-key-for-unit-tests-only")
os.environ.setdefault("S3_BUCKET_NAME", "test-bucket")
os.environ.setdefault("AWS_ACCESS_KEY_ID", "test-access-key")
os.environ.setdefault("AWS_SECRET_ACCESS_KEY", "test-secret-key")
os.environ.setdefault("AI_AGENT_API_KEY", "test-agent-key")

from pydantic import ValidationError

from app.api.v1.endpoints.investors import (
    _VALID_MATCH_STATUSES,
    InvestorProfileCreate,
    MatchStatusUpdate,
)
from app.models.compliance import CheckResult
from app.schemas.regulator import CheckUpdateRequest, StartupDecisionRequest


class InvestorSchemaTests(unittest.TestCase):
    def test_profile_defaults_to_empty_focus_and_stages(self):
        profile = InvestorProfileCreate()

        self.assertEqual(profile.investment_focus, [])
        self.assertEqual(profile.preferred_stages, [])

    def test_profile_rejects_negative_ticket_size(self):
        with self.assertRaises(ValidationError):
            InvestorProfileCreate(ticket_size_min_usd=-1)

    def test_match_status_update_requires_a_status(self):
        with self.assertRaises(ValidationError):
            MatchStatusUpdate()

    def test_supported_match_statuses(self):
        self.assertEqual(_VALID_MATCH_STATUSES, {"suggested", "contacted", "declined"})


class RegulatorSchemaTests(unittest.TestCase):
    def test_check_update_parses_result_enum(self):
        request = CheckUpdateRequest(result="pass", recommendations=["Upload TIN"])

        self.assertEqual(request.result, CheckResult.PASS)
        self.assertEqual(request.recommendations, ["Upload TIN"])

    def test_decision_accepts_known_values(self):
        for decision in ("approve", "reject", "request_action"):
            with self.subTest(decision=decision):
                request = StartupDecisionRequest(decision=decision)
                self.assertEqual(request.decision, decision)

    def test_decision_rejects_unknown_value(self):
        with self.assertRaises(ValidationError):
            StartupDecisionRequest(decision="maybe")


if __name__ == "__main__":
    unittest.main()

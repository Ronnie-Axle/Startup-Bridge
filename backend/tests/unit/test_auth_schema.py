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

from app.api.v1.endpoints.auth import RefreshRequest, RegisterRequest
from app.models.user import UserRole


class RegisterSchemaTests(unittest.TestCase):
    def test_register_defaults_to_founder(self):
        request = RegisterRequest(email="a@b.com", password="secret123", full_name="Alice")

        self.assertEqual(request.role, UserRole.FOUNDER)

    def test_register_allows_investor_role(self):
        request = RegisterRequest(
            email="a@b.com", password="secret123", full_name="Alice", role="investor"
        )

        self.assertEqual(request.role, UserRole.INVESTOR)

    def test_register_rejects_privileged_roles(self):
        for role in ("regulator", "admin"):
            with self.subTest(role=role):
                with self.assertRaises(ValidationError):
                    RegisterRequest(
                        email="a@b.com", password="secret123", full_name="Alice", role=role
                    )

    def test_register_rejects_over_long_password(self):
        with self.assertRaises(ValidationError):
            RegisterRequest(email="a@b.com", password="a" * 73, full_name="Alice")

    def test_register_rejects_short_password(self):
        with self.assertRaises(ValidationError):
            RegisterRequest(email="a@b.com", password="short", full_name="Alice")


class RefreshRequestSchemaTests(unittest.TestCase):
    def test_refresh_request_requires_token(self):
        with self.assertRaises(ValidationError):
            RefreshRequest()


if __name__ == "__main__":
    unittest.main()

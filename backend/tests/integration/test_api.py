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

from fastapi.testclient import TestClient

from app.core.database import get_db
from app.main import app


class _FakeResult:
    def scalars(self):
        return self

    def all(self):
        return []


class _FakeDatabase:
    async def execute(self, _statement):
        return _FakeResult()


class BackendApiIntegrationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        app.dependency_overrides[get_db] = lambda: _FakeDatabase()
        cls.client = TestClient(app)

    @classmethod
    def tearDownClass(cls):
        app.dependency_overrides.pop(get_db, None)

    def test_health_endpoint(self):
        response = self.client.get("/health")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["status"], "ok")

    def test_startup_creation_requires_an_authenticated_user(self):
        response = self.client.post(
            "/api/v1/startups/",
            json={"name": "Northstar", "sector": "Fintech"},
        )

        self.assertEqual(response.status_code, 401)

    def test_document_list_requires_authentication(self):
        response = self.client.get(
            "/api/v1/documents/", params={"startup_id": "startup-1"}
        )

        self.assertEqual(response.status_code, 401)

    def test_request_upload_url_requires_authentication(self):
        response = self.client.post(
            "/api/v1/documents/request-upload-url",
            data={
                "startup_id": "startup-1",
                "doc_type": "business_plan",
                "file_name": "plan.pdf",
                "mime_type": "application/pdf",
                "file_size_bytes": "1024",
            },
        )

        self.assertEqual(response.status_code, 401)

    def test_download_url_requires_authentication_or_internal_key(self):
        response = self.client.get("/api/v1/documents/doc-1/download-url")

        self.assertEqual(response.status_code, 401)

    def test_download_url_rejects_an_invalid_internal_key(self):
        response = self.client.get(
            "/api/v1/documents/doc-1/download-url",
            headers={"X-Internal-Key": "wrong-key"},
        )

        self.assertEqual(response.status_code, 401)

    def test_investor_profile_creation_requires_authentication(self):
        response = self.client.post(
            "/api/v1/investors/profile",
            json={"investment_focus": ["fintech"], "preferred_stages": ["mvp"]},
        )

        self.assertEqual(response.status_code, 401)

    def test_regulator_queue_requires_authentication(self):
        response = self.client.get("/api/v1/regulator/startups")

        self.assertEqual(response.status_code, 401)


if __name__ == "__main__":
    unittest.main()

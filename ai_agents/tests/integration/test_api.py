import os
import unittest

os.environ.setdefault("GEMINI_API_KEY", "test-api-key")
os.environ.setdefault("AI_AGENT_API_KEY", "test-agent-key")

from fastapi.testclient import TestClient

from main import app


class AgentApiIntegrationTests(unittest.TestCase):
    def setUp(self):
        self.client = TestClient(app)

    def test_health_endpoint(self):
        response = self.client.get("/health")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"status": "ok"})

    def test_investor_matching_requires_internal_api_key(self):
        response = self.client.post(
            "/match/investors",
            json={"startup_id": "startup-1"},
        )
        self.assertEqual(response.status_code, 422)

        response = self.client.post(
            "/match/investors",
            headers={"X-Api-Key": "wrong-key"},
            json={"startup_id": "startup-1"},
        )
        self.assertEqual(response.status_code, 403)

    def test_empty_investor_profiles_return_empty_match_result(self):
        response = self.client.post(
            "/match/investors",
            headers={"X-Api-Key": "test-agent-key"},
            json={"startup_id": "startup-1"},
        )
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["matches"], [])
        self.assertIsNone(response.json()["top_investor_id"])


if __name__ == "__main__":
    unittest.main()

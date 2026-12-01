import os
import unittest
from types import SimpleNamespace
from unittest.mock import AsyncMock, MagicMock

os.environ.setdefault("GEMINI_API_KEY", "test-api-key")
os.environ.setdefault("GOOGLE_API_KEY", "test-api-key")
os.environ.setdefault("AI_AGENT_API_KEY", "test-agent-key")

from agents.investor_matcher import InvestorMatcherAgent


class InvestorMatcherRuleTests(unittest.TestCase):
    def setUp(self):
        self.matcher = InvestorMatcherAgent.__new__(InvestorMatcherAgent)

    def test_stage_matches_when_preference_is_empty_or_contains_stage(self):
        self.assertTrue(self.matcher._stage_matches("seed", []))
        self.assertTrue(self.matcher._stage_matches("seed", ["seed", "growth"]))
        self.assertFalse(self.matcher._stage_matches("idea", ["seed"]))

    def test_ticket_fit_includes_boundaries(self):
        self.assertTrue(self.matcher._ticket_fits(100_000, 100_000, 500_000))
        self.assertFalse(self.matcher._ticket_fits(99_999, 100_000, 500_000))
        self.assertFalse(self.matcher._ticket_fits(500_001, 100_000, 500_000))
        self.assertTrue(self.matcher._ticket_fits(None, 100_000, 500_000))


class _FakeEmbeddings:
    """Offline stand-in for GoogleGenerativeAIEmbeddings."""

    def __init__(self, startup_vector, investor_vectors):
        self.aembed_query = AsyncMock(return_value=startup_vector)
        self.aembed_documents = AsyncMock(return_value=investor_vectors)


class _FakeRationalePrompt:
    """`prompt | llm` returns this object; ainvoke yields a fake response."""

    def __or__(self, other):
        return self

    async def ainvoke(self, _inputs):
        return SimpleNamespace(content="Reasonable fit.")


class InvestorMatcherBatchTests(unittest.IsolatedAsyncioTestCase):
    def _build_agent(self, investor_vectors):
        agent = InvestorMatcherAgent.__new__(InvestorMatcherAgent)
        agent.embeddings = _FakeEmbeddings([1.0, 0.0], investor_vectors)
        agent.llm = MagicMock()
        agent.rationale_prompt = _FakeRationalePrompt()
        return agent

    async def test_single_batch_embedding_call_and_sorted_matches(self):
        profiles = [
            {
                "id": "inv-low",
                "investment_focus": ["health"],
                "bio": "",
                "preferred_stages": ["series-a"],
            },
            {
                "id": "inv-high",
                "investment_focus": ["fintech"],
                "bio": "",
                "preferred_stages": ["seed"],
                "ticket_size_min_usd": 10_000,
                "ticket_size_max_usd": 1_000_000,
            },
        ]
        # Low match first, high match second (to prove sorting, not input order).
        agent = self._build_agent([[0.0, 1.0], [1.0, 0.0]])

        result = await agent.match(
            startup_id="startup-1",
            startup_description="fintech seed startup",
            startup_sector="fintech",
            startup_stage="seed",
            raise_amount_usd=50_000,
            investor_profiles=profiles,
        )

        # Exactly one batched call for all investors, one query embed.
        agent.embeddings.aembed_documents.assert_awaited_once()
        agent.embeddings.aembed_query.assert_awaited_once()

        (batch_texts,), _ = agent.embeddings.aembed_documents.call_args
        self.assertEqual(len(batch_texts), 2)

        self.assertEqual([m.investor_id for m in result.matches], ["inv-high", "inv-low"])
        self.assertGreater(result.matches[0].score, result.matches[1].score)
        self.assertEqual(result.top_investor_id, "inv-high")

    async def test_empty_investor_profiles_return_early_without_embedding(self):
        agent = self._build_agent([])
        result = await agent.match(
            startup_id="startup-1",
            startup_description="fintech seed startup",
            startup_sector="fintech",
            startup_stage="seed",
            raise_amount_usd=None,
            investor_profiles=[],
        )
        self.assertEqual(result.matches, [])
        self.assertIsNone(result.top_investor_id)
        agent.embeddings.aembed_documents.assert_not_awaited()
        agent.embeddings.aembed_query.assert_not_awaited()


if __name__ == "__main__":
    unittest.main()


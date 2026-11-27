import unittest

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


if __name__ == "__main__":
    unittest.main()

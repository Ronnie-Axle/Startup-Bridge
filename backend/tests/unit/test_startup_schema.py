import unittest

from pydantic import ValidationError

from app.schemas.startup import StartupCreate
from app.models.startup import StartupStage


class StartupSchemaTests(unittest.TestCase):
    def test_startup_create_applies_default_stage_and_district(self):
        startup = StartupCreate(name="Northstar", sector="Fintech")

        self.assertEqual(startup.stage, StartupStage.IDEA)
        self.assertEqual(startup.district, "Kampala")

    def test_startup_create_rejects_too_short_name(self):
        with self.assertRaises(ValidationError):
            StartupCreate(name="X", sector="Fintech")


if __name__ == "__main__":
    unittest.main()

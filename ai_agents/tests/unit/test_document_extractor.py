import os
import unittest

os.environ.setdefault("GEMINI_API_KEY", "test-api-key")
os.environ.setdefault("GOOGLE_API_KEY", "test-api-key")
os.environ.setdefault("AI_AGENT_API_KEY", "test-agent-key")

from agents.document_extractor import DocumentExtractorAgent


class NeedsVisionTests(unittest.TestCase):
    def setUp(self):
        self.agent = DocumentExtractorAgent.__new__(DocumentExtractorAgent)

    def test_image_mime_types_need_vision(self):
        for mime in ("image/png", "image/jpeg", "image/webp"):
            self.assertTrue(self.agent._needs_vision("", mime))

    def test_pdf_with_near_empty_text_needs_vision(self):
        self.assertTrue(self.agent._needs_vision("", "application/pdf"))
        self.assertTrue(self.agent._needs_vision("   \n\t ", "application/pdf"))
        self.assertTrue(self.agent._needs_vision("tiny", "application/pdf"))

    def test_pdf_with_substantial_text_does_not_need_vision(self):
        self.assertFalse(self.agent._needs_vision("a" * 250, "application/pdf"))

    def test_non_image_non_pdf_never_needs_vision(self):
        docx_mime = "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        self.assertFalse(self.agent._needs_vision("", docx_mime))
        self.assertFalse(self.agent._needs_vision("short", "text/plain"))

    def test_extract_text_returns_empty_string_for_images(self):
        self.assertEqual(self.agent.extract_text(b"\x89PNG\r\n\x1a\n binary junk", "image/png"), "")
        self.assertEqual(self.agent.extract_text(b"\xff\xd8\xff\xe0 binary junk", "image/jpeg"), "")


class VisionContentBlockTests(unittest.TestCase):
    def setUp(self):
        self.agent = DocumentExtractorAgent.__new__(DocumentExtractorAgent)

    def test_image_block_uses_image_url_data_uri(self):
        block = self.agent._vision_content_block(b"abc", "image/png")
        self.assertEqual(block["type"], "image_url")
        self.assertTrue(block["image_url"]["url"].startswith("data:image/png;base64,"))

    def test_pdf_block_uses_media_block(self):
        block = self.agent._vision_content_block(b"abc", "application/pdf")
        self.assertEqual(block["type"], "media")
        self.assertEqual(block["mime_type"], "application/pdf")
        self.assertIn("data", block)


if __name__ == "__main__":
    unittest.main()

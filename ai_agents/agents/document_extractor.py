"""
Document Extractor Agent
Reads uploaded PDFs/DOCX/images and extracts structured fields
relevant to Ugandan regulatory compliance.
"""
from langchain_google_genai import ChatGoogleGenerativeAI
from langchain.prompts import ChatPromptTemplate
from langchain.output_parsers import PydanticOutputParser
from langchain_core.messages import HumanMessage
from pydantic import BaseModel, Field
from typing import Optional, List
import base64
import logging
import PyPDF2
import docx
import io
import os

_GOOGLE_API_KEY = os.environ.get("GOOGLE_API_KEY") or os.environ.get("GEMINI_API_KEY")
# Google retires / rate-limits model versions, so allow overriding the default.
_MODEL = os.environ.get("GEMINI_MODEL") or "gemini-3.6-flash"

logger = logging.getLogger(__name__)

# Mime types that carry no extractable text and must be handled by vision.
_IMAGE_MIME_TYPES = {"image/png", "image/jpeg", "image/webp"}

# A PDF whose PyPDF2 extraction yields fewer than this many characters is
# assumed to be a scanned document and is routed to the vision path.
_VISION_MIN_TEXT_CHARS = 200


class ExtractedDocumentData(BaseModel):
    company_name: Optional[str] = Field(None, description="Registered company name")
    registration_number: Optional[str] = Field(None, description="URSB registration number")
    tin_number: Optional[str] = Field(None, description="URA Tax Identification Number")
    sector: Optional[str] = Field(None, description="Business sector / industry")
    business_activities: List[str] = Field(default_factory=list, description="Described business activities")
    financial_figures: Optional[dict] = Field(None, description="Revenue, capital, funding amounts mentioned")
    environmental_mentions: bool = Field(False, description="Whether environmental impact is discussed")
    financial_service_flag: bool = Field(False, description="Whether the business provides financial services")
    telecom_flag: bool = Field(False, description="Whether the business involves telecoms / spectrum use")
    procurement_flag: bool = Field(False, description="Whether the document mentions government procurement")
    summary: str = Field(..., description="2-3 sentence plain-language summary")
    confidence: float = Field(..., ge=0.0, le=1.0, description="Extraction confidence score")


class DocumentExtractorAgent:
    def __init__(self, model: str = _MODEL):
        self.llm = ChatGoogleGenerativeAI(model=model, temperature=0, google_api_key=_GOOGLE_API_KEY)
        self.parser = PydanticOutputParser(pydantic_object=ExtractedDocumentData)
        self.prompt = ChatPromptTemplate.from_messages([
            (
                "system",
                "You are a document analysis specialist for the Ugandan startup regulatory ecosystem. "
                "Extract structured compliance-relevant information from business documents. "
                "Focus on details relevant to URA (tax), URSB (registration), NEMA (environment), "
                "BOU/FIA (financial services), UCC (telecoms), and PPDA (government procurement).\n\n"
                "{format_instructions}",
            ),
            ("human", "Document text:\n\n{document_text}"),
        ])

    def extract_text(self, file_bytes: bytes, mime_type: str) -> str:
        if mime_type == "application/pdf":
            reader = PyPDF2.PdfReader(io.BytesIO(file_bytes))
            return "\n".join(page.extract_text() or "" for page in reader.pages)
        elif mime_type in (
            "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
            "application/msword",
        ):
            doc = docx.Document(io.BytesIO(file_bytes))
            return "\n".join(p.text for p in doc.paragraphs)
        elif mime_type in _IMAGE_MIME_TYPES:
            # Images carry no extractable text; they are handled by the vision path.
            return ""
        else:
            # Treat as plain text
            return file_bytes.decode("utf-8", errors="ignore")

    def _needs_vision(self, text: str, mime_type: str) -> bool:
        """Return True when the document must be analyzed as an image (vision)."""
        if mime_type in _IMAGE_MIME_TYPES:
            return True
        if mime_type == "application/pdf":
            # Scanned PDFs yield little/no text via PyPDF2.
            return len(text.strip()) < _VISION_MIN_TEXT_CHARS
        return False

    def _vision_content_block(self, file_bytes: bytes, mime_type: str) -> dict:
        """Build a langchain-google-genai multimodal content block."""
        b64 = base64.b64encode(file_bytes).decode()
        if mime_type in _IMAGE_MIME_TYPES:
            return {"type": "image_url", "image_url": {"url": f"data:{mime_type};base64,{b64}"}}
        # Default to media (used for PDFs).
        return {"type": "media", "mime_type": "application/pdf", "data": b64}

    async def analyze_vision(self, file_bytes: bytes, mime_type: str) -> ExtractedDocumentData:
        """Send raw bytes to Gemini as a multimodal message and parse the result."""
        media_block = self._vision_content_block(file_bytes, mime_type)
        instruction = (
            "You are a document analysis specialist for the Ugandan startup regulatory ecosystem. "
            "Extract structured compliance-relevant information from the attached document. "
            "Focus on details relevant to URA (tax), URSB (registration), NEMA (environment), "
            "BOU/FIA (financial services), UCC (telecoms), and PPDA (government procurement).\n\n"
            f"{self.parser.get_format_instructions()}\n\n"
            "Analyze the attached document and return the structured data."
        )
        message = HumanMessage(content=[media_block, {"type": "text", "text": instruction}])
        response = await self.llm.ainvoke([message])

        content = response.content
        if isinstance(content, list):
            content = "".join(
                part.get("text", "") if isinstance(part, dict) else str(part) for part in content
            )
        return self.parser.parse(content)

    async def analyze(self, file_bytes: bytes, mime_type: str) -> ExtractedDocumentData:
        text = ""
        try:
            text = self.extract_text(file_bytes, mime_type)
        except Exception as exc:  # noqa: BLE001 - never crash on a bad file
            logger.warning("Text extraction failed for mime_type=%s: %s", mime_type, exc)

        if self._needs_vision(text, mime_type):
            try:
                return await self.analyze_vision(file_bytes, mime_type)
            except Exception as exc:  # noqa: BLE001 - fail safe to the text path
                logger.warning(
                    "Vision analysis failed for mime_type=%s (%s); falling back to text path",
                    mime_type,
                    exc,
                )

        # Truncate to 12000 chars to stay within context limits
        truncated = text[:12000]

        chain = self.prompt | self.llm | self.parser
        result = await chain.ainvoke({
            "document_text": truncated,
            "format_instructions": self.parser.get_format_instructions(),
        })
        return result

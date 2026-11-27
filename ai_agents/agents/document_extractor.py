"""
Document Extractor Agent
Reads uploaded PDFs/DOCX/images and extracts structured fields
relevant to Ugandan regulatory compliance.
"""
from langchain_google_genai import ChatGoogleGenerativeAI
from langchain.prompts import ChatPromptTemplate
from langchain.output_parsers import PydanticOutputParser
from pydantic import BaseModel, Field
from typing import Optional, List
import PyPDF2
import docx
import io
import os

_GOOGLE_API_KEY = os.environ.get("GOOGLE_API_KEY") or os.environ.get("GEMINI_API_KEY")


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
    def __init__(self, model: str = "gemini-2.0-flash"):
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
        else:
            # Treat as plain text
            return file_bytes.decode("utf-8", errors="ignore")

    async def analyze(self, file_bytes: bytes, mime_type: str) -> ExtractedDocumentData:
        text = self.extract_text(file_bytes, mime_type)
        # Truncate to 12000 chars to stay within context limits
        truncated = text[:12000]

        chain = self.prompt | self.llm | self.parser
        result = await chain.ainvoke({
            "document_text": truncated,
            "format_instructions": self.parser.get_format_instructions(),
        })
        return result

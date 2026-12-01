"""Transactional e-mail delivery.

Supports SendGrid (HTTP API) and plain SMTP. When neither is configured the
message is logged instead of sent, so local development works without
credentials while production can enable real delivery via env vars.
"""
import asyncio
import logging
import smtplib
from email.message import EmailMessage

import httpx

from app.core.config import settings

logger = logging.getLogger(__name__)

_SENDGRID_URL = "https://api.sendgrid.com/v3/mail/send"


async def send_email(to_email: str, subject: str, html_body: str) -> bool:
    if settings.SENDGRID_API_KEY:
        try:
            async with httpx.AsyncClient(timeout=15.0) as client:
                resp = await client.post(
                    _SENDGRID_URL,
                    headers={
                        "Authorization": f"Bearer {settings.SENDGRID_API_KEY}",
                        "Content-Type": "application/json",
                    },
                    json={
                        "personalizations": [{"to": [{"email": to_email}]}],
                        "from": {"email": settings.EMAILS_FROM_EMAIL},
                        "subject": subject,
                        "content": [{"type": "text/html", "value": html_body}],
                    },
                )
                resp.raise_for_status()
            return True
        except Exception as exc:  # pragma: no cover - network path
            logger.warning("SendGrid delivery failed for %s: %s", to_email, exc)
            return False

    if settings.SMTP_HOST:
        try:
            await asyncio.to_thread(_send_smtp, to_email, subject, html_body)
            return True
        except Exception as exc:  # pragma: no cover - network path
            logger.warning("SMTP delivery failed for %s: %s", to_email, exc)
            return False

    logger.info("[email suppressed] to=%s subject=%s", to_email, subject)
    return False


def _send_smtp(to_email: str, subject: str, html_body: str) -> None:
    message = EmailMessage()
    message["From"] = settings.EMAILS_FROM_EMAIL
    message["To"] = to_email
    message["Subject"] = subject
    message.set_content(html_body, subtype="html")
    with smtplib.SMTP(settings.SMTP_HOST, settings.SMTP_PORT) as server:
        server.starttls()
        server.send_message(message)


async def send_verification_email(to_email: str, token: str) -> bool:
    link = f"{settings.FRONTEND_URL}/verify-email?token={token}"
    return await send_email(
        to_email,
        "Verify your Startup-Bridge account",
        f"<p>Welcome to Startup-Bridge.</p>"
        f"<p>Confirm your e-mail address to activate your account:</p>"
        f'<p><a href="{link}">Verify my e-mail</a></p>'
        f"<p>This link expires in 24 hours.</p>",
    )


async def send_compliance_status_email(
    to_email: str, startup_name: str, status_value: str, summary: str
) -> bool:
    return await send_email(
        to_email,
        f"Compliance update for {startup_name}",
        f"<p>The compliance status for <strong>{startup_name}</strong> is now "
        f"<strong>{status_value}</strong>.</p><p>{summary}</p>",
    )

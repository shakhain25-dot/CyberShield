"""Optional SMTP delivery for password-reset links.

If SMTP is not configured, reset links are written to the server log instead of
pretending an email was sent. The reset-token URL is never returned by the API.
"""

from __future__ import annotations

import logging
import smtplib
from email.message import EmailMessage
from urllib.parse import quote

from .config import get_settings

logger = logging.getLogger("cybershield.auth")


def smtp_configured() -> bool:
    settings = get_settings()
    return bool(settings.smtp_host and settings.smtp_from)


def build_reset_link(raw_token: str) -> str:
    settings = get_settings()
    base = settings.reset_url_base
    separator = "&" if "?" in base else "?"
    return f"{base}{separator}token={quote(raw_token)}"


def send_password_reset_email(to_email: str, reset_link: str) -> bool:
    """Send the reset email when SMTP is configured. Returns True on success."""
    settings = get_settings()
    if not smtp_configured():
        return False

    message = EmailMessage()
    message["Subject"] = "CyberShield AI - Password Reset"
    message["From"] = settings.smtp_from
    message["To"] = to_email
    message.set_content(
        "A password reset was requested for your CyberShield AI account.\n\n"
        f"Use this link to reset your password: {reset_link}\n\n"
        f"The link expires in {settings.reset_token_expire_minutes} minutes.\n"
        "If you did not request this, you can ignore this email."
    )

    try:
        with smtplib.SMTP(settings.smtp_host, settings.smtp_port, timeout=10) as server:
            if settings.smtp_use_tls:
                server.starttls()
            if settings.smtp_username:
                server.login(settings.smtp_username, settings.smtp_password)
            server.send_message(message)
        return True
    except Exception:  # noqa: BLE001 - delivery failure must not leak details
        logger.exception("Failed to send password reset email via configured SMTP server.")
        return False


def log_reset_link(email: str, reset_link: str) -> None:
    """Development fallback when SMTP is not configured."""
    logger.warning(
        "Password reset requested for %s. SMTP is not configured, so no email was sent. "
        "Development reset link (server log only): %s",
        email,
        reset_link,
    )

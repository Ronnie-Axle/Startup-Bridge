"""Local-disk storage for small user-uploaded media (e.g. startup logos).

Documents are stored in S3/MinIO, but profile images must persist even when
object storage is not reachable (local development). Files written here are
served by the ``/media`` static mount configured in ``app.main``.
"""
from pathlib import Path
import uuid

from app.core.config import settings

_IMAGE_EXTENSIONS = {
    "image/png": "png",
    "image/jpeg": "jpg",
    "image/jpg": "jpg",
    "image/webp": "webp",
    "image/gif": "gif",
}


class MediaService:
    def __init__(self) -> None:
        root = Path(settings.MEDIA_ROOT)
        if not root.is_absolute():
            # app/services/media.py -> backend/
            root = (Path(__file__).resolve().parents[2] / root).resolve()
        self.root = root
        self.root.mkdir(parents=True, exist_ok=True)

    def image_extension(self, mime_type: str | None) -> str | None:
        """Return a safe file extension for a supported image MIME type, else None."""
        return _IMAGE_EXTENSIONS.get((mime_type or "").lower())

    def save_bytes(self, content: bytes, subdir: str, extension: str) -> str:
        """Persist ``content`` under ``subdir`` and return its public URL path."""
        extension = extension.lstrip(".").lower() or "bin"
        relative = Path(subdir) / f"{uuid.uuid4()}.{extension}"
        destination = self.root / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(content)
        prefix = settings.MEDIA_URL_PREFIX.rstrip("/")
        return f"{prefix}/{relative.as_posix()}"


media_service = MediaService()

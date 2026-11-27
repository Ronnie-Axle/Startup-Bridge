import boto3
from botocore.exceptions import ClientError
from app.core.config import settings
import mimetypes
import uuid


class StorageService:
    """Wraps AWS S3 or MinIO for document storage."""

    def __init__(self):
        kwargs = dict(
            region_name=settings.S3_REGION,
            aws_access_key_id=settings.AWS_ACCESS_KEY_ID,
            aws_secret_access_key=settings.AWS_SECRET_ACCESS_KEY,
        )
        if settings.S3_ENDPOINT_URL:
            kwargs["endpoint_url"] = settings.S3_ENDPOINT_URL
        self.client = boto3.client("s3", **kwargs)
        self.bucket = settings.S3_BUCKET_NAME

    def generate_key(self, startup_id: str, file_name: str, doc_type: str) -> str:
        ext = file_name.rsplit(".", 1)[-1] if "." in file_name else "bin"
        return f"startups/{startup_id}/{doc_type}/{uuid.uuid4()}.{ext}"

    def presigned_upload_url(self, s3_key: str, mime_type: str, expires: int = 900) -> str:
        """Return a presigned PUT URL the mobile client uses to upload directly."""
        return self.client.generate_presigned_url(
            "put_object",
            Params={"Bucket": self.bucket, "Key": s3_key, "ContentType": mime_type},
            ExpiresIn=expires,
        )

    def presigned_download_url(self, s3_key: str, expires: int = 3600) -> str:
        return self.client.generate_presigned_url(
            "get_object",
            Params={"Bucket": self.bucket, "Key": s3_key},
            ExpiresIn=expires,
        )

    def delete_object(self, s3_key: str) -> None:
        try:
            self.client.delete_object(Bucket=self.bucket, Key=s3_key)
        except ClientError as e:
            raise RuntimeError(f"S3 delete failed: {e}") from e

    def get_object_bytes(self, s3_key: str) -> bytes:
        response = self.client.get_object(Bucket=self.bucket, Key=s3_key)
        return response["Body"].read()


storage_service = StorageService()

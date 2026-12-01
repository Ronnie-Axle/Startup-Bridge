from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from app.core.config import settings
from app.api.v1.router import api_router
from app.services.media import media_service

app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    docs_url="/api/docs",
    redoc_url="/api/redoc",
    openapi_url="/api/openapi.json",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(api_router, prefix=settings.API_V1_STR)

# Serve locally-stored media (profile images) when object storage is unavailable.
app.mount(
    settings.MEDIA_URL_PREFIX,
    StaticFiles(directory=str(media_service.root)),
    name="media",
)


@app.get("/health")
async def health():
    return {"status": "ok", "version": settings.APP_VERSION}

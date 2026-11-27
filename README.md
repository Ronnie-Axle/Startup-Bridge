# Startup-Bridge 

> A platform connecting Ugandan startups with the right regulatory desks and investors.

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│  Flutter Mobile App (iOS / Android)                             │
│  • Auth, startup profile, document uploads, compliance status   │
│  • Direct-to-S3 uploads via presigned URLs                      │
└──────────────────────┬──────────────────────────────────────────┘
                       │ HTTPS / REST
┌──────────────────────▼──────────────────────────────────────────┐
│  Nginx Reverse Proxy                                            │
└──────────────────────┬──────────────────────────────────────────┘
                       │
          ┌────────────▼────────────┐
          │  FastAPI Backend :8000  │
          │  • Auth (JWT)           │
          │  • Startup CRUD         │
          │  • Document management  │
          │  • Compliance states    │
          │  • Investor matching    │
          └────┬──────────┬─────────┘
               │          │
       Celery  │          │ async HTTP
       workers │          │
               │   ┌──────▼──────────────────────────┐
               │   │  AI Agent Service :8001          │
               │   │  • DocumentExtractorAgent        │
               │   │  │  (PDF/DOCX → structured data) │
               │   │  • ComplianceRouterAgent         │
               │   │  │  (LLM → regulatory desk map)  │
               │   │  • InvestorMatcherAgent          │
               │   │  │  (embeddings + rules → scores)│
               │   │  • AnalysisPipeline              │
               │   │    (orchestrates the three above)│
               │   └──────────────────────────────────┘
               │
   ┌───────────▼───────────────────────────────────────────────┐
   │  Infrastructure                                           │
   │  PostgreSQL (startups, documents, compliance, investors)  │
   │  Redis        (Celery broker + result backend)            │
   │  MinIO / S3   (document blob storage)                     │
   └───────────────────────────────────────────────────────────┘
```

---

## Ugandan Regulatory Desks

| Code  | Body                                              | Applies to                          |
|-------|---------------------------------------------------|-------------------------------------|
| URSB  | Uganda Registration Services Bureau               | All startups (mandatory)            |
| URA   | Uganda Revenue Authority                          | All startups — TIN (mandatory)      |
| NEMA  | National Environment Management Authority         | Manufacturing, mining, agri         |
| FIA   | Financial Intelligence Authority                  | Fintech, lending, remittances       |
| BOU   | Bank of Uganda                                    | Deposit-taking, mobile money        |
| UCC   | Uganda Communications Commission                  | Telecoms, internet services         |
| PPDA  | Public Procurement & Disposal of Public Assets    | Govt supplier registration          |
| UNBS  | Uganda National Bureau of Standards               | Product manufacturers               |

---

## Folder Structure

```
startup-bridge/
├── backend/                    # FastAPI backend service
│   ├── app/
│   │   ├── api/v1/endpoints/   # auth, startups, documents, investors
│   │   ├── core/               # config, database, security
│   │   ├── models/             # SQLAlchemy ORM models
│   │   ├── schemas/            # Pydantic request/response schemas
│   │   ├── services/           # storage, compliance state machine
│   │   └── workers/            # Celery tasks
│   ├── alembic/                # Database migrations
│   ├── Dockerfile
│   ├── requirements.txt
│   └── .env.example
│
├── ai_agents/                  # AI Agent microservice
│   ├── agents/
│   │   ├── document_extractor.py   # PDF/DOCX → structured fields
│   │   ├── compliance_router.py    # LLM desk routing
│   │   └── investor_matcher.py     # Embedding + rule matching
│   ├── pipelines/
│   │   └── analysis_pipeline.py    # Orchestrates all three agents
│   ├── main.py                     # FastAPI entry point
│   ├── Dockerfile
│   └── requirements.txt
│
├── mobile/                     # Flutter mobile app
│   ├── lib/
│   │   ├── core/               # constants, theme, network, utils
│   │   ├── data/
│   │   │   ├── models/         # Dart data classes
│   │   │   ├── repositories/   # API + local storage
│   │   │   └── datasources/
│   │   └── presentation/
│   │       ├── screens/        # auth, dashboard, documents, compliance, investor
│   │       ├── blocs/          # BLoC state management
│   │       └── widgets/
│   └── pubspec.yaml
│
├── infra/
│   ├── nginx/nginx.conf        # Reverse proxy + TLS
│   ├── docker/                 # Additional Dockerfiles
│   ├── terraform/              # Cloud provisioning (AWS/GCP)
│   └── k8s/                    # Kubernetes manifests
│
├── shared/
│   └── schemas/                # API contracts shared across services
│
├── docker-compose.yml          # Full local development stack
└── .env.example
```

---

## Document Upload Flow

```
Mobile App                  Backend                   S3 / MinIO          AI Agents
    │                          │                           │                   │
    │── POST /request-upload ──▶                           │                   │
    │◀──── {presigned_url} ────│                           │                   │
    │                          │                           │                   │
    │── PUT file bytes ─────────────────────────────────▶ │                   │
    │◀── 200 OK ───────────────────────────────────────── │                   │
    │                          │                           │                   │
    │── POST /confirm-upload ──▶                           │                   │
    │                          │── Celery task ────────────────────────────▶  │
    │                          │                           │   extract + route │
    │◀── {document_id, queued} │                           │◀─ analysis result │
    │                          │── update DB ─────────────────                │
    │                          │                           │                   │
    │── GET /compliance ───────▶                           │                   │
    │◀── {desks, status} ──────│                           │                   │
```

---

## Compliance State Machine

```
PENDING ──(documents uploaded)──▶ IN_REVIEW
IN_REVIEW ──(AI + regulator pass)──▶ COMPLIANT
IN_REVIEW ──(gaps found)──────────▶ ACTION_REQUIRED
ACTION_REQUIRED ──(resubmit)──────▶ IN_REVIEW
IN_REVIEW ──(hard failure)────────▶ NON_COMPLIANT
```

---

## Quick Start (Local Development)

```bash
# 1. Clone and configure
cp .env.example .env
cp backend/.env.example backend/.env
# Edit both .env files with your OPENAI_API_KEY and secrets

# 2. Start all services
docker-compose up --build

# 3. Run migrations
docker-compose exec backend alembic upgrade head

# 4. Access
#   API docs:        http://localhost:8000/api/docs
#   AI Agent docs:   http://localhost:8001/docs
#   MinIO console:   http://localhost:9001  (minio_access_key / minio_secret_key)
```

---

## Tests

The backend and AI service use Python's `unittest` discovery. Run each suite
from its service directory after installing that service's `requirements.txt`:

```bash
cd backend
python -m unittest discover -s tests -p "test_*.py"

cd ../ai_agents
python -m unittest discover -s tests -p "test_*.py"
```

Run the Flutter unit, widget, and API-repository integration tests with:

```bash
cd mobile
flutter test
```

---

## Tech Stack

| Layer         | Technology                                      |
|---------------|-------------------------------------------------|
| Mobile        | Flutter 3, BLoC, Dio, go_router                 |
| API Backend   | Python 3.12, FastAPI, SQLAlchemy 2 (async)      |
| AI Agents     | LangChain, GPT-4o, OpenAI Embeddings            |
| Task Queue    | Celery + Redis                                  |
| Database      | PostgreSQL 16                                   |
| Object Store  | AWS S3 (prod) / MinIO (dev)                     |
| Auth          | JWT (HS256) with refresh token rotation         |
| Infra         | Docker Compose (dev), Nginx, Terraform + K8s   |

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
          │  • Regulator review     │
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
│   │   ├── api/v1/endpoints/   # auth, startups, documents, investors, regulator
│   │   ├── core/               # config, database, security, access, dependencies, ratelimit
│   │   ├── models/             # SQLAlchemy ORM models
│   │   ├── schemas/            # Pydantic request/response schemas
│   │   ├── services/           # storage, compliance state machine, audit, notifications
│   │   └── workers/            # Celery tasks (analysis, matching)
│   ├── alembic/                # Database migrations
│   ├── tests/                  # unit/ + integration/ (unittest discovery)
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
│   ├── tests/
│   ├── main.py                     # FastAPI entry point
│   ├── Dockerfile
│   └── requirements.txt
│
├── mobile/                     # Flutter mobile app
│   ├── lib/
│   │   ├── core/               # constants, theme, network, widgets
│   │   ├── data/
│   │   │   ├── models/         # Dart data classes
│   │   │   └── repositories/   # API repositories
│   │   └── presentation/
│   │       ├── screens/        # auth, dashboard, documents, compliance, investor
│   │       └── blocs/          # BLoC state management
│   ├── test/                   # unit/ + integration/ widget & repository tests
│   └── pubspec.yaml
│
├── infra/
│   └── nginx/nginx.conf        # Reverse proxy + TLS termination
│
├── shared/
│   ├── schemas/                # API contracts shared across services
│   └── proto/                  # Reserved for protobuf contracts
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

## Roles & Access

Every endpoint requires a JWT access token except `/auth/register`, `/auth/login`,
`/auth/refresh`, and `/auth/verify-email`. Authorization is enforced with a
role/ownership dependency (`require_role`, `get_owned_startup`, `get_owned_document`),
so users can never read or mutate another tenant's startup or documents.

| Role        | Scope                                                                 |
|-------------|-----------------------------------------------------------------------|
| `founder`   | Own startups and their documents; triggers analysis.                  |
| `investor`  | Browses the startup marketplace; own investor profile and matches.    |
| `regulator` | Reads the review queue for **their own desk** and records decisions.  |
| `admin`     | Full access across all desks and tenants.                             |

Privileged roles (`regulator`, `admin`) are provisioned by an administrator and
cannot be self-assigned at public registration.

---

## API Surface

All routes are served under `/api/v1`. Interactive docs are at `/api/docs`.

### Auth — `/auth`
| Method | Path                  | Auth | Purpose                                      |
|--------|-----------------------|------|----------------------------------------------|
| POST   | `/register`           | –    | Create a `founder` or `investor` account.    |
| POST   | `/login`              | –    | OAuth2 password grant → access + refresh.    |
| POST   | `/refresh`            | –    | Rotate refresh token → new token pair.       |
| POST   | `/logout`             | Yes  | Revoke all outstanding refresh tokens.       |
| POST   | `/verify-email`       | –    | Confirm an email-verification token.         |
| POST   | `/resend-verification`| Yes  | Re-send the verification email.              |
| GET    | `/me`                 | Yes  | Current user profile.                        |

### Startups — `/startups`
| Method | Path                       | Auth | Purpose                                        |
|--------|----------------------------|------|------------------------------------------------|
| POST   | `/`                        | Yes  | Create a startup (verified founders).          |
| GET    | `/`                        | Yes  | List/search (founders see only their own).     |
| GET    | `/{startup_id}`            | Yes  | Startup detail.                                |
| PATCH  | `/{startup_id}`            | Yes  | Update (owner only).                           |
| POST   | `/{startup_id}/analyze`    | Yes  | Enqueue compliance + matching (202).           |
| GET    | `/{startup_id}/analysis`   | Yes  | Poll analysis status/result.                   |
| GET    | `/{startup_id}/compliance` | Yes  | Compliance status + assigned desks.            |

### Documents — `/documents`
| Method | Path                       | Auth | Purpose                                            |
|--------|----------------------------|------|----------------------------------------------------|
| GET    | `/`                        | Yes  | List documents for a startup (owner).              |
| POST   | `/request-upload-url`      | Yes  | Validate mime/size, return a presigned PUT URL.    |
| POST   | `/confirm-upload`          | Yes  | Mark uploaded, enqueue AI analysis.                |
| GET    | `/{document_id}`           | Yes  | Document metadata (owner).                         |
| GET    | `/{document_id}/download-url` | Yes/Internal | Presigned download URL (owner or `X-Internal-Key`). |

### Investors — `/investors`
| Method | Path                              | Auth | Purpose                                       |
|--------|-----------------------------------|------|-----------------------------------------------|
| POST   | `/profile`                        | Yes  | Create investor profile (investor only).      |
| GET    | `/profile/me`                     | Yes  | Own investor profile.                         |
| PATCH  | `/profile/me`                     | Yes  | Update own profile.                           |
| GET    | `/matches/{startup_id}`           | Yes  | Ranked investor matches for a startup (owner).|
| POST   | `/matches/{startup_id}/refresh`   | Yes  | Re-run matching (202, owner).                 |
| PATCH  | `/matches/{match_id}`             | Yes  | Update match status (admin/ investor/ founder).|

### Regulator — `/regulator`
| Method | Path                          | Auth | Purpose                                       |
|--------|-------------------------------|------|-----------------------------------------------|
| GET    | `/startups`                   | Yes  | Desk-scoped review queue.                     |
| GET    | `/startups/{startup_id}`      | Yes  | Full review view (checks + documents).        |
| GET    | `/startups/{startup_id}/checks` | Yes | Compliance checks for a startup.             |
| PATCH  | `/checks/{check_id}`          | Yes  | Record a check result (desk-scoped).          |
| POST   | `/startups/{startup_id}/decision` | Yes | Approve / reject / request action.         |

---

## Quick Start (Local Development)

```bash
# 1. Clone and configure
cp .env.example .env
cp backend/.env.example backend/.env
# Edit both .env files with your GEMINI_API_KEY and secrets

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

| Layer         | Technology                                                        |
|---------------|-------------------------------------------------------------------|
| Mobile        | Flutter 3, BLoC, Dio, go_router, flutter_secure_storage           |
| API Backend   | Python 3.12, FastAPI, SQLAlchemy 2 (async), Alembic, Pydantic v2  |
| AI Agents     | langchain-google-genai, Gemini `gemini-2.0-flash`, `text-embedding-004` |
| Task Queue    | Celery + Redis (worker + beat)                                    |
| Database      | PostgreSQL 17                                                     |
| Object Store  | AWS S3 (prod) / MinIO (dev) via presigned URLs                    |
| Auth          | JWT (HS256) + rotating refresh tokens, RBAC, email verification   |
| Infra         | Docker Compose (dev), Nginx reverse proxy + TLS                   |

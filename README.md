# DanangTrip AI

*Plan Smart – Travel Better.* A smart-travel platform for Da Nang powered by Gemini API. Team project for DevFest 2026: Trần Văn Huy, Trần Thế Tài, Quê Định Anh Tú.

The system documentation is in Vietnamese. Start with [docs/README.md](docs/README.md).

## What is in this repository

| Folder | Content |
|---|---|
| `docs/` | Overview, feature descriptions (one file per feature), system architecture, database design, agent architecture, API specification, UI design and the implementation plan |
| `app/` | Flutter app for travellers (Android, iOS, web). Runs on sample data; see [app/README.md](app/README.md) |
| `backend/` | PostgreSQL 16 with PostGIS and pgvector, Alembic migrations and seed data, plus the backend services; see [backend/README.md](backend/README.md) |
| `docker-compose.yml`, `Makefile` | Local and production-style stack |
| `scripts/` | Helper scripts |

## Quick start

Database and Redis for development:

```bash
cp .env.example .env     # optional; defaults are provided
make dev                 # start db + redis
make migrate             # run Alembic migrations in the backend
make seed                # load sample data
```

Run the Flutter app (from `app/`):

```bash
flutter pub get
flutter gen-l10n
flutter run -d chrome
```

Other useful `make` targets: `up` (build and run the whole stack), `down`, `logs`, `ps`, `psql`, `shell-backend`, `clean` (**deletes the data volume**). Run `make help` for the full list.

## Tech stack

Flutter and Dart · Python backend with Alembic · PostgreSQL 16 + PostGIS + pgvector · Redis · Docker Compose · Cloudflare tunnel · Gemini function calling + read-only database tools.

## Status

Early stage. The Flutter app runs on sample data and the documentation describes the full target system. See [docs/05-ke-hoach-trien-khai-30-phan-tram.md](docs/05-ke-hoach-trien-khai-30-phan-tram.md) for the scope that was planned first.

See [backend setup](backend/README.md#gemini-cli) for Gemini configuration and CLI commands.

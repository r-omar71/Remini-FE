# API contract

> **Status: draft.** Agree on this as a team before building the matching endpoints and
> screens. Changing a name later = update this file in the same PR and tell everyone.
>
> **Where this file lives:** for now, here. When the backend repo is created, the backend
> owns the official copy (FastAPI also serves it live at `/docs`), and this file becomes a
> link to it. Until then, any change here must be agreed with whoever builds the backend.
The app, the server and the database all use the names in this file.

## General rules

| Rule | Value |
| --- | --- |
| Base URL (local) | `http://127.0.0.1:8000` |
| Format | JSON, `snake_case` keys |
| Dates and times | ISO 8601 in UTC, e.g. `"2026-11-26T10:00:05Z"` |
| IDs | integers |
| Auth | `Authorization: Bearer <token>` (once login exists) |

### Error shape

Every error returns the same shape, so the app can show it the same way:

```json
{
  "error": {
    "code": "patient_not_found",
    "message": "Patient 12 was not found."
  }
}
```

## Reaction labels

Exactly these four strings:

| Label | Meaning |
| --- | --- |
| `positive` | a positive response was detected |
| `neutral` | a face was found but no clear response |
| `negative` | a negative response was detected (not produced by the Sprint 1 smile reader) |
| `unknown` | no face found for most of the time the photo was shown |

## Endpoints

### `GET /health`: available now

Checks the server is running.

```json
{ "status": "ok", "version": "0.1.0" }
```

### `POST /sessions/{session_id}/reactions`: planned

One reaction per photo shown.

Request:

```json
{
  "memory_id": 3,
  "label": "positive",
  "confidence": 0.82,
  "timestamp": "2026-11-26T10:00:05Z",
  "model_version": "smile-v1"
}
```

Response `201`:

```json
{ "id": 41 }
```

### Other endpoints

Auth, patients, memories, sessions and results are listed on the Trello board
(backend cards 4–18). Add each one here, with its request and response, before it is
built.

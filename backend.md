# AFD BOSS ORGANIZATION — Backend Specification

> Reverse-engineered backend requirements from APK + binary analysis.

---

## 1. Backend Scope

The AFD backend is a companion service for the mobile app, managing:
- App configuration (feature flags, maintenance)
- User authentication & data
- Prediction generation & delivery
- Bet placement & transaction processing
- WebSocket / bot API integration

**Primary domain**: AI prediction / betting ("AFD BOSS ORGANIZATION")

---

## 2. Environment

| Field | Value |
|-------|-------|
| Domain | `AFD.AFD.online` |
| Bot | `AFD` (`https://t.me/AFD`) |
| Hosting | Unknown (self-hosted or cloud) |
| API Version | Implicit (JSON REST) |
| Auth | Token-based (inferred from `users.json`) |

---

## 3. REST API Endpoints

### 3.1 Configuration

| Method | Path | Purpose | Status |
|--------|------|---------|--------|
| GET | `/settings.json` | Global app settings, feature flags, maintenance mode | 200 OK |

**Response shape (inferred)**:
```json
{
  "maintenanceMode": true,
  "maintenanceMessage": "Our quantum servers are being upgraded",
  "predictionTimeoutMs": 30000,
  "quantumServerUrl": "...",
  "featureFlags": {
    "aiPredictions": true,
    "liveBets": true
  }
}
```

### 3.2 User Data

| Method | Path | Purpose | Status |
|--------|------|---------|--------|
| GET | `/users.json` | User lookup, auth tokens, history | 200 OK |

### 3.3 Prediction

| Method | Path | Purpose | Status |
|--------|------|---------|--------|
| POST | `/api/predict` | Request AI prediction | 200 OK |

### 3.4 Bet

| Method | Path | Purpose | Status |
|--------|------|---------|--------|
| POST | `/api/bet` | Place bet with prediction | 200 OK |

### 3.5 WebSocket (inferred)

| Method | Path | Purpose | Status |
|--------|------|---------|--------|
| WS | `/ws` | Real-time prediction updates / chat | — |

---

## 4. Authentication & Security

### 4.1 Token Flow (inferred from `users.json`, `shared_preferences`)

1. Client fetches user data from `/users.json`
2. Receives auth token (stored in `SharedPreferences`)
3. Token used in subsequent API requests (headers / auth context)

### 4.2 Device Fingerprinting

- `device_info_plus` → device model, OS, version
- Sent as part of prediction/bet requests
- Used for fraud prevention / rate limiting

### 4.3 Request Signing

- SHA-256 hashing via `crypto` package for signed payloads
- Bet endpoint requires signed payload (inferred from `_signPayload` logic)

---

## 5. Database Schema (inferred)

```sql
-- users
CREATE TABLE users (
    id VARCHAR PRIMARY KEY,
    username VARCHAR NOT NULL,
    auth_token TEXT NOT NULL,
    device_fingerprint TEXT,
    preferences JSONB,
    created_at TIMESTAMP DEFAULT NOW(),
    last_login TIMESTAMP
);

-- bets
CREATE TABLE bets (
    id SERIAL PRIMARY KEY,
    user_id VARCHAR REFERENCES users(id),
    prediction_id VARCHAR REFERENCES predictions(id),
    numbers INT[],
    amount DECIMAL(10,2),
    status VARCHAR NOT NULL, -- placed, executed, failed, cancelled
    transaction_id VARCHAR UNIQUE,
    created_at TIMESTAMP DEFAULT NOW()
);

-- predictions
CREATE TABLE predictions (
    id UUID PRIMARY KEY,
    user_id VARCHAR REFERENCES users(id),
    algorithm_version VARCHAR NOT NULL,
    numbers INT[],
    confidence REAL NOT NULL,
    expires_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW()
);
```

---

## 6. Prediction Engine

### 6.1 Pipeline

```
Client → /api/predict → [Calibrate] → [Connect Quantum Server] → [Optimize] → Result
```

### 6.2 State Machine (server-side)

```
PENDING
   │
   ├─[calibrating]──→ RUNNING (calibrating)
   │
   ├─[connecting]──→ RUNNING (connecting)
   │
   ├─[optimizing]──→ RUNNING (optimizing)
   │
   ├─[success]──→ COMPLETED → store result → send to client
   │
   └─[error]──→ FAILED → error to client
```

### 6.3 Output

```json
{
  "predictionId": "uuid",
  "numbers": [int, int, int],
  "confidence": 94.2,
  "algorithmVersion": "quantum_v2.3.0",
  "expiresAt": "2026-11-26T00:00:00Z"
}
```

---

## 7. Bet Flow

```
Prediction Panel (client)
    │
    ├─[Place Bet] → POST /api/bet
    │                  │
    │                  ├─[valid prediction + payment]──→ SUCCESS (AFD_BET_EXECUTED)
    │                  │
    │                  └─[failure]──→ FAILED
    │
    └─[Success] → Return transactionId, status
```

**Bet statuses**:
- `placed` — bet recorded
- `executed` — bet action completed (→ returns `executed: true`)
- `failed` — bet failed
- `cancelled` — user cancelled

---

## 8. Bot Integration

- Bot username: `AFD`
- Telegram channel: `https://t.me/AFD`
- Used for: user notifications, updates, admin commands, support

---

## 9. Backend Implementation Stack (proposed)

| Component | Technology |
|-----------|------------|
| API Framework | Node.js/Express or Python/FastAPI |
| Database | PostgreSQL (inferred from relational data) |
| Cache | Redis (for quantum server state / predictions cache) |
| Auth | JWT or opaque tokens |
| Bot | Telegram Bot API (python-telegram-bot / node-telegram-bot-api) |
| Deployment | Docker + cloud (AWS/GCP) or VPS |

---

## 10. Rate Limiting & Monitoring

| Limit | Value | Policy |
|-------|-------|--------|
| Predictions/user | TBD | `shared_preferences` + backend counter |
| Bet attempts | TBD | Per-IP / per-token |

- Metrics: uptime, prediction latency, bet success rate, errors

---

## 11. Backend Deliverables

```
backend/
├── src/
│   ├── index.ts          # Express server entry
│   ├── routes/
│   │   ├── settings.ts
│   │   ├── users.ts
│   │   ├── predict.ts
│   │   └── bet.ts
│   ├── services/
│   │   ├── predictionEngine.ts
│   │   └── betService.ts
│   ├── models/
│   │   ├── user.ts
│   │   ├── prediction.ts
│   │   └── bet.ts
│   ├── middleware/
│   │   ├── auth.ts
│   │   └── deviceFingerprint.ts
│   └── config/
│       └── index.ts
├── prisma/
│   └── schema.prisma
├── docker/
│   └── Dockerfile
└── docker-compose.yml
```

---

## 12. Acceptance Criteria

- [ ] `GET /settings.json` returns maintenance flag before prediction
- [ ] Maintenance blocks all prediction & bet actions
- [ ] `GET /users.json` returns user + token data
- [ ] `POST /api/predict` returns prediction with confidence
- [ ] `POST /api/bet` returns `executed: true` on success
- [ ] Bet transaction IDs logged for audit
- [ ] Bot API receives events (`Bot Activated`)
- [ ] Device fingerprint validated on predictions

---

## 13. API Response Codes

| Code | Meaning |
|------|---------|
| 200 | Success (incl. `AFD_BET_EXECUTED`) |
| 400 | Invalid request (bad prediction numbers, bet amount) |
| 401 | Unauthorized (missing/invalid token) |
| 403 | Forbidden (device blocked / maintenance) |
| 404 | Endpoint not found / resource missing |
| 409 | Conflict (duplicate bet / prediction) |
| 500 | Internal error / quantum server failure |

---

## 14. Environment Variables

```bash
DATABASE_URL=postgres://...
JWT_SECRET=...
TELEGRAM_BOT_TOKEN=...
QUANTUM_SERVER_URL=...
REDIS_URL=...
```

---

## 15. Next Steps

1. Implement settings endpoint with maintenance flag
2. Implement user auth + token issuance
3. Implement prediction engine pipeline (calibrate → connect → optimize → complete)
4. Implement bet placement + transaction handling
5. Integrate Telegram bot events

---

## 16. Cross-References

- `replica/architecture.md` — Backend module design
- `replica/build.md` — Client ↔ backend integration points
- `replica/features.csv` — Backend-dependent features (F-005, F-011, F-012)

## Summary

The backend is a **prediction/betting service** with AI-powered predictions, user management, and transaction processing. Core endpoints identified: `/settings.json`, `/users.json`, `/api/predict`, `/api/bet`. The app uses token auth, device fingerprinting, SHA-256 signed payloads, and a state-machine-based prediction pipeline. Maintenance mode is a global flag checked before any prediction/bet action.
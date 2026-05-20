# FitOps Mobile — Product & Engineering Plan

## 1. Your agenda (from the web product)

**FitOps** is a multi-tenant **gym management SaaS** aimed at small/medium gyms in India and globally. It replaces registers and spreadsheets with one fast daily-ops system.

| Principle | Meaning |
|-----------|---------|
| **Strong basics first** | Members, fees, attendance, renewals, leads — not enterprise/franchise complexity in v1 |
| **Worklist-driven UX** | Dashboard surfaces expiring memberships, dues, follow-ups, today’s check-ins |
| **3-click front desk** | Check-in, take payment, renew must be fast |
| **Single gym per owner** | Owner’s Firebase UID = `gymUid`; public **Gym ID** (e.g. `GYM-2AHVNZ`) for URLs and staff login |
| **Same Firebase backend** | Web and mobile read/write the **same** Firestore + Auth project — no duplicate Postgres API for mobile |

### Personas on mobile

| Persona | Mobile priority | Auth |
|---------|-----------------|------|
| **Owner** | Full ops console | Email + password (+ Gym ID on shared device) |
| **Front desk / Trainer** | Check-in, members, leads | Email + password + Gym ID + role |
| **Member** | Portal: invoices, check-in QR, profile | Phone + password (synthetic email under the hood) |
| **Founder** | Low priority on mobile | Web-only for v1 |

---

## 2. Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    FitOps Flutter App                        │
│  UI (Material 3) → Riverpod → Repositories → Firebase SDK   │
└───────────────────────────┬─────────────────────────────────┘
                            │
        ┌───────────────────┼───────────────────┐
        ▼                   ▼                   ▼
  Firebase Auth      Cloud Firestore      (Future: FCM)
        │                   │
        │    gyms/{gymUid}  │  members, checkins, invoices,
        │    gymDirectory   │  leads, staff, plans, …
        │    staffAuthIndex │
        │    memberAuthIndex│
        └───────────────────┘
              SAME PROJECT AS WEB (artifacts/fitops)
```

### Tenancy rules (must match web)

- **`gymUid`** = Firestore document id under `gyms/` (owner Auth UID).
- **`gymId`** = public code in URL and login; resolved via `gymDirectory/{code}` or `gyms` query.
- All gym data paths: `gyms/{gymUid}/members`, `gyms/{gymUid}/checkins`, etc.
- Security: existing `firestore.rules` — no rule changes required for MVP if mobile uses same auth flows.

---

## 3. Phased delivery

### Phase 1 — MVP Android (current repo: `artifacts/fitops_mobile`) ✅ scaffold

**Goal:** Working staff/owner app for daily ops.

| Screen | Features |
|--------|----------|
| Splash / Auth | Staff/owner login (email+password, optional Gym ID+role); member login (phone+password) |
| Dashboard | Active members, today check-ins, pending dues count, revenue this month |
| Members | List, search, status chips, tap → detail |
| Member detail | Profile, check-in button, recent check-ins |
| Attendance | Fast search check-in (manual), today’s log |
| Settings | Gym name, location, contact (read); sign out |

**Out of scope for Phase 1:** Billing UI, leads kanban, classes, modules (POS/cafe), founder console, offline sync.

### Phase 2 — Operations depth (4–6 weeks)

- Billing: invoice list, record payment
- Leads: pipeline list, add lead, follow-up due
- Plans: list, assign plan to member
- QR scanner: member QR + gym QR (camera)
- Push notifications (FCM): dues reminder, follow-up due
- Staff RBAC: hide nav items per `allowedPages`

### Phase 3 — Member app mode (2–3 weeks)

- Member home: membership status, dues, invoices
- Self check-in via gym QR scan
- Password change
- Branded theme from `branded_app_config`

### Phase 4 — Polish & release (2 weeks)

- Tablet layout, biometric login, deep links (`fitops://gym/GYM-XXX`)
- Play Store listing, crashlytics, performance
- iOS build (same codebase)

---

## 4. Firestore collections (mobile touchpoints)

| Collection | Phase | Operations |
|------------|-------|------------|
| `gyms/{gymUid}` | 1 | Read profile, subscription gate |
| `gymDirectory/{code}` | 1 | Resolve gymUid from Gym ID |
| `staffAuthIndex/{uid}` | 1 | Staff session after login |
| `memberAuthIndex/{uid}` | 1 | Detect member vs staff |
| `memberPortalPhoneLookup/{phone}/memberships` | 1 | Member multi-gym login |
| `gyms/.../members` | 1 | List, read, search (client filter) |
| `gyms/.../checkins` | 1 | Create manual check-in, list today |
| `gyms/.../members/{id}/checkins` | 1 | Member history (optional write) |
| `gyms/.../invoices` | 2 | List under member or gym |
| `gyms/.../leads` | 2 | CRUD |
| `gyms/.../plans` | 2 | Read, assign |
| `helpConversations` | 3+ | Help chat |

---

## 5. Data models (Dart ↔ Firestore)

Mirror web types in `lib/models/`:

- `GymProfile` — `gymProfile.ts`
- `GymMember` — `gymMembers.ts`
- `GymCheckIn` — `gymCheckins.ts`
- `GymInvoice`, `GymLead`, `GymStaff` — Phase 2
- `AppSession` — `{ gymUid, role, staffId? }` persisted in `shared_preferences`

---

## 6. Auth flows (parity with web)

### Owner / staff

1. `signInWithEmailAndPassword`
2. If `getGymProfile(uid)` exists → **owner**, `gymUid = uid`
3. Else read `staffAuthIndex/{uid}` → load `gyms/{gymUid}/staff/{staffId}`
4. Optional: `signInWithGym(gymId, role, email, password)` for explicit Gym ID (shared tablet)

### Member

1. Normalize phone digits
2. `memberPortalPhoneLookup/{phone}/memberships` → gym Uids
3. `buildMemberPortalLoginEmail(gymUid, phone)` → `m.{gym}_{phone}@member.fitops.local`
4. Sign in; read `memberAuthIndex/{uid}` for `memberId`

---

## 7. UI / UX guidelines

- **Dark-first** theme aligned with web (primary green, high contrast)
- **Bottom navigation:** Dashboard | Members | Check-in | More
- **Large touch targets** for front desk (min 48dp)
- **Pull-to-refresh** on lists
- **Empty states** with one clear CTA
- **Subscription / suspended** gates same as web `Protected` wrapper

---

## 8. Project structure

```
artifacts/fitops_mobile/
├── PLAN.md                 ← this file
├── README.md               ← setup & run
├── pubspec.yaml
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/               theme, config, utils
│   ├── models/
│   ├── services/           auth, firebase bootstrap
│   ├── repositories/       firestore access
│   ├── providers/            riverpod
│   └── features/
│       ├── auth/
│       ├── shell/            bottom nav
│       ├── dashboard/
│       ├── members/
│       ├── attendance/
│       └── settings/
└── android/ ios/             ← generated by `flutter create`
```

---

## 9. Setup checklist (developer)

1. Install Flutter 3.24+ and Android Studio
2. Copy Firebase config from web `.env` / Console → run `flutterfire configure`
3. Enable Email/Password in Firebase Auth (same as web)
4. `cd artifacts/fitops_mobile && flutter pub get`
5. `flutter run` on device/emulator
6. Log in with same owner/staff credentials as web

---

## 10. Risks & mitigations

| Risk | Mitigation |
|------|------------|
| Firestore rules deny staff reads | Use same `staffAuthIndex` linking as web; test with real staff account |
| Large member lists | Pagination / `limit(500)` + local search |
| QR on Android needs camera permission | Phase 2; `mobile_scanner` package |
| No Flutter on CI yet | Add GitHub Action `flutter test` in Phase 2 |
| Founder impersonation | Skip on mobile v1 |

---

## 11. Success metrics (MVP)

- Owner can log in and see dashboard KPIs matching web (±same day)
- Front desk can check in a member in &lt; 10 seconds
- Member can log in with phone and view portal home
- Zero new Firestore collections; all writes compatible with web app

---

## 12. Build order (recommended)

1. ✅ Firebase bootstrap + auth service
2. ✅ Session provider + role routing
3. ✅ Dashboard aggregates
4. ✅ Members list + detail + check-in
5. ⬜ Billing (Phase 2)
6. ⬜ Leads (Phase 2)
7. ⬜ QR attendance (Phase 2)
8. ⬜ Member portal screens (Phase 3)

# AGENTS.md — Agent Operating Manual

This file defines universal operating rules for all AI coding agents (Antigravity, Claude, Gemini, Codex, Cursor, etc.) working on the **Targeted Fuel Subsidy and Fleet Management System** for Ong Brothers Petroleum Sdn. Bhd.

---

## 1. Workspace Routing
Identify which sub-project the user's request targets before making edits:

| Sub-Project | Tech Stack | Primary Purpose |
| :--- | :--- | :--- |
| `obp-subsidy-mobile` | Flutter (Dart), Firebase, ML Kit, Geolocator | Android driver app: live odometer OCR, Shell GPS geofencing, watermarking, claim submission |
| `obp-fleet-hub` | Next.js, TypeScript, Tailwind CSS, Firebase | Manager web dashboard: 5,400 L SKDS quota tracking, side-by-side odometer audit, anomaly alerts, approvals |

Do not mix Flutter widgets/Dart syntax into the Next.js workspace or vice versa. If a Firestore field name changes in one app, explicitly check and update the matching read/write model in the other app.

---

## 2. Agent Pre-Flight Checklist
Before modifying code, every agent MUST:
1. Read `CLAUDE.md` (and `design.md` if present) in the repository root.
2. Check `git status` and recent diffs—especially if resuming an interrupted or rate-limited agent task—so partially completed edits are finished cleanly instead of duplicated.
3. Inspect the target screen/service file in full before editing to prevent duplicate UI elements (e.g., duplicate OCR percentage labels or stacked `BackdropFilter` widgets).

---

## 3. Invariants — Never Regress These Features
Agents executing UI, performance, or feature tasks MUST preserve all of the following:

- **Security / Anti-Spoofing:**
  - Live-camera-only odometer capture in release builds (`Dev: Test Image` strictly inside `if (kDebugMode)`).
  - Timestamp + GPS + lorry plate watermark burned onto uploaded odometer photos.
  - SHA-256 `imageHash` uniqueness check against Firestore.
  - Hard block on non-increasing odometer values (`newOdometer <= lastApprovedOdometer`).
  - Automatic KM/L anomaly flagging (`< 2.0` or `> 8.0` KM/L, distance `> 1500` km, OCR `< 80%`, or `Unverified` GPS).
- **Live GPS & Overpass API:**
  - Real coordinates from `Geolocator` + live Overpass API query for Shell stations (250 m for claim verification, 5 km for `Nearest Pump`).
  - Never re-introduce hardcoded Shell station fallback names (`Shell Pasir Gudang`, `Shell Rawang R&R`) when outside geofence range.
- **Crash & ANR Safety:**
  - Strict timeouts: GPS (8 s), reverse geocoding (5 s), Overpass API (6 s).
  - `try / catch / finally` around all network/hardware calls; `TextRecognizer.close()` in `finally`; `if (!mounted) return;` before every `setState()`.
- **Manager Audit Integrity:**
  - Side-by-side comparison of previous approved odometer photo vs. current watermarked photo.
  - Atomic/consistent quota deduction from the 5,400 L monthly pool on approval only.
  - Mandatory rejection reason stored in `audit_logs`.

---

## 4. Safe UI Refactoring Rules
When asked to restyle or redesign screens:
- **Zero logic drift:** Treat UI prompts as presentation-only changes unless data-layer edits are explicitly requested.
- **Mobile ergonomics:** Maintain `>= 48px` button height, `maxLines: 1` on action button labels, tabular numerals (`FontFeature.tabularFigures()`) on all numeric telemetry, and sufficient bottom scroll padding (`>= 110px`) to clear floating navigation docks/FABs.
- **Visual hierarchy:** Keep semantic status badges (Emerald = Verified/Approved, Amber = Pending/Unverified, Coral-Red + icon = Anomaly/Rejected) clearly distinguishable from the Crimson Red Liquid Glass brand accent.
- **No placeholder lies:** Never hardcode `"95.0%"` or `"99.4%"` OCR confidence before an actual ML Kit scan runs. Show `"Pending Scan"` until OCR completes.

---

## 5. Verification & Handoff Protocol
Before marking any task complete:
1. **Flutter changes:** Run `flutter analyze` and confirm zero errors. Verify no RenderFlex overflow warnings on 360dp–412dp widths.
2. **Next.js changes:** Run `npm run lint` and `npm run build` (or TypeScript check) and confirm zero build errors.
3. **Summary report:** List every modified file, confirm which verification command passed, and explicitly call out any remaining manual test steps (such as setting emulator GPS coordinates via `adb emu geo fix <lng> <lat>` or testing on a physical Android APK).

---

## 6. Recovery Protocol for Interrupted Tasks
If a previous agent hit a rate limit or crashed mid-task:
1. Run `git status` and `git diff --stat` to locate partially modified files.
2. Check for syntax/compile errors immediately (`flutter analyze` or `npm run lint`).
3. Finish the incomplete checklist items cleanly without reverting already-working changes unless a file is corrupted.
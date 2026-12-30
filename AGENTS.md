# Project Instructions & Implementation Reference (`PAAPP`)

This file ensures any AI assistant (Antigravity, Gemini, Cursor, etc.) on any machine automatically follows the project's canonical specification and architecture.

## Mandatory Reference Document
- **Primary PRD & Technical Spec:** [docs/PRD_AND_TECHNICAL_SPEC.md](docs/PRD_AND_TECHNICAL_SPEC.md)
  - Before planning or implementing any feature, database change, formula, or screen, **read `docs/PRD_AND_TECHNICAL_SPEC.md` completely**.
  - Follow the **Phase-by-Phase Roadmap (Section 7)** strictly: do not proceed to the next phase until all acceptance criteria for the current phase are met and `flutter analyze` + `build_runner` pass with zero errors.

## Architecture & Coding Rules
- **Stack:** Flutter, Clean Architecture (Feature-First: `data` / `domain` / `presentation`), MVVM, GetX (`GetView`, `GetxController`, `Bindings`, `Obx`), Floor SQLite, `fpdart`/`Result<T>`, `ui_kit` Design System, full Persian/RTL + Jalali calendar.
- **Fonts:** `Dana` (`IRANSansXFaNum`) and `Roboto` as configured in `pubspec.yaml`.
- **Critical Invariants (do not violate):**
  1. Store amounts as positive `INTEGER` (Toman) and dates normalized to `12:00` local time (`Asia/Tehran`); compare dates using Jalali `(year, month, day)`.
  2. Keep `installment_payments` separate from `installments` for multi-account partial payments and atomic `@transaction` Rollback.
  3. Keep `Safe-to-Spend` conservative and prevent double counting between `installments`, `cheques` (`installment_id IS NULL`), `recurring_bills`, and `person_entries`.
  4. Use 45-day rolling window alarm scheduling and clean up orphan WebP receipt files on delete/rollback.
  5. **Space-Efficient UI:** Keep headers and cards compact (tight padding/gaps, slim directional accent stripes, `Wrap` meta chips), move secondary nested lists (such as entry line items) into a `UiBottomSheet` via a compact button, keep card footer buttons uniform in height/radius, and verify zero overflows at `320×640` with `1.2x` text scale.

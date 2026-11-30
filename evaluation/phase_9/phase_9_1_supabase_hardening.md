# DRAIN-X Phase 9.1 — Supabase Environment Hardening Report

**Date:** 2026-11-27

## 1. Root Cause Fixed

Previously, `frontend/src/lib/supabase.ts` threw `new Error('Missing Supabase environment variables')` at module import time when `VITE_SUPABASE_URL` or `VITE_SUPABASE_ANON_KEY` were unset. Because `App.tsx` imports `AuthContext.tsx` which imports `supabase.ts`, this crashed the entire React application in local simulation/ML-only environments and blocked 3 existing Vitest suites (`citizenAndMunicipal.test.tsx`, `gisDashboard.test.tsx`, `municipalOperationsDashboard.test.tsx`).

## 2. Changes Implemented

- **`frontend/src/lib/supabase.ts`:**
  - Exported `isSupabaseConfigured`, `SUPABASE_CONFIG_ERROR_MESSAGE`, nullable `supabase: SupabaseClient | null`, and `getSupabaseClient()`.
  - When env vars are missing, `supabase` is `null` instead of throwing at import time.
- **`frontend/src/auth/AuthContext.tsx`:**
  - Added `isConfigured` and `configError` to `AuthContextType`.
  - When `supabase` is `null`, `AuthProvider` sets `session = null`, `loading = false`, `setAuthToken(null)`, and rejects `signIn`/`signOut` with `SUPABASE_CONFIG_ERROR_MESSAGE` (no fake users or sessions).
  - When `supabase` is configured, all existing `onAuthStateChange`, `getSession`, `signInWithPassword`, and `signOut` behaviors remain unchanged.
- **`frontend/src/auth/LoginPanel.tsx`:**
  - Displays an explicit configuration-unavailable alert banner when `!isConfigured` and prevents login submission without valid Supabase config.
- **`frontend/src/tests/supabaseHardening.test.tsx`:**
  - Added 5 tests covering missing config, unauthenticated fail-closed `AuthProvider`, `LoginPanel` warning, `App` + `MLPredictor` navigation without Supabase, and valid env var client creation.

## 3. Verification Results

- `src/tests/supabaseHardening.test.tsx`: **5 passed**
- `src/tests/citizenAndMunicipal.test.tsx`: **15 passed** (previously blocked)
- `src/tests/gisDashboard.test.tsx`: **8 passed** (previously blocked)
- `src/tests/municipalOperationsDashboard.test.tsx`: **10 passed** (previously blocked)
- **Total:** **4 test files passed, 38 tests passed**

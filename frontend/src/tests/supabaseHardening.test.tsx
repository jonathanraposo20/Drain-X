import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { AuthProvider, useAuth } from '../auth/AuthContext';
import { LoginPanel } from '../auth/LoginPanel';
import { App } from '../App';
import {
  isSupabaseConfigured,
  supabase,
  getSupabaseClient,
  SUPABASE_CONFIG_ERROR_MESSAGE,
} from '../lib/supabase';

describe('Phase 9.1 Supabase Environment Hardening', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
  });

  it('gracefully reports unconfigured state when VITE_SUPABASE_URL/ANON_KEY are missing', () => {
    expect(isSupabaseConfigured).toBe(false);
    expect(supabase).toBeNull();
    expect(() => getSupabaseClient()).toThrow(SUPABASE_CONFIG_ERROR_MESSAGE);
  });

  it('AuthProvider remains unauthenticated and rejects signIn/signOut when unconfigured', async () => {
    const errors: string[] = [];
    const Probe = () => {
      const auth = useAuth();
      return (
        <div>
          <span data-testid="configured">{String(auth.isConfigured)}</span>
          <span data-testid="loading">{String(auth.loading)}</span>
          <span data-testid="session">{String(auth.session)}</span>
          <button
            type="button"
            onClick={() => {
              auth.signIn('a@b.com', 'pw').catch((e) => errors.push(e.message));
            }}
          >
            TrySignIn
          </button>
        </div>
      );
    };

    render(
      <AuthProvider>
        <Probe />
      </AuthProvider>
    );

    expect(screen.getByTestId('configured').textContent).toBe('false');
    expect(screen.getByTestId('loading').textContent).toBe('false');
    expect(screen.getByTestId('session').textContent).toBe('null');

    fireEvent.click(screen.getByText('TrySignIn'));
    await waitFor(() => {
      expect(errors[0]).toBe(SUPABASE_CONFIG_ERROR_MESSAGE);
    });
  });

  it('LoginPanel displays explicit unavailable configuration warning when unconfigured', () => {
    render(
      <AuthProvider>
        <LoginPanel />
      </AuthProvider>
    );
    expect(screen.getByRole('alert').textContent).toContain('Supabase authentication is unavailable');
  });

  it('App renders and navigates to ML Predictor without Supabase credentials', () => {
    global.fetch = vi.fn().mockResolvedValue({
      ok: true,
      text: async () => JSON.stringify({}),
    });
    render(
      <AuthProvider>
        <App />
      </AuthProvider>
    );
    const mlBtn = screen.getByRole('button', { name: /ML Model/i });
    expect(mlBtn).toBeTruthy();
    fireEvent.click(mlBtn);
    expect(screen.getByText(/DRAIN-X ML Flood Predictor/i)).toBeTruthy();
  });

  it('creates Supabase client when valid env vars are supplied', async () => {
    vi.resetModules();
    vi.stubEnv('VITE_SUPABASE_URL', 'https://example-project.supabase.co');
    vi.stubEnv('VITE_SUPABASE_ANON_KEY', 'anon-key-placeholder-for-unit-test');
    const mod = await import('../lib/supabase');
    expect(mod.isSupabaseConfigured).toBe(true);
    expect(mod.supabase).not.toBeNull();
    expect(mod.getSupabaseClient()).toBe(mod.supabase);
    vi.unstubAllEnvs();
  });
});

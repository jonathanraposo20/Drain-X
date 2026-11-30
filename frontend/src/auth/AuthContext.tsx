import React, {
  createContext,
  useContext,
  useEffect,
  useState,
  type ReactNode,
} from 'react';
import type { Session, User } from '@supabase/supabase-js';
import {
  isSupabaseConfigured,
  SUPABASE_CONFIG_ERROR_MESSAGE,
  supabase,
} from '../lib/supabase';
import { setAuthToken } from '../api/client';

interface AuthContextType {
  session: Session | null;
  user: User | null;
  role: string;
  loading: boolean;
  isConfigured: boolean;
  configError: string | null;
  signIn: (email: string, password: string) => Promise<void>;
  signOut: () => Promise<void>;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export const AuthProvider: React.FC<{ children: ReactNode }> = ({
  children,
}) => {
  const [session, setSession] = useState<Session | null>(null);
  const [loading, setLoading] = useState<boolean>(isSupabaseConfigured);

  useEffect(() => {
    if (!supabase) {
      setSession(null);
      setAuthToken(null);
      setLoading(false);
      return;
    }

    let mounted = true;

    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange((_event, currentSession) => {
      if (!mounted) return;

      setSession(currentSession);
      setAuthToken(currentSession?.access_token ?? null);
      setLoading(false);
    });

    supabase.auth
      .getSession()
      .then(({ data, error }) => {
        if (error) throw error;

        if (!mounted) return;

        setSession(data.session);
        setAuthToken(data.session?.access_token ?? null);
        setLoading(false);
      })
      .catch((error) => {
        console.error('Failed to restore Supabase session:', error);
        if (mounted) setLoading(false);
      });

    return () => {
      mounted = false;
      subscription.unsubscribe();
    };
  }, []);

  const signIn = async (email: string, password: string) => {
    if (!supabase) {
      throw new Error(SUPABASE_CONFIG_ERROR_MESSAGE);
    }

    const { error } = await supabase.auth.signInWithPassword({
      email,
      password,
    });

    if (error) throw error;
  };

  const signOut = async () => {
    if (!supabase) {
      throw new Error(SUPABASE_CONFIG_ERROR_MESSAGE);
    }

    const { error } = await supabase.auth.signOut();
    if (error) throw error;
  };

  const role =
    session?.user.app_metadata?.role ??
    (session?.user.app_metadata?.provider === 'email' ? 'citizen' : 'citizen');

  return (
    <AuthContext.Provider
      value={{
        session,
        user: session?.user ?? null,
        role,
        loading,
        isConfigured: isSupabaseConfigured,
        configError: isSupabaseConfigured ? null : SUPABASE_CONFIG_ERROR_MESSAGE,
        signIn,
        signOut,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
};

export const useAuth = (): AuthContextType => {
  const context = useContext(AuthContext);

  if (!context) {
    throw new Error('useAuth must be used inside AuthProvider');
  }

  return context;
};

export const useOptionalAuth = (): AuthContextType | undefined => {
  return useContext(AuthContext);
};

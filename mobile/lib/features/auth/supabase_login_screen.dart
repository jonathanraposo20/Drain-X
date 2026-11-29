import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/auth/auth_service.dart';
import '../../core/localization/locale_controller.dart';
import '../../models/user_session.dart';

/// Production account sign-in. Demo role selectors remain separate so demo
/// sessions are never mistaken for persisted Supabase-authenticated sessions.
class SupabaseLoginScreen extends StatefulWidget {
  final AuthService? authService;

  const SupabaseLoginScreen({super.key, this.authService});

  @override
  State<SupabaseLoginScreen> createState() => _SupabaseLoginScreenState();
}

class _SupabaseLoginScreenState extends State<SupabaseLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _isGoogleSubmitting = false;
  String? _errorMessage;
  String? _statusMessage;

  AuthService get _auth => widget.authService ?? AuthService();

  bool get _isBusy => _isSubmitting || _isGoogleSubmitting;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_handleAuthChanged);
  }

  @override
  void dispose() {
    _auth.removeListener(_handleAuthChanged);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleAuthChanged() {
    if (!mounted) return;
    final session = _auth.currentSession;
    if (session != null && session.isAuthenticated && !session.isTokenExpired) {
      _navigateToDashboard(session);
      return;
    }
    final streamError = _auth.lastAuthStreamError;
    if (streamError != null && streamError != _errorMessage) {
      setState(() {
        _errorMessage = streamError;
        _isGoogleSubmitting = false;
      });
    }
  }

  void _navigateToDashboard(UserSession session) {
    final destination = switch (session.role) {
      UserRole.citizen => AppRoutes.citizenDashboard,
      UserRole.municipality => AppRoutes.municipalDashboard,
      UserRole.fieldWorker => AppRoutes.workerDashboard,
    };
    Navigator.of(context).pushNamedAndRemoveUntil(
      destination,
      (route) => false,
    );
  }

  Future<void> _signIn() async {
    if (_isBusy) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _statusMessage = null;
    });

    try {
      final session = await _auth.loginWithCredentials(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      _navigateToDashboard(session);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = context.l10n.signInFailedGeneric);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_isBusy) return;
    setState(() {
      _isGoogleSubmitting = true;
      _errorMessage = null;
      _statusMessage = null;
    });

    try {
      await _auth.signInWithGoogle();
      if (!mounted) return;
      final session = _auth.currentSession;
      if (session != null && session.isAuthenticated && !session.isTokenExpired) {
        _navigateToDashboard(session);
      } else {
        setState(() {
          _statusMessage = context.l10n.googleSignInBrowserPrompt;
        });
      }
    } on AuthException catch (error) {
      if (!mounted) return;
      final isCancelled = error.message.toLowerCase().contains('cancel');
      setState(() {
        if (isCancelled) {
          _statusMessage = context.l10n.googleSignInCancelled;
          _errorMessage = null;
        } else {
          _errorMessage = error.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = context.l10n.googleSignInFailedGeneric,
      );
    } finally {
      if (mounted) setState(() => _isGoogleSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.signInAppBarTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.lock_outline, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      l10n.signInHeading,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.signInSubheading,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.username, AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.emailLabel,
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty || !email.contains('@')) {
                          return l10n.validatorEmailInvalid;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _isBusy ? null : _signIn(),
                      decoration: InputDecoration(
                        labelText: l10n.passwordLabel,
                        prefixIcon: const Icon(Icons.key_outlined),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword ? l10n.showPassword : l10n.hidePassword,
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                        ),
                      ),
                      validator: (value) =>
                          (value == null || value.isEmpty) ? l10n.validatorPasswordRequired : null,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _isBusy
                            ? null
                            : () => Navigator.of(context)
                                .pushNamed(AppRoutes.forgotPassword),
                        child: Text(l10n.forgotPasswordLink),
                      ),
                    ),
                    if (_statusMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _statusMessage!,
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _isBusy ? null : _signIn,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.login),
                      label: Text(_isSubmitting ? l10n.signingIn : l10n.signInButton),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _isBusy ? null : _signInWithGoogle,
                      icon: _isGoogleSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.g_mobiledata),
                      label: Text(
                        _isGoogleSubmitting
                            ? l10n.openingGoogle
                            : l10n.continueWithGoogle,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _isBusy
                          ? null
                          : () => Navigator.of(context)
                              .pushNamed(AppRoutes.citizenRegister),
                      child: Text(l10n.createCitizenAccount),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.demoAccessNote,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

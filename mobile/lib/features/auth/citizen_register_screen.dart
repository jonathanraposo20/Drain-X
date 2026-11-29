import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/auth/auth_service.dart';
import '../../core/localization/locale_controller.dart';

class CitizenRegisterScreen extends StatefulWidget {
  final AuthService? authService;

  const CitizenRegisterScreen({super.key, this.authService});

  @override
  State<CitizenRegisterScreen> createState() => _CitizenRegisterScreenState();
}

class _CitizenRegisterScreenState extends State<CitizenRegisterScreen> {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const int _resendCooldownSeconds = 60;

  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;
  bool _isResending = false;
  String? _errorMessage;
  String? _pendingEmail;
  String? _resendFeedback;
  bool _resendIsError = false;
  int _cooldownRemaining = 0;
  Timer? _cooldownTimer;

  AuthService get _auth => widget.authService ?? AuthService();

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownRemaining = _resendCooldownSeconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownRemaining <= 1) {
        timer.cancel();
        setState(() => _cooldownRemaining = 0);
      } else {
        setState(() => _cooldownRemaining -= 1);
      }
    });
  }

  Future<void> _submitRegistration() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final result = await _auth.registerCitizen(
        fullName: _fullNameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;

      if (!result.requiresEmailVerification && result.session != null) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.citizenDashboard,
          (route) => false,
        );
        return;
      }

      setState(() {
        _pendingEmail = result.email;
        _resendFeedback = null;
        _resendIsError = false;
      });
      _startResendCooldown();
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = context.l10n.registerFailedGeneric,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _resendVerification() async {
    final email = _pendingEmail;
    if (email == null || _isResending || _cooldownRemaining > 0) return;

    setState(() {
      _isResending = true;
      _resendFeedback = null;
      _resendIsError = false;
    });

    try {
      await _auth.resendSignupVerification(email: email);
      if (!mounted) return;
      setState(() {
        _resendFeedback = context.l10n.resendVerificationSuccess;
        _resendIsError = false;
      });
      _startResendCooldown();
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _resendFeedback = error.message;
        _resendIsError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _resendFeedback = context.l10n.resendVerificationFailedGeneric;
        _resendIsError = true;
      });
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  void _backToSignIn() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.citizenLogin);
    }
  }

  Widget _buildVerificationPendingView(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.mark_email_read_outlined, size: 56, color: colorScheme.primary),
        const SizedBox(height: 16),
        Text(
          l10n.verifyEmailHeading,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        Text(
          l10n.verifyEmailSentTo,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 6),
        Text(
          _pendingEmail ?? '',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.verifyEmailInstructions,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (_resendFeedback != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _resendIsError
                  ? colorScheme.errorContainer
                  : colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _resendFeedback!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _resendIsError
                    ? colorScheme.onErrorContainer
                    : colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: (_isResending || _cooldownRemaining > 0)
              ? null
              : _resendVerification,
          icon: _isResending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh),
          label: Text(
            _isResending
                ? l10n.requestingResend
                : _cooldownRemaining > 0
                    ? l10n.resendAvailableIn(_cooldownRemaining)
                    : l10n.resendVerificationButton,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _backToSignIn,
          child: Text(l10n.backToSignIn),
        ),
      ],
    );
  }

  Widget _buildRegistrationForm(BuildContext context) {
    final l10n = context.l10n;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.person_add_alt_1_outlined, size: 48),
          const SizedBox(height: 16),
          Text(
            l10n.registerHeading,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.registerSubheading,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _fullNameController,
            keyboardType: TextInputType.name,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.fullNameLabel,
              prefixIcon: const Icon(Icons.person_outline),
              border: const OutlineInputBorder(),
            ),
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return l10n.validatorFullNameRequired;
              }
              if (trimmed.length < 2) {
                return l10n.validatorFullNameMinLength;
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.emailLabel,
              prefixIcon: const Icon(Icons.email_outlined),
              border: const OutlineInputBorder(),
            ),
            validator: (value) {
              final email = value?.trim() ?? '';
              if (email.isEmpty) {
                return l10n.validatorEmailRequired;
              }
              if (!_emailPattern.hasMatch(email)) {
                return l10n.validatorEmailInvalid;
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.passwordLabel,
              helperText: l10n.passwordHelperMin8,
              prefixIcon: const Icon(Icons.lock_outline),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? l10n.showPassword : l10n.hidePassword,
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword ? Icons.visibility : Icons.visibility_off,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return l10n.validatorPasswordRequired;
              }
              if (value.length < 8) {
                return l10n.validatorPasswordMinLength;
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmPasswordController,
            obscureText: _obscureConfirmPassword,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitRegistration(),
            decoration: InputDecoration(
              labelText: l10n.confirmPasswordLabel,
              prefixIcon: const Icon(Icons.lock_reset_outlined),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _obscureConfirmPassword
                    ? l10n.showConfirmPassword
                    : l10n.hideConfirmPassword,
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility
                      : Icons.visibility_off,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return l10n.validatorConfirmPasswordRequired;
              }
              if (value != _passwordController.text) {
                return l10n.validatorPasswordsDoNotMatch;
              }
              return null;
            },
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _isSubmitting ? null : _submitRegistration,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.person_add),
            label: Text(
              _isSubmitting ? l10n.creatingAccount : l10n.registerHeading,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _isSubmitting ? null : _backToSignIn,
            child: Text(l10n.alreadyHaveAccountSignIn),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.registerAppBarTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: _pendingEmail != null
                  ? _buildVerificationPendingView(context)
                  : _buildRegistrationForm(context),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../supabase/supabase_providers.dart';

/// Minimum length for a password being **created**, mirroring the server's
/// `minimum_password_length`.
///
/// See [validatePassword] for why this is not applied on sign-in.
const minPasswordLength = 12;

/// Validation message for the password field, or null when it is acceptable.
///
/// [isSignUp] is the whole point of this function. A length policy governs
/// passwords being *set*, not passwords being *entered*: applying it on
/// sign-in would lock out any account created under the previous 6-character
/// rule — including the owner's — over a password the server still accepts.
/// The server is the authority on an existing credential; this only gives
/// local feedback when choosing a new one.
String? validatePassword(String? value, {required bool isSignUp}) {
  if (value == null || value.isEmpty) return 'Enter your password';
  if (isSignUp && value.length < minPasswordLength) {
    return 'At least $minPasswordLength characters';
  }
  return null;
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _isSignUp = false;
  var _busy = false;
  String? _error;
  String? _info;

  /// Registered in ios/Runner/Info.plist (CFBundleURLTypes) and allow-listed
  /// in Supabase auth config; the confirmation email link opens the app.
  static const _emailRedirect = 'themultitool://login-callback/';

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final client = ref.read(supabaseClientProvider);
    if (client == null) {
      // No backend configured. Sync is the only thing that needs one, so this
      // is a dead end rather than an error state — the app itself works.
      setState(() {
        _busy = false;
        _error = 'Sync is unavailable: no backend is configured.';
      });
      return;
    }

    final auth = client.auth;
    try {
      if (_isSignUp) {
        final res = await auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          emailRedirectTo: _emailRedirect,
        );
        if (res.session == null) {
          // Email confirmation required: no session until the link is tapped.
          setState(
            () => _info =
                'Check your email — the confirmation link opens the app.',
          );
        }
      } else {
        await auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      // Tells iOS the credential was accepted, which is what triggers the
      // "Save password?" prompt. Without it the fields autofill but a new
      // password is never offered to the Passwords app.
      //
      // Only on a real session: a sign-up awaiting email confirmation has not
      // proven the credential works, so prompting to save it there would bank
      // a password for an account that may never be confirmed.
      if (auth.currentSession != null) {
        TextInput.finishAutofillContext();

        // Navigate explicitly: the router used to bounce off this screen on
        // its own because an auth redirect gated every route, and with the app
        // now reachable signed-out nothing moves us but this.
        //
        // Pop rather than `go('/')`. This screen is *pushed* from profile's
        // "Enable sync", so popping returns there — where the freshly enabled
        // sync state and the backup/restore actions actually live. `go('/')`
        // replaced the whole stack and dropped the user on the dashboard
        // instead, with no sign that anything had happened.
        if (mounted && context.canPop()) {
          context.pop();
        } else if (mounted) {
          // Reached directly (deep link, or an email confirmation callback),
          // so there is nothing to pop back to.
          context.go('/');
        }
      }
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      // Deliberately not interpolating the exception: for network failures it
      // carries the backend host and port into the UI. AuthException above is
      // the branch whose messages are written to be read by users.
      setState(
        () => _error = 'Could not reach the server. Check your connection.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          width: 96,
                          height: 96,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'The Multi Tool',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 32),
                      TextFormField(
                        controller: _email,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        // iOS only offers a Passwords entry when the field says
                        // what it holds; without these hints the AutofillGroup
                        // below has nothing to act on.
                        autofillHints: const [AutofillHints.username],
                        textInputAction: TextInputAction.next,
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Enter a valid email'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          border: OutlineInputBorder(),
                        ),
                        obscureText: true,
                        // newPassword on sign-up prompts iOS to offer a strong
                        // password and save it; password on sign-in asks to fill
                        // an existing one. Using the wrong one suppresses the
                        // save prompt, so this follows the mode.
                        autofillHints: [
                          _isSignUp
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        validator: (v) =>
                            validatePassword(v, isSignUp: _isSignUp),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      if (_info != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _info!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(_isSignUp ? 'Create account' : 'Sign in'),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() => _isSignUp = !_isSignUp),
                        child: Text(
                          _isSignUp
                              ? 'Have an account? Sign in'
                              : 'New here? Create an account',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/data/mock_data.dart';

import '../Register screen/Widgets/login_brand_header.dart';
import '../Register screen/Widgets/login_quote_card.dart';
import '../Register screen/Widgets/login_social_buttons.dart';
import '../Register screen/Widgets/login_secure_foooter.dart';
import '../Register screen/Widgets/password_strength_checker.dart';


/// Builds a clean OAuth callback URL for Flutter Web preserving the active
/// scheme, host, port, and path while stripping transient query/fragment params.
String buildWebOAuthRedirectUrl(Uri baseUri) {
  final path = baseUri.path.isEmpty ? '/' : baseUri.path;
  return '${baseUri.origin}$path';
}

class LoginSheet extends StatefulWidget {
  final NavigationStore app;
  final VoidCallback onClose;

  const LoginSheet({
    super.key,
    required this.app,
    required this.onClose,
  });

  @override
  State<LoginSheet> createState() => _LoginSheetState();
}

class _LoginSheetState extends State<LoginSheet> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _processing = false;
  bool _obscurePassword = true;
  bool _isSignUp = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

@override
Widget build(BuildContext context) {
  return Material(
    color: Colors.transparent,
    child:Container(
    width: double.infinity,
    constraints: BoxConstraints(
      maxWidth: 460,
      maxHeight: MediaQuery.sizeOf(context).height * 0.9,
    ),
  
    

    decoration: BoxDecoration(
      color: AppTheme.cream,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withAlpha(25),
          blurRadius: 30,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    
    child: Stack(
      children: [
      
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(26, 36, 26, 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
             crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const LoginBrandHeader(),
                const SizedBox(height: 18),
                const LoginQuoteCard(),
                const SizedBox(height: 20),

                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty || !v.contains('@')) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  onChanged: (_) {
                    if (_isSignUp) setState(() {});
                  },
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    final pw = value ?? '';
                    if (pw.isEmpty) {
                      return 'Password is required';
                    }
                    if (_isSignUp && !PasswordStrengthChecker.isStrong(pw)) {
                      return 'Password must meet all strength requirements';
                    }
                    return null;
                  },
                  onFieldSubmitted: (_) => _process(),
                ),
                if (_isSignUp) ...[
                  const SizedBox(height: 12),
                  PasswordStrengthChecker(password: _passwordController.text),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (_processing ||
                            (_isSignUp &&
                                !PasswordStrengthChecker.isStrong(
                                  _passwordController.text,
                                )))
                        ? null
                        : _process,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _processing
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isSignUp ? 'Create Account' : 'Sign In'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _processing
                      ? null
                      : () => setState(() => _isSignUp = !_isSignUp),
                  child: Text(
                    _isSignUp
                        ? 'Already have an account? Sign In'
                        : 'New here? Create an account',
                  ),
                ),

                const SizedBox(height: 24),

                LoginSocialButtons(
                  isLoading: _processing,
                  onGooglePressed: _onGooglePressed,
                  onEmailPressed: _process,
                  onClose: () {
                    
                  },
                ),

                const SizedBox(height: 28),
                const Divider(height: 1),
                const SizedBox(height: 22),
                const LoginSecureFooter(),
              ],
            ),
          ),
        ),

        // Close button
        Positioned(
          top: 10,
          right: 10,
          child: IconButton(
            onPressed:widget.onClose,
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              shape: const CircleBorder(),
            ),
          ),
        ),
      ],
    ),
    ),
  );
}

  Future<void> _onGooglePressed() async {
    if (_processing) return;
    setState(() => _processing = true);

    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? buildWebOAuthRedirectUrl(Uri.base) : null,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Google sign-in failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  Future<void> _process() async {
    if (_processing) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _processing = true;
    });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      if (_isSignUp) {
        if (!PasswordStrengthChecker.isStrong(password)) {
          if (mounted) {
            setState(() => _processing = false);
          }
          return;
        }
        await Supabase.instance.client.auth.signUp(
          email: email,
          password: password,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Account created for $email. Check your email to confirm, then sign in.',
            ),
          ),
        );
        setState(() => _isSignUp = false);
        return;
      }

      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = res.user;
      String? roleName = _extractRoleFromJwt(res.session?.accessToken) ??
          (user?.appMetadata['user_role'] as String?);

      if (roleName == null && user != null) {
        try {
          final profile = await Supabase.instance.client
              .from('users')
              .select('roles!inner(name)')
              .eq('id', user.id)
              .maybeSingle();
          roleName = (profile?['roles'] as Map<String, dynamic>?)?['name']
              as String?;
        } catch (_) {}
      }

      if (!mounted) return;
      widget.onClose();

      switch (roleName) {
        case 'super_admin':
          widget.app.setRole(RoleKey.superAdmin);
          break;
        case 'master_admin':
          widget.app.setRole(RoleKey.masterAdmin);
          break;
        case 'admin':
          widget.app.setRole(RoleKey.admin);
          break;
        case 'teacher':
          widget.app.setRole(RoleKey.coordinator);
          break;
        case 'student':
        default:
          widget.app.setRole(RoleKey.student);
          break;
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sign-in failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processing = false;
        });
      }
    }
  }

  String? _extractRoleFromJwt(String? jwt) {
    if (jwt == null || jwt.isEmpty) return null;
    try {
      final parts = jwt.split('.');
      if (parts.length != 3) return null;
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final claims = jsonDecode(payload) as Map<String, dynamic>;
      return claims['user_role'] as String?;
    } catch (_) {
      return null;
    }
  }
}

// Call this function wherever you want to open the login popup.
void openLoginPopup(BuildContext context, NavigationStore app) {
  showDialog(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierColor: Colors.black.withAlpha(120),
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: LoginSheet(
            app: app,
            onClose: () {
              Navigator.of(dialogContext, rootNavigator: true).pop();
            },
          ),
        ),
      );
    },
  );
}
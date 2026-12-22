
import 'package:flutter/material.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/data/mock_data.dart';

import '../Register screen/Widgets/login_brand_header.dart';
import '../Register screen/Widgets/login_quote_card.dart';
import '../Register screen/Widgets/login_social_buttons.dart';
import '../Register screen/Widgets/login_secure_foooter.dart';
import '../Register screen/Widgets/email_otp_field.dart';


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

  bool _processing = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

@override
Widget build(BuildContext context) {
  return Material(
    color: Colors.transparent,
    child:Container(
    width: double.infinity,
    constraints: const BoxConstraints(
      maxWidth: 460,
      maxHeight: 650,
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
          padding: const EdgeInsets.fromLTRB(26, 45, 26, 26),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
             crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const LoginBrandHeader(),
                const SizedBox(height: 28),
                const LoginQuoteCard(),
                const SizedBox(height: 30),

                EmailOtpField(
                  controller: _emailController,
                  isLoading: _processing,
                  onSubmit: _process,
                  onClose: () {
                    
                  },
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

  void _onGooglePressed() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Google sign-in will be connected next.'),
      ),
    );
  }

  Future<void> _process() async {
    if (_processing) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _processing = true;
    });

    // Temporary mock action. Actual OTP integration comes next.
    await Future.delayed(const Duration(milliseconds: 1200));

    if (!mounted) return;

    setState(() {
      _processing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('OTP integration will be added next.'),
      ),
    );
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
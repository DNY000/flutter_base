import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/extensions/context_ext.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/repositories/auth_repository.dart';

class ForgotPasswordPage extends StatefulWidget {
  final AuthRepository? authRepository;

  const ForgotPasswordPage({super.key, this.authRepository});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    final repo = widget.authRepository ?? sl<AuthRepository>();
    final result = await repo.forgotPassword(
      email: _emailController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    result.fold(
      (failure) => context.showSnackBar(failure.message, isError: true),
      (_) {
        context.showSnackBar('auth.reset_email_sent'.tr());
        context.go(RouteNames.login);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AppScaffold(
      appBar: AppAppBar(title: 'auth.forgot_password'.tr()),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppDimensions.space24.w),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.mark_email_read_outlined,
                  size: 64.w,
                  color: colorScheme.primary,
                ),
                SizedBox(height: AppDimensions.space16.h),
                Text(
                  'auth.forgot_password_desc'.tr(),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppDimensions.space24.h),
                AppTextField(
                  controller: _emailController,
                  labelText: 'auth.email'.tr(),
                  hintText: 'auth.email_hint'.tr(),
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: const Icon(Icons.email_outlined),
                  validator: AppValidators.email,
                  onSubmitted: (_) => _onSubmit(),
                ),
                SizedBox(height: AppDimensions.space24.h),
                Semantics(
                  identifier: 'forgot_password_submit_button',
                  child: AppButton(
                    text: 'auth.send_reset_link'.tr(),
                    isLoading: _isSubmitting,
                    onPressed: _isSubmitting ? null : _onSubmit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

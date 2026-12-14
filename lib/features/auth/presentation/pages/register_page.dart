import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/extensions/context_ext.dart';
import '../../../../shared/widgets/widgets.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _onRegisterPressed() {
    if (_formKey.currentState?.validate() ?? false) {
      context.read<AuthBloc>().add(
            AuthRegisterSubmitted(
              name: _nameController.text.trim(),
              email: _emailController.text.trim(),
              password: _passwordController.text,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppAppBar(title: 'auth.register'.tr()),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state.status == AuthStatus.failure) {
            context.showSnackBar(
              state.errorMessage ?? 'common.error_occurred'.tr(),
              isError: true,
            );
          } else if (state.status == AuthStatus.authenticated) {
            context.showSnackBar('auth.register_success'.tr());
          }
        },
        builder: (context, state) {
          final isLoading = state.status == AuthStatus.loading;
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(AppDimensions.space24.w),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      controller: _nameController,
                      labelText: 'auth.full_name'.tr(),
                      hintText: 'auth.full_name_hint'.tr(),
                      prefixIcon: const Icon(Icons.person_outline),
                      validator: (v) => AppValidators.required(
                        v,
                        fieldName: 'auth.full_name'.tr(),
                      ),
                    ),
                    SizedBox(height: AppDimensions.space16.h),
                    AppTextField(
                      controller: _emailController,
                      labelText: 'auth.email'.tr(),
                      hintText: 'auth.email_hint'.tr(),
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: const Icon(Icons.email_outlined),
                      validator: AppValidators.email,
                    ),
                    SizedBox(height: AppDimensions.space16.h),
                    AppTextField(
                      controller: _passwordController,
                      labelText: 'auth.password'.tr(),
                      hintText: 'auth.password_hint'.tr(),
                      isPassword: true,
                      prefixIcon: const Icon(Icons.lock_outline),
                      validator: (v) => AppValidators.password(v, minLength: 6),
                    ),
                    SizedBox(height: AppDimensions.space16.h),
                    AppTextField(
                      controller: _confirmPasswordController,
                      labelText: 'auth.confirm_password'.tr(),
                      hintText: 'auth.confirm_password_hint'.tr(),
                      isPassword: true,
                      prefixIcon: const Icon(Icons.lock_reset_outlined),
                      validator: (v) {
                        if (v != _passwordController.text) {
                          return 'auth.password_mismatch'.tr();
                        }
                        return null;
                      },
                      onSubmitted: (_) => _onRegisterPressed(),
                    ),
                    SizedBox(height: AppDimensions.space24.h),
                    Semantics(
                      identifier: 'register_submit_button',
                      child: AppButton(
                        text: 'auth.register'.tr(),
                        isLoading: isLoading,
                        onPressed: isLoading ? null : _onRegisterPressed,
                      ),
                    ),
                    SizedBox(height: AppDimensions.space12.h),
                    TextButton(
                      onPressed: () => context.go(RouteNames.login),
                      child: Text('auth.have_account_login'.tr()),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

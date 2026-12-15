import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../session.dart';
import '../widgets.dart';

String? requiredRule(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

String? emailRule(String? v) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v?.trim() ?? '') ? null : 'Enter a valid email';

String? phoneRule(String? v) =>
    RegExp(r'^\+?[0-9]{8,15}$').hasMatch(v?.trim() ?? '') ? null : '8-15 digits, e.g. +9665XXXXXXXX';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _hidden = true;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _phone, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final session = context.read<Session>();
    setState(() => _busy = true);
    await guard(context, () {
      return _register
          ? session.register({
              'fullName': _name.text.trim(),
              'email': _email.text.trim(),
              'password': _password.text,
              'phone': _phone.text.trim(),
              'city': _city.text.trim(),
            })
          : session.login(_email.text.trim(), _password.text);
    });
    if (mounted) setState(() => _busy = false);
  }

  Widget _field(TextEditingController c, String label, IconData icon,
          {String? Function(String?)? validator, TextInputType? keyboard}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: c,
          validator: validator,
          keyboardType: keyboard,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Center(child: Logo(size: 88)),
                    const SizedBox(height: 20),
                    Text('BuySell',
                        textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
                    Text(_register ? 'Create your account' : 'Welcome back',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 32),
                    if (context.watch<Session>().notice case final notice?)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(notice, textAlign: TextAlign.center),
                      ),
                    if (_register) _field(_name, 'Full name', Icons.person_outline, validator: requiredRule),
                    _field(_email, 'Email', Icons.mail_outline,
                        validator: emailRule, keyboard: TextInputType.emailAddress),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: TextFormField(
                        controller: _password,
                        obscureText: _hidden,
                        onFieldSubmitted: (_) => _submit(),
                        validator: (v) => _register && (v?.length ?? 0) < 8
                            ? 'At least 8 characters'
                            : requiredRule(v),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _hidden ? 'Show password' : 'Hide password',
                            icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setState(() => _hidden = !_hidden),
                          ),
                        ),
                      ),
                    ),
                    if (_register) ...[
                      _field(_phone, 'Phone', Icons.phone_outlined,
                          validator: phoneRule, keyboard: TextInputType.phone),
                      _field(_city, 'City', Icons.location_on_outlined),
                    ],
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(_busy ? 'Please wait…' : _register ? 'Create account' : 'Sign in'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _busy ? null : () => setState(() => _register = !_register),
                      child: Text(_register
                          ? 'Already have an account? Sign in'
                          : 'New to BuySell? Create an account'),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

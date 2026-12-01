import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/common.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _username = TextEditingController();
  final _name = TextEditingController();
  bool _signup = false;
  bool _busy = false;

  Future<void> _submit() async {
    setState(() => _busy = true);
    final err = _signup
        ? await AuthService.signUp(
            email: _email.text,
            password: _pass.text,
            username: _username.text,
            name: _name.text,
          )
        : await AuthService.signIn(_email.text, _pass.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) showMsg(context, err);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const GradientText('Runaksta', size: 52),
                const SizedBox(height: 8),
                const Text('Share your moments', style: TextStyle(color: Colors.white54)),
                const SizedBox(height: 32),
                if (_signup) ...[
                  TextField(controller: _name, decoration: const InputDecoration(hintText: 'Full name')),
                  const SizedBox(height: 12),
                  TextField(controller: _username, decoration: const InputDecoration(hintText: 'Username')),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(hintText: 'Email'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pass,
                  obscureText: true,
                  decoration: const InputDecoration(hintText: 'Password (min 6 chars)'),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(_signup ? 'Create account' : 'Log in'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => setState(() => _signup = !_signup),
                  child: Text(_signup ? 'Already have an account? Log in' : "New here? Create an account"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

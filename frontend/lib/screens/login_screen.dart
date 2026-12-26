import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api.dart';
import '../core/providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false, _hide = true;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authProvider.notifier).login(_email.text.trim(), _password.text);
    } catch (e) {
      if (mounted) setState(() { _error = errMsg(e); _loading = false; });
    }
  }

  @override
  void dispose() { _email.dispose(); _password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFFDDF3FF), Color(0xFFF4FBFF), Color(0xFFDDF9EF)],
        )),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 82, height: 82,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF087BEF), Color(0xFF27C5D8), Color(0xFF35D69A)]),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [BoxShadow(color: const Color(0xFF087BEF).withValues(alpha: .22), blurRadius: 24, offset: const Offset(0, 10))],
                  ),
                  child: const Icon(Icons.grid_view_rounded, color: Colors.white, size: 42),
                ),
                const SizedBox(height: 18),
                const Text('Employee Manager', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: Color(0xFF12243A))),
                const SizedBox(height: 6),
                const Text('Manage your workplace in one place', style: TextStyle(color: Color(0xFF6B8298))),
                const SizedBox(height: 26),
                Card(
                  elevation: 8,
                  shadowColor: const Color(0xFF087BEF).withValues(alpha: .10),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _form,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Text('Welcome back', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: Color(0xFF142A43))),
                        const SizedBox(height: 5),
                        const Text('Sign in to continue to your workspace', style: TextStyle(color: Color(0xFF7A8FA3), fontSize: 13)),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _email, keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.mail_outline_rounded)),
                          validator: (v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) ? 'Enter a valid email' : null,
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: _password, obscureText: _hide, onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setState(() => _hide = !_hide))),
                          validator: (v) => (v == null || v.isEmpty) ? 'Password is required' : null,
                        ),
                        if (_error != null) ...[const SizedBox(height: 12), Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))],
                        const SizedBox(height: 22),
                        SizedBox(height: 52, child: FilledButton(
                          onPressed: _loading ? null : _submit,
                          child: _loading ? const SizedBox(height: 19, width: 19, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Sign in', style: TextStyle(fontWeight: FontWeight.w700)),
                        )),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('SECURE EMPLOYEE WORKSPACE', style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: Color(0xFF7892A8), fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

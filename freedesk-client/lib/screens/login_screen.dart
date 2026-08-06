import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _company = TextEditingController();
  bool _obscure = true;
  bool _isRegister = false;
  String? _error;
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      body: Center(
        child: Container(
          width: 420,
          padding: const EdgeInsets.all(48),
          decoration: BoxDecoration(
            color: const Color(0xFF18181B),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF27272A)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _Logo(),
              const SizedBox(height: 20),
              const Text(AppConfig.appName,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 6),
              Text(_isRegister ? 'Create your employee account' : 'Enterprise Remote Desktop',
                style: const TextStyle(color: Color(0xFF71717A), fontSize: 14)),
              const SizedBox(height: 28),

              Row(children: [
                Expanded(child: _tab('Sign In', !_isRegister)),
                Expanded(child: _tab('Register', _isRegister)),
              ]),
              const SizedBox(height: 24),

              _buildTextField('Email', _email, false),
              const SizedBox(height: 14),
              _buildTextField('Password', _password, true),
              if (_isRegister) ...[
                const SizedBox(height: 14),
                _buildTextField('Company Name', _company, false,
                  hint: 'Provided by your administrator'),
              ],

              if (_error != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _error!.contains('submitted') ? const Color(0xFF1E3A5F) : const Color(0xFF450A0A),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _error!.contains('submitted') ? const Color(0xFF3B82F6) : const Color(0xFF7F1D1D)),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.error_outline, color: Color(0xFFFCA5A5), size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 13))),
                  ]),
                ),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : Text(_isRegister ? 'Create Account' : 'Sign In',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isRegister
                    ? 'Enter the company name provided by your administrator.'
                    : 'Your admin creates dashboard accounts. Employees register from this app.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF52525B), fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(String text, bool active) {
    return GestureDetector(
      onTap: () => setState(() { _isRegister = text == 'Register'; _error = null; }),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF3B82F6) : const Color(0xFF09090B),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(text, textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
            color: active ? Colors.white : const Color(0xFFA1A1AA))),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, bool isPassword, {String? hint}) {
    return TextField(
      controller: controller,
      obscureText: isPassword ? _obscure : false,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF52525B), fontSize: 13),
        labelStyle: const TextStyle(color: Color(0xFFA1A1AA)),
        filled: true,
        fillColor: const Color(0xFF09090B),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(_obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                    color: const Color(0xFF71717A), size: 20),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF27272A))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF27272A))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF3B82F6))),
      ),
    );
  }

  Future<void> _submit() async {
    setState(() { _error = null; _loading = true; });
    try {
      final api = context.read<ApiService>();
      if (_isRegister) {
        if (_company.text.isEmpty) { setState(() { _error = 'Company name is required'; _loading = false; }); return; }
        final res = await api.post('/auth/register-employee', {
          'email': _email.text.trim(),
          'password': _password.text,
          'companyName': _company.text.trim(),
        });
        if (res['status'] == 'pending') {
          setState(() {
            _error = 'Registration submitted! Waiting for admin approval.\nYou will be able to log in once approved.';
            _loading = false;
          });
        }
      } else {
        await context.read<AuthService>().login(_email.text.trim(), _password.text);
      }
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '');
      if (msg.toLowerCase().contains('pending')) {
        setState(() { _error = 'Your registration is pending admin approval. Please wait.'; _loading = false; });
      } else if (msg.toLowerCase().contains('rejected')) {
        setState(() { _error = 'Your registration was rejected by the administrator. Contact them for details.'; _loading = false; });
      } else if (msg.toLowerCase().contains('deactivated')) {
        setState(() { _error = 'Your account has been deactivated. Contact your administrator.'; _loading = false; });
      } else {
        setState(() { _error = msg; _loading = false; });
      }
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _company.dispose();
    super.dispose();
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72, height: 72,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: const Color(0xFF3B82F6).withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: const Icon(Icons.desktop_windows_rounded, size: 36, color: Colors.white),
    );
  }
}
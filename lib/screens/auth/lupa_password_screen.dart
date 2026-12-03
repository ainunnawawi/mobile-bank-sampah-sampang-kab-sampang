import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../services/api_service.dart';

class LupaPasswordScreen extends StatefulWidget {
  final String? deepLinkToken;
  final String? deepLinkEmail;

  const LupaPasswordScreen({
    super.key,
    this.deepLinkToken,
    this.deepLinkEmail,
  });

  @override
  State<LupaPasswordScreen> createState() => _LupaPasswordScreenState();
}

class _LupaPasswordScreenState extends State<LupaPasswordScreen> {
  final _emailController = TextEditingController();
  final _tokenController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isEmailSubmitted = false;
  bool _showResetForm = false;
  bool _isLoading = false;
  bool _isPasswordVisible = false;
  bool _isConfirmVisible = false;

  @override
  void initState() {
    super.initState();
    if (widget.deepLinkEmail != null && widget.deepLinkEmail!.trim().isNotEmpty) {
      _emailController.text = widget.deepLinkEmail!.trim();
    }
    if (widget.deepLinkToken != null && widget.deepLinkToken!.trim().isNotEmpty) {
      _tokenController.text = _extractToken(widget.deepLinkToken!);
      _isEmailSubmitted = true;
      _showResetForm = true;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _tokenController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String _extractToken(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('token')) {
      final qToken = uri.queryParameters['token']?.trim() ?? '';
      if (qToken.isNotEmpty) {
        if (_emailController.text.trim().isEmpty &&
            uri.queryParameters['email'] != null) {
          _emailController.text = uri.queryParameters['email']!.trim();
        }
        return qToken;
      }
    }

    final match = RegExp(r'[?&]token=([^&]+)').firstMatch(trimmed);
    if (match != null && match.groupCount >= 1) {
      return Uri.decodeComponent(match.group(1)!).trim();
    }

    return trimmed;
  }

  Future<void> _kirimEmailReset() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan email Anda!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final result = await ApiService.kirimResetPasswordEmail(email: email);

    if (!mounted) return;
    setState(() => _isLoading = false);

    final bool isSuccess = result['success'] == true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text((result['message'] ?? '').toString()),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
      ),
    );

    if (isSuccess) {
      setState(() {
        _isEmailSubmitted = true;
        _showResetForm = false;
      });
    }
  }

  Future<void> _resetPasswordBaru() async {
    final email = _emailController.text.trim();
    final token = _extractToken(_tokenController.text);
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan email terdaftar Anda!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan token atau link reset dari email!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (password.isEmpty || confirm.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lengkapi password baru!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (password != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Konfirmasi password tidak cocok!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final result = await ApiService.submitPasswordBaru(
      email: email,
      token: token,
      password: password,
      passwordConfirmation: confirm,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    final bool isSuccess = result['success'] == true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text((result['message'] ?? '').toString()),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
      ),
    );

    if (isSuccess) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget currentBody;
    if (_showResetForm) {
      currentBody = _buildFormPasswordBaru();
    } else if (_isEmailSubmitted) {
      currentBody = _buildTampilanCekEmail();
    } else {
      currentBody = _buildFormMintaEmail();
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundPage,
      appBar: AppBar(
        backgroundColor: AppColors.primarySage,
        elevation: 0,
        title: const Text(
          'Lupa Password',
          style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            currentBody,
          ],
        ),
      ),
    );
  }

  Widget _buildFormMintaEmail() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.lock_reset_rounded, size: 80, color: AppColors.primarySage),
        const SizedBox(height: 16),
        const Text(
          'Reset Password',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        const SizedBox(height: 8),
        const Text(
          'Masukkan email terdaftar Anda. Kami akan mengirimkan link/token untuk me-reset password akun Anda.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, fontSize: 13),
        ),
        const SizedBox(height: 32),
        const Text('Email Terdaftar', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark)),
        const SizedBox(height: 6),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: 'contoh@gmail.com',
            filled: true,
            fillColor: AppColors.primarySage.withValues(alpha: 0.15),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: _isLoading ? null : _kirimEmailReset,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primarySage,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : const Text(
                  'Kirim Link Reset',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _isLoading
              ? null
              : () => setState(() => _showResetForm = true),
          child: const Text('Sudah punya token / link reset? Masukkan di sini'),
        ),
      ],
    );
  }

  Widget _buildTampilanCekEmail() {
    return Column(
      children: [
        const SizedBox(height: 30),
        const Icon(Icons.mark_email_read_rounded, size: 80, color: AppColors.primarySage),
        const SizedBox(height: 16),
        const Text(
          'Cek Email Anda',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        const SizedBox(height: 8),
        Text(
          'Link/token reset password telah dikirim ke:\n${_emailController.text}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textDark, fontSize: 14),
        ),
        const SizedBox(height: 12),
        const Text(
          'Buka link dari email atau tempelkan token/link reset untuk membuat password baru.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black45, fontSize: 13),
        ),
        const SizedBox(height: 28),
        ElevatedButton(
          onPressed: () => setState(() => _showResetForm = true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primarySage,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: const Text(
            'Input Token & Password Baru',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => setState(() {
            _isEmailSubmitted = false;
            _showResetForm = false;
          }),
          child: const Text('Ubah Email'),
        ),
      ],
    );
  }

  Widget _buildFormPasswordBaru() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Buat Password Baru',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        const SizedBox(height: 4),
        const Text(
          'Masukkan token/link dari email dan password baru Anda',
          style: TextStyle(color: Colors.black54, fontSize: 13),
        ),
        const SizedBox(height: 20),
        const Text('Email Terdaftar', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark)),
        const SizedBox(height: 6),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: 'contoh@gmail.com',
            filled: true,
            fillColor: AppColors.primarySage.withValues(alpha: 0.15),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Token atau Link Reset', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark)),
        const SizedBox(height: 6),
        TextField(
          controller: _tokenController,
          decoration: InputDecoration(
            hintText: 'Tempel token atau link dari email',
            filled: true,
            fillColor: AppColors.primarySage.withValues(alpha: 0.15),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Password Baru', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark)),
        const SizedBox(height: 6),
        TextField(
          controller: _passwordController,
          obscureText: !_isPasswordVisible,
          decoration: InputDecoration(
            hintText: 'Minimal 8 karakter',
            filled: true,
            fillColor: AppColors.primarySage.withValues(alpha: 0.15),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            suffixIcon: IconButton(
              icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Konfirmasi Password Baru', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark)),
        const SizedBox(height: 6),
        TextField(
          controller: _confirmPasswordController,
          obscureText: !_isConfirmVisible,
          decoration: InputDecoration(
            hintText: 'Ulangi password baru',
            filled: true,
            fillColor: AppColors.primarySage.withValues(alpha: 0.15),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            suffixIcon: IconButton(
              icon: Icon(_isConfirmVisible ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _isConfirmVisible = !_isConfirmVisible),
            ),
          ),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: _isLoading ? null : _resetPasswordBaru,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primarySage,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : const Text(
                  'Simpan Password Baru',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
        ),
      ],
    );
  }
}
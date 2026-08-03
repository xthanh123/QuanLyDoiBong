import 'package:flutter/material.dart';
import 'auth_service.dart';
import 'otp_screen.dart'; // Import màn OTP mới

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Toggle giữa chế độ Đăng nhập và Đăng ký
  bool _isLogin = true;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  final AuthService _authService = AuthService();

  static const Color primaryBg = Color(0xFF121212); // Nền đen chủ đạo
  static const Color secondaryBg = Color(0xFF1E1E1E); // Xám đen cho Card/Field
  static const Color beerColor = Color(0xFFFFC107); // Vàng Bia đặc trưng

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF4CD964),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 1. LOGO & BRANDING ĐỘI BÓNG
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: secondaryBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: beerColor, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: beerColor.withValues(alpha: 0.15),
                          blurRadius: 24,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.sports_soccer,
                      color: beerColor,
                      size: 64,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'FC BEER',
                    style: TextStyle(
                      color: beerColor,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Đam mê bất tận - Nhậu nhẹt bất bại',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // 2. Ô NHẬP TÊN CẦU THỦ (Chỉ hiển thị ở chế độ ĐĂNG KÝ)
                  if (!_isLogin) ...[
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.person_outline, color: beerColor),
                        labelText: 'Họ và tên cầu thủ',
                        labelStyle: const TextStyle(color: Colors.white60),
                        filled: true,
                        fillColor: secondaryBg,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey[800]!, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: beerColor, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 3. Ô NHẬP EMAIL (GMAIL)
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.email_outlined, color: beerColor),
                      labelText: 'Gmail / Email',
                      labelStyle: const TextStyle(color: Colors.white60),
                      filled: true,
                      fillColor: secondaryBg,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey[800]!, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: beerColor, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Ô NHẬP SỐ ĐIỆN THOẠI (Chỉ hiển thị ở chế độ ĐĂNG KÝ)
                  if (!_isLogin) ...[
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.phone_outlined, color: beerColor),
                        labelText: 'Số điện thoại',
                        labelStyle: const TextStyle(color: Colors.white60),
                        filled: true,
                        fillColor: secondaryBg,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey[800]!, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: beerColor, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 5. Ô NHẬP MẬT KHẨU
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.lock_outlined, color: beerColor),
                      labelText: 'Mật khẩu',
                      labelStyle: const TextStyle(color: Colors.white60),
                      filled: true,
                      fillColor: secondaryBg,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey[800]!, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: beerColor, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 6. Ô NHẬP LẠI MẬT KHẨU (Chỉ hiển thị ở chế độ ĐĂNG KÝ)
                  if (!_isLogin) ...[
                    TextField(
                      controller: _confirmPasswordController,
                      obscureText: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock_outline, color: beerColor),
                        labelText: 'Nhập lại mật khẩu',
                        labelStyle: const TextStyle(color: Colors.white60),
                        filled: true,
                        fillColor: secondaryBg,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey[800]!, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: beerColor, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const SizedBox(height: 8),

                  // 7. NÚT ĐĂNG NHẬP / ĐĂNG KÝ CHÍNH
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        final String email = _emailController.text.trim();
                        final String password = _passwordController.text.trim();

                        if (_isLogin) {
                          if (email.isEmpty || password.isEmpty) {
                            _showSnackBar('Vui lòng nhập đầy đủ thông tin!');
                            return;
                          }
                          _authService.loginUser(context, email, password);
                        } else {
                          final String name = _nameController.text.trim();
                          final String phone = _phoneController.text.trim();
                          final String confirmPass = _confirmPasswordController.text.trim();

                          if (name.isEmpty || email.isEmpty || phone.isEmpty || password.isEmpty || confirmPass.isEmpty) {
                            _showSnackBar('Vui lòng điền đầy đủ tất cả các trường!');
                            return;
                          }

                          if (password != confirmPass) {
                            _showSnackBar('Mật khẩu nhập lại không trùng khớp!');
                            return;
                          }

                          if (password.length < 6) {
                            _showSnackBar('Mật khẩu phải chứa ít nhất 6 ký tự!');
                            return;
                          }

                          // Chuyển ngay sang màn hình xác thực OTP
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => OtpScreen(
                                email: email,
                                password: password,
                                name: name,
                                phone: phone,
                              ),
                            ),
                          ).then((_) {
                            // Khi quay về từ màn OTP, reset form đăng ký
                            if (mounted) {
                              setState(() {
                                _isLogin = true;
                                _nameController.clear();
                                _phoneController.clear();
                                _passwordController.clear();
                                _confirmPasswordController.clear();
                              });
                            }
                          });
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: beerColor,
                        foregroundColor: Colors.black,
                        elevation: 4,
                        shadowColor: beerColor.withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        _isLogin ? "ĐĂNG NHẬP" : "ĐĂNG KÝ",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 8. NÚT CHUYỂN ĐỔI CHẾ ĐỘ ĐĂNG NHẬP <-> ĐĂNG KÝ
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isLogin = !_isLogin;
                      });
                    },
                    child: Text(
                      _isLogin
                          ? "Chưa có tài khoản? Đăng ký ngay"
                          : "Đã có tài khoản? Đăng nhập ngay",
                      style: const TextStyle(
                        color: beerColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

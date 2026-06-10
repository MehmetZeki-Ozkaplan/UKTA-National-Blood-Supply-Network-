import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'register_screen.dart';
import 'home_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _tcController = TextEditingController();
  final _passwordController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isPasswordObscured = true;
  bool _isLoading = false;
  bool _rememberMe = false;

  String? _tcError;
  String? _passwordError;

  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startAnimations();
    _loadRememberedUser();
    _checkAutoLogin();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOutBack),
      ),
    );
  }

  void _startAnimations() {
    _animationController.forward();
  }

  Future<void> _loadRememberedUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isRemembered = prefs.getBool('remember_me') ?? false;
      final rememberedTC = prefs.getString('remembered_tc');

      if (isRemembered && rememberedTC != null && rememberedTC.isNotEmpty) {
        setState(() {
          _tcController.text = rememberedTC;
          _rememberMe = true;
        });

        print('Hatırlanan kullanıcı yüklendi: $rememberedTC');
      }
    } catch (e) {
      print('Hatırlanan kullanıcı yüklenirken hata: $e');
    }
  }

  Future<void> _saveRememberMe() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (_rememberMe && _tcController.text.trim().isNotEmpty) {
        await prefs.setString('remembered_tc', _tcController.text.trim());
        await prefs.setBool('remember_me', true);
        await prefs.setString(
          'remember_me_date',
          DateTime.now().toIso8601String(),
        );

        print('Kullanıcı bilgileri hatırlanmak üzere kaydedildi');
      } else {
        await prefs.remove('remembered_tc');
        await prefs.setBool('remember_me', false);
        await prefs.remove('remember_me_date');

        print('Hatırlanan kullanıcı bilgileri temizlendi');
      }
    } catch (e) {
      print('Beni hatırla bilgileri kaydedilirken hata: $e');
    }
  }

  Future<void> _clearRememberedUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('remembered_tc');
      await prefs.setBool('remember_me', false);
      await prefs.remove('remember_me_date');

      setState(() {
        _rememberMe = false;
      });

      print('Hatırlanan kullanıcı bilgileri tamamen temizlendi');
    } catch (e) {
      print('Hatırlanan kullanıcı bilgileri temizlenirken hata: $e');
    }
  }

  Future<void> _checkAutoLogin() async {
    try {
      User? currentUser = _auth.currentUser;

      if (currentUser != null) {
        print('Mevcut kullanıcı oturumu: ${currentUser.uid}');

        DocumentSnapshot userDoc =
            await _firestore.collection('users').doc(currentUser.uid).get();

        if (userDoc.exists) {
          Map<String, dynamic> userData =
              userDoc.data() as Map<String, dynamic>;

          String accountStatus = userData['accountStatus'] ?? 'active';
          bool isActive = userData['isActive'] ?? true;

          print('Hesap Durumu: $accountStatus');
          print('Aktif mi: $isActive');

          // ✅ SADECE SUSPENDED VE INACTIVE KONTROLÜ
          if (accountStatus == 'suspended') {
            await _auth.signOut();
            await _clearRememberedUser();
            _showErrorMessage(
              'Hesabınız askıya alınmış. Lütfen destek ile iletişime geçin.',
            );
            return;
          }

          if (!isActive) {
            await _auth.signOut();
            await _clearRememberedUser();
            _showErrorMessage(
              'Hesabınız aktif değil. Lütfen destek ile iletişime geçin.',
            );
            return;
          }

          // Otomatik giriş başarılı
          await _firestore.collection('users').doc(currentUser.uid).update({
            'lastLoginAt': FieldValue.serverTimestamp(),
          });

          print('Otomatik giriş yapılıyor...');

          if (mounted) {
            _showSuccessMessage(
              'Otomatik giriş yapıldı. Hoş geldiniz, ${userData['name']}!',
            );

            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder:
                        (context, animation, secondaryAnimation) =>
                            const HomeScreen(),
                    transitionsBuilder: (
                      context,
                      animation,
                      secondaryAnimation,
                      child,
                    ) {
                      return FadeTransition(opacity: animation, child: child);
                    },
                    transitionDuration: const Duration(milliseconds: 500),
                  ),
                );
              }
            });
          }
          return;
        } else {
          print('Kullanıcı verisi bulunamadı, oturum kapatılıyor');
          await _auth.signOut();
          await _clearRememberedUser();
        }
      } else {
        print('Aktif kullanıcı oturumu yok');
      }
    } catch (e) {
      print('Otomatik giriş kontrolünde hata: $e');
      await _auth.signOut();
      await _clearRememberedUser();
    }
  }

  @override
  void dispose() {
    _tcController.dispose();
    _passwordController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  String? _validateTC(String? value) {
    if (value == null || value.isEmpty) {
      return 'TC Kimlik No gerekli';
    }
    if (value.length != 11) {
      return 'TC Kimlik No 11 haneli olmalı';
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
      return 'TC Kimlik No sadece rakam içermeli';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Parola gerekli';
    }
    if (value.length < 6) {
      return 'Parola en az 6 karakter olmalı';
    }
    return null;
  }

  Future<void> _loginWithFirebase() async {
    try {
      setState(() {
        _isLoading = true;
      });

      setState(() {
        _tcError = _validateTC(_tcController.text.trim());
        _passwordError = _validatePassword(_passwordController.text.trim());
      });

      if (_tcError != null || _passwordError != null) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      String email = '${_tcController.text.trim()}@sifa.com';
      String password = _passwordController.text.trim();

      print('Giriş denemesi: $email');

      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = userCredential.user;
      if (user != null) {
        print('Firebase Auth başarılı: ${user.uid}');

        DocumentSnapshot userDoc =
            await _firestore.collection('users').doc(user.uid).get();

        if (!userDoc.exists) {
          await _auth.signOut();
          _showErrorMessage(
            'Kullanıcı bilgileri bulunamadı. Lütfen kayıt olun.',
          );
          return;
        }

        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;

        print('Kullanıcı Adı: ${userData['name']}');
        print('Kan Grubu: ${userData['bloodGroup']}');
        print('Şehir: ${userData['city']}');

        String accountStatus = userData['accountStatus'] ?? 'active';
        bool isActive = userData['isActive'] ?? true;

        print('Hesap Durumu: $accountStatus');
        print('Aktif mi: $isActive');

        // ✅ SADECE SUSPENDED VE INACTIVE KONTROLÜ
        if (accountStatus == 'suspended') {
          await _auth.signOut();
          _showErrorMessage(
            'Hesabınız askıya alınmış. Lütfen destek ile iletişime geçin.',
          );
          return;
        }

        if (!isActive) {
          await _auth.signOut();
          _showErrorMessage(
            'Hesabınız aktif değil. Lütfen destek ile iletişime geçin.',
          );
          return;
        }

        await _saveRememberMe();

        await _firestore.collection('users').doc(user.uid).update({
          'lastLoginAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        print('lastLoginAt güncellendi');

        _showSuccessMessage(
          'Giriş başarılı! Hoş geldiniz, ${userData['name']}',
        );

        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder:
                    (context, animation, secondaryAnimation) =>
                        const HomeScreen(),
                transitionsBuilder: (
                  context,
                  animation,
                  secondaryAnimation,
                  child,
                ) {
                  return FadeTransition(opacity: animation, child: child);
                },
                transitionDuration: const Duration(milliseconds: 500),
              ),
            );
          }
        });
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Giriş sırasında bir hata oluştu';

      switch (e.code) {
        case 'user-not-found':
          errorMessage =
              'Bu TC kimlik numarası ile kayıtlı kullanıcı bulunamadı.';
          break;
        case 'wrong-password':
          errorMessage = 'Parola hatalı. Lütfen tekrar deneyin.';
          break;
        case 'invalid-email':
          errorMessage = 'Geçersiz email formatı.';
          break;
        case 'user-disabled':
          errorMessage = 'Bu hesap devre dışı bırakılmış.';
          break;
        case 'too-many-requests':
          errorMessage =
              'Çok fazla başarısız giriş denemesi. Lütfen daha sonra tekrar deneyin.';
          break;
        case 'network-request-failed':
          errorMessage = 'İnternet bağlantınızı kontrol edin.';
          break;
        case 'invalid-credential':
          errorMessage = 'TC kimlik numarası veya parola hatalı.';
          break;
        default:
          errorMessage = 'Giriş sırasında bir hata oluştu: ${e.message}';
      }

      print('Firebase Auth Hatası: ${e.code}');
      _showErrorMessage(errorMessage);
    } catch (e) {
      print('Beklenmeyen hata: $e');
      _showErrorMessage('Beklenmeyen hata: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showSuccessMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(message, style: const TextStyle(fontSize: 14)),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(message, style: const TextStyle(fontSize: 14)),
              ),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _navigateToForgotPassword() {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder:
            (context, animation, secondaryAnimation) =>
                const ForgotPasswordScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeInOut),
            ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  void _navigateToRegister() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder:
            (context, animation, secondaryAnimation) => const RegisterScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeInOut),
            ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 60),

                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        child: Image.asset(
                          'lib/assets/images/logo.png',
                          height: 100,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        'Hoş Geldiniz',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'ŞİFA kan bağışı platformuna giriş yapın',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 48),

                SlideTransition(
                  position: _slideAnimation,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          spreadRadius: 2,
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Giriş Bilgileri',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade800,
                          ),
                        ),
                        const SizedBox(height: 24),

                        TextFormField(
                          controller: _tcController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(11),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _tcError = _validateTC(value);
                            });
                          },
                          decoration: _buildInputDecoration(
                            labelText: 'TC Kimlik Numarası',
                            hintText: 'TC Kimlik numaranızı girin',
                            prefixIcon: Icons.credit_card,
                            errorText: _tcError,
                          ),
                          validator: _validateTC,
                        ),

                        const SizedBox(height: 20),

                        TextFormField(
                          controller: _passwordController,
                          obscureText: _isPasswordObscured,
                          onChanged: (value) {
                            setState(() {
                              _passwordError = _validatePassword(value);
                            });
                          },
                          decoration: _buildInputDecoration(
                            labelText: 'Parola',
                            hintText: 'Parolanızı girin',
                            prefixIcon: Icons.lock_rounded,
                            errorText: _passwordError,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _isPasswordObscured
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                color: Colors.grey.shade600,
                              ),
                              onPressed: () {
                                setState(() {
                                  _isPasswordObscured = !_isPasswordObscured;
                                });
                              },
                            ),
                          ),
                          validator: _validatePassword,
                        ),

                        const SizedBox(height: 16),

                        Row(
                          children: [
                            Transform.scale(
                              scale: 0.9,
                              child: Checkbox(
                                value: _rememberMe,
                                onChanged: (value) {
                                  setState(() {
                                    _rememberMe = value ?? false;
                                  });
                                },
                                activeColor: Colors.red.shade600,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _rememberMe = !_rememberMe;
                                });
                              },
                              child: Text(
                                'Beni hatırla',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: _navigateToForgotPassword,
                              child: Text(
                                'Parolamı unuttum',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.red.shade600,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),

                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _loginWithFirebase,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shadowColor: Colors.red.withOpacity(0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              disabledBackgroundColor: Colors.grey.shade400,
                            ),
                            child:
                                _isLoading
                                    ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                    : const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.login_rounded, size: 20),
                                        SizedBox(width: 8),
                                        Text(
                                          'Giriş Yap',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                Center(
                  child: TextButton(
                    onPressed: _navigateToRegister,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey.shade600,
                        ),
                        children: [
                          const TextSpan(text: 'Hesabınız yok mu? '),
                          TextSpan(
                            text: 'Kayıt Ol',
                            style: TextStyle(
                              color: Colors.red.shade600,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.security,
                        color: Colors.green.shade600,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Verileriniz 256-bit SSL şifreleme ile korunmaktadır.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String labelText,
    required String hintText,
    required IconData prefixIcon,
    String? errorText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixIcon: Icon(
        prefixIcon,
        color: errorText == null ? Colors.red.shade600 : Colors.red.shade700,
      ),
      suffixIcon: suffixIcon,
      errorText: errorText,
      errorMaxLines: 2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: errorText == null ? Colors.grey.shade300 : Colors.red.shade400,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: errorText == null ? Colors.red.shade600 : Colors.red.shade700,
          width: 2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.red.shade700, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.red.shade700, width: 2),
      ),
      filled: true,
      fillColor: errorText == null ? Colors.white : Colors.red.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    );
  }
}

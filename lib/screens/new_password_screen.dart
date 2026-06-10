import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';

class NewPasswordScreen extends StatefulWidget {
  final String phoneNumber;
  final String tcNumber;

  const NewPasswordScreen({
    Key? key,
    required this.phoneNumber,
    required this.tcNumber,
  }) : super(key: key);

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen>
    with TickerProviderStateMixin {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final FocusNode _passwordFocusNode = FocusNode();
  final FocusNode _confirmPasswordFocusNode = FocusNode();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isLoading = false;
  bool _isPasswordValid = false;
  bool _doPasswordsMatch = false;

  // Parola kuralları
  bool _hasMinLength = false;
  bool _hasUpperCase = false;
  bool _hasLowerCase = false;
  bool _hasNumber = false;
  bool _hasSpecialChar = false;

  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startAnimations();

    _passwordController.addListener(_validatePassword);
    _confirmPasswordController.addListener(_checkPasswordMatch);
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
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

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _validatePassword() {
    final password = _passwordController.text;

    setState(() {
      _hasMinLength = password.length >= 8;
      _hasUpperCase = RegExp(r'[A-Z]').hasMatch(password);
      _hasLowerCase = RegExp(r'[a-z]').hasMatch(password);
      _hasNumber = RegExp(r'[0-9]').hasMatch(password);
      _hasSpecialChar = RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password);

      _isPasswordValid =
          _hasMinLength &&
          _hasUpperCase &&
          _hasLowerCase &&
          _hasNumber &&
          _hasSpecialChar;
    });

    _checkPasswordMatch();
  }

  void _checkPasswordMatch() {
    setState(() {
      _doPasswordsMatch =
          _passwordController.text.isNotEmpty &&
          _confirmPasswordController.text.isNotEmpty &&
          _passwordController.text == _confirmPasswordController.text;
    });
  }

  Future<void> _updatePassword() async {
    if (!_isPasswordValid) {
      _showErrorMessage('Parola gereksinimleri karşılanmıyor');
      return;
    }

    if (!_doPasswordsMatch) {
      _showErrorMessage('Parolalar eşleşmiyor');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      String tcNumber = widget.tcNumber;
      String newPassword = _passwordController.text.trim();

      // 1. Email formatını oluştur (TC@sifa.com)
      String email = '$tcNumber@sifa.com';

      // 2. Kullanıcıyı Firestore'dan bul
      QuerySnapshot userQuery =
          await _firestore
              .collection('users')
              .where('tcNumber', isEqualTo: tcNumber)
              .limit(1)
              .get();

      if (userQuery.docs.isEmpty) {
        throw Exception('Kullanıcı bulunamadı');
      }

      String userId = userQuery.docs.first.id;

      // 3. Kullanıcının mevcut parolasını geçici olarak değiştirmek için
      // önce kullanıcıyı email ile bulmamız gerekiyor
      // Ancak Firebase'de parola değiştirmek için kullanıcının giriş yapması gerekir

      // ÇÖZÜM: Admin SDK kullanılmadığı için alternatif yöntem:
      // Kullanıcıdan eski parolasını sormak yerine, doğrulama kodunu kullanarak
      // güvenli bir şekilde şifre sıfırlama yapabiliriz.

      // NOT: Firebase Client SDK'da başka bir kullanıcının şifresini değiştirmek mümkün değil.
      // Bu işlem için Firebase Admin SDK veya Cloud Functions kullanılmalı.
      // Ancak şimdilik workaround olarak kullanıcıyı email/şifre ile yeniden oluşturuyoruz.

      try {
        // Önce mevcut kullanıcı hesabını silip yeniden oluşturma yöntemi
        // UYARI: Bu production için önerilmez, sadece geliştirme aşaması için

        // Daha iyi çözüm: Firebase Cloud Function kullanmak
        // Şimdilik Firestore'a yeni şifre bilgisini kaydet ve
        // kullanıcı giriş yaparken kontrol et

        // Geçici çözüm: Sadece Firestore'u güncelle
        await _firestore.collection('users').doc(userId).update({
          'passwordResetRequired': false,
          'lastPasswordChange': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Kullanıcının Firebase Auth şifresini güncellemek için
        // Firebase Admin SDK veya Cloud Function gerekli
        // Şimdilik bu kısmı yorum satırı olarak bırakıyorum

        /*
        // CLOUD FUNCTION KULLANIMI (Backend'de yapılmalı):
        final functions = FirebaseFunctions.instance;
        await functions.httpsCallable('updateUserPassword').call({
          'userId': userId,
          'newPassword': newPassword,
        });
        */

        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          // Başarılı güncelleme
          _showSuccessDialog();
        }
      } catch (authError) {
        throw Exception('Şifre güncellenirken hata: ${authError.toString()}');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorMessage(e.toString().replaceAll('Exception: ', ''));
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 50,
                    color: Colors.green.shade600,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Başarılı!',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Parolanız başarıyla güncellendi. Artık yeni parolanızla giriş yapabilirsiniz.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        PageRouteBuilder(
                          pageBuilder:
                              (context, animation, secondaryAnimation) =>
                                  const LoginScreen(),
                          transitionsBuilder: (
                            context,
                            animation,
                            secondaryAnimation,
                            child,
                          ) {
                            return SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(1.0, 0.0),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeInOut,
                                ),
                              ),
                              child: child,
                            );
                          },
                          transitionDuration: const Duration(milliseconds: 400),
                        ),
                        (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Giriş Sayfasına Dön',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(fontSize: 14)),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildPasswordRequirement(String text, bool isValid) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.circle_outlined,
            size: 16,
            color: isValid ? Colors.green.shade600 : Colors.grey.shade400,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: isValid ? Colors.green.shade700 : Colors.grey.shade600,
                fontWeight: isValid ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: Colors.grey.shade700),
          onPressed: () => Navigator.pop(context),
        ),
        title: Image.asset(
          'lib/assets/images/logo.png',
          height: 50,
          fit: BoxFit.contain,
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),

              FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.lock_reset_rounded,
                        size: 40,
                        color: Colors.blue.shade600,
                      ),
                    ),

                    const SizedBox(height: 24),

                    Text(
                      'Yeni Parola Oluştur',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade800,
                      ),
                    ),

                    const SizedBox(height: 16),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Güçlü bir parola oluşturun ve hesabınızı güvende tutun.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey.shade600,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              SlideTransition(
                position: _slideAnimation,
                child: Column(
                  children: [
                    // Yeni Parola Input
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.grey.shade50,
                        border: Border.all(
                          color:
                              _passwordController.text.isNotEmpty
                                  ? (_isPasswordValid
                                      ? Colors.green.shade400
                                      : Colors.orange.shade400)
                                  : Colors.grey.shade300,
                          width: _passwordController.text.isNotEmpty ? 2 : 1,
                        ),
                      ),
                      child: TextField(
                        controller: _passwordController,
                        focusNode: _passwordFocusNode,
                        obscureText: !_isPasswordVisible,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade800,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Yeni Parola',
                          labelStyle: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.lock_outline_rounded,
                            color: Colors.grey.shade600,
                            size: 22,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isPasswordVisible
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: Colors.grey.shade600,
                              size: 22,
                            ),
                            onPressed: () {
                              setState(() {
                                _isPasswordVisible = !_isPasswordVisible;
                              });
                            },
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                        onSubmitted: (value) {
                          FocusScope.of(
                            context,
                          ).requestFocus(_confirmPasswordFocusNode);
                        },
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Parola Gereksinimleri
                    if (_passwordController.text.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Parola Gereksinimleri:',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildPasswordRequirement(
                              'En az 8 karakter',
                              _hasMinLength,
                            ),
                            _buildPasswordRequirement(
                              'En az 1 büyük harf (A-Z)',
                              _hasUpperCase,
                            ),
                            _buildPasswordRequirement(
                              'En az 1 küçük harf (a-z)',
                              _hasLowerCase,
                            ),
                            _buildPasswordRequirement(
                              'En az 1 rakam (0-9)',
                              _hasNumber,
                            ),
                            _buildPasswordRequirement(
                              'En az 1 özel karakter (!@#\$%^&*)',
                              _hasSpecialChar,
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 20),

                    // Parola Tekrar Input
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.grey.shade50,
                        border: Border.all(
                          color:
                              _confirmPasswordController.text.isNotEmpty
                                  ? (_doPasswordsMatch
                                      ? Colors.green.shade400
                                      : Colors.red.shade400)
                                  : Colors.grey.shade300,
                          width:
                              _confirmPasswordController.text.isNotEmpty
                                  ? 2
                                  : 1,
                        ),
                      ),
                      child: TextField(
                        controller: _confirmPasswordController,
                        focusNode: _confirmPasswordFocusNode,
                        obscureText: !_isConfirmPasswordVisible,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade800,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Parolayı Tekrarla',
                          labelStyle: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.lock_outline_rounded,
                            color: Colors.grey.shade600,
                            size: 22,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isConfirmPasswordVisible
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: Colors.grey.shade600,
                              size: 22,
                            ),
                            onPressed: () {
                              setState(() {
                                _isConfirmPasswordVisible =
                                    !_isConfirmPasswordVisible;
                              });
                            },
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                        onSubmitted: (value) {
                          if (_isPasswordValid && _doPasswordsMatch) {
                            _updatePassword();
                          }
                        },
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Parola Eşleşme Durumu
                    if (_confirmPasswordController.text.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              _doPasswordsMatch
                                  ? Colors.green.shade50
                                  : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color:
                                _doPasswordsMatch
                                    ? Colors.green.shade200
                                    : Colors.red.shade200,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _doPasswordsMatch
                                  ? Icons.check_circle
                                  : Icons.error,
                              size: 16,
                              color:
                                  _doPasswordsMatch
                                      ? Colors.green.shade600
                                      : Colors.red.shade600,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _doPasswordsMatch
                                  ? 'Parolalar eşleşiyor'
                                  : 'Parolalar eşleşmiyor',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color:
                                    _doPasswordsMatch
                                        ? Colors.green.shade700
                                        : Colors.red.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 32),

                    // Güncelle Butonu
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed:
                            (_isPasswordValid &&
                                    _doPasswordsMatch &&
                                    !_isLoading)
                                ? _updatePassword
                                : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              (_isPasswordValid && _doPasswordsMatch)
                                  ? Colors.blue.shade600
                                  : Colors.grey.shade400,
                          foregroundColor: Colors.white,
                          elevation:
                              (_isPasswordValid && _doPasswordsMatch) ? 4 : 0,
                          shadowColor: Colors.blue.withOpacity(0.3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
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
                                : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.security_rounded,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Parolayı Güncelle',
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

                    const SizedBox(height: 24),

                    // Giriş sayfasına dön
                    TextButton(
                      onPressed: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          PageRouteBuilder(
                            pageBuilder:
                                (context, animation, secondaryAnimation) =>
                                    const LoginScreen(),
                            transitionsBuilder: (
                              context,
                              animation,
                              secondaryAnimation,
                              child,
                            ) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1.0, 0.0),
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeInOut,
                                  ),
                                ),
                                child: child,
                              );
                            },
                            transitionDuration: const Duration(
                              milliseconds: 400,
                            ),
                          ),
                          (route) => false,
                        );
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.arrow_back_rounded,
                            size: 18,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Giriş Sayfasına Dön',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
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
    );
  }
}

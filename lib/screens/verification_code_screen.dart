import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'new_password_screen.dart';
import 'login_screen.dart';

class VerificationCodeScreen extends StatefulWidget {
  final String phoneNumber;
  final String verificationId;
  final String tcNumber;

  const VerificationCodeScreen({
    Key? key,
    required this.phoneNumber,
    required this.verificationId,
    required this.tcNumber,
  }) : super(key: key);

  @override
  State<VerificationCodeScreen> createState() => _VerificationCodeScreenState();
}

class _VerificationCodeScreenState extends State<VerificationCodeScreen>
    with TickerProviderStateMixin {
  final List<TextEditingController> _controllers = List.generate(
    6,
    (index) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (index) => FocusNode());

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isLoading = false;
  bool _isComplete = false;
  String _verificationCode = '';

  // Sayaç için değişkenler
  Timer? _timer;
  int _secondsRemaining = 60;
  bool _canResend = false;

  // Firebase instance
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ÇÖZÜM: Verification ID'yi state olarak tut
  late String _currentVerificationId;

  @override
  void initState() {
    super.initState();
    _currentVerificationId = widget.verificationId; // İlk değeri ata
    _initializeAnimations();
    _startAnimations();
    _startTimer();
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

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        setState(() {
          _canResend = true;
        });
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var focusNode in _focusNodes) {
      focusNode.dispose();
    }
    _animationController.dispose();
    super.dispose();
  }

  void _onCodeChanged(String value, int index) {
    setState(() {
      _verificationCode =
          _controllers.map((controller) => controller.text).join();
      _isComplete = _verificationCode.length == 6;
    });

    if (value.isNotEmpty) {
      if (index < 5) {
        FocusScope.of(context).requestFocus(_focusNodes[index + 1]);
      } else {
        FocusScope.of(context).unfocus();
        if (_isComplete) {
          _verifyCode();
        }
      }
    }
  }

  void _onBackspace(int index) {
    if (_controllers[index].text.isEmpty && index > 0) {
      FocusScope.of(context).requestFocus(_focusNodes[index - 1]);
      _controllers[index - 1].clear();
      _onCodeChanged('', index - 1);
    }
  }

  Future<void> _verifyCode() async {
    if (_verificationCode.length != 6) {
      _showErrorMessage('Lütfen 6 haneli kodu tamamen girin');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Firebase Phone Auth ile kodu doğrula - GÜNCEL verification ID kullan
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _currentVerificationId, // widget yerine state kullan
        smsCode: _verificationCode,
      );

      // Credential'ı doğrula (sign in yapmadan)
      // Bu işlem sadece kodun doğru olup olmadığını kontrol eder
      await _auth.signInWithCredential(credential);

      // Doğrulama başarılı - oturumu kapat (şifre sıfırlama için giriş yapmıyoruz)
      await _auth.signOut();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        // Yeni şifre ekranına yönlendir
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder:
                (context, animation, secondaryAnimation) => NewPasswordScreen(
                  phoneNumber: widget.phoneNumber,
                  tcNumber: widget.tcNumber,
                ),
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
                  CurvedAnimation(parent: animation, curve: Curves.easeInOut),
                ),
                child: child,
              );
            },
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        String errorMessage = 'Doğrulama başarısız';

        switch (e.code) {
          case 'invalid-verification-code':
            errorMessage = 'Geçersiz doğrulama kodu. Lütfen tekrar deneyin.';
            break;
          case 'session-expired':
            errorMessage = 'Oturum süresi doldu. Lütfen yeniden kod gönderin.';
            break;
          case 'too-many-requests':
            errorMessage =
                'Çok fazla deneme. Lütfen daha sonra tekrar deneyin.';
            break;
          default:
            errorMessage = 'Doğrulama başarısız: ${e.message}';
        }

        _showErrorMessage(errorMessage);
        _clearCode();
        _shakeAnimation();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorMessage('Beklenmeyen hata: $e');
        _clearCode();
      }
    }
  }

  void _shakeAnimation() {
    _animationController.reset();
    _animationController.forward();
  }

  void _clearCode() {
    for (var controller in _controllers) {
      controller.clear();
    }
    setState(() {
      _verificationCode = '';
      _isComplete = false;
    });
    FocusScope.of(context).requestFocus(_focusNodes[0]);
  }

  Future<void> _resendCode() async {
    setState(() {
      _isLoading = true;
      _canResend = false;
      _secondsRemaining = 60;
    });

    try {
      String? newVerificationId; // Yeni ID'yi saklamak için

      // Yeni doğrulama kodu gönder
      await _auth.verifyPhoneNumber(
        phoneNumber: widget.phoneNumber.replaceAll(' ', ''),
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) {},
        verificationFailed: (FirebaseAuthException e) {
          throw Exception('SMS gönderilemedi: ${e.message}');
        },
        codeSent: (String verificationId, int? resendToken) {
          // YENİ VERIFICATION ID'Yİ KAYDET
          newVerificationId = verificationId;

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Yeni kod gönderildi: ${_maskPhoneNumber(widget.phoneNumber)}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
                backgroundColor: Colors.blue.shade600,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.all(16),
              ),
            );
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );

      if (mounted) {
        setState(() {
          // YENİ VERIFICATION ID'Yİ STATE'E KAYDET
          if (newVerificationId != null) {
            _currentVerificationId = newVerificationId!;
          }
          _isLoading = false;
        });
        _clearCode(); // Eski kodu temizle
        _startTimer(); // Timer'ı yeniden başlat
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _canResend = true; // Hata olursa tekrar gönderme seçeneğini aç
          _secondsRemaining = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  String _maskPhoneNumber(String phoneNumber) {
    // Boşlukları ve özel karakterleri temizle
    String cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');

    if (cleanNumber.length <= 6) {
      return phoneNumber; // Çok kısa numaralar için maskeleme yapma
    }

    // İlk 4 karakter (ülke kodu dahil) ve son 2 karakteri göster
    String start = cleanNumber.substring(0, 4);
    String end = cleanNumber.substring(cleanNumber.length - 2);
    int maskedLength = cleanNumber.length - 6;

    String masked = start + ('*' * maskedLength) + end;

    return masked;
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

  String get _timerText {
    int minutes = _secondsRemaining ~/ 60;
    int seconds = _secondsRemaining % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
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
                        Icons.sms_rounded,
                        size: 40,
                        color: Colors.blue.shade600,
                      ),
                    ),

                    const SizedBox(height: 24),

                    Text(
                      'Kodu Girin',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade800,
                      ),
                    ),

                    const SizedBox(height: 16),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey.shade600,
                            height: 1.5,
                          ),
                          children: [
                            const TextSpan(text: '6 haneli doğrulama kodu '),
                            TextSpan(
                              text: _maskPhoneNumber(widget.phoneNumber),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.blue.shade700,
                              ),
                            ),
                            const TextSpan(text: ' numarasına gönderildi.'),
                          ],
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(6, (index) {
                        return Container(
                          width: 45,
                          height: 55,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color:
                                  _controllers[index].text.isNotEmpty
                                      ? Colors.blue.shade600
                                      : Colors.grey.shade300,
                              width:
                                  _controllers[index].text.isNotEmpty ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            color:
                                _controllers[index].text.isNotEmpty
                                    ? Colors.blue.shade50
                                    : Colors.grey.shade50,
                          ),
                          child: TextField(
                            controller: _controllers[index],
                            focusNode: _focusNodes[index],
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            maxLength: 1,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade800,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              counterText: '',
                              contentPadding: EdgeInsets.zero,
                            ),
                            onChanged: (value) => _onCodeChanged(value, index),
                            onTap: () {
                              _controllers[index].selection = TextSelection(
                                baseOffset: 0,
                                extentOffset: _controllers[index].text.length,
                              );
                            },
                            onSubmitted: (value) {
                              if (_isComplete) {
                                _verifyCode();
                              }
                            },
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 32),

                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed:
                            (_isComplete && !_isLoading) ? _verifyCode : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _isComplete
                                  ? Colors.blue.shade600
                                  : Colors.grey.shade400,
                          foregroundColor: Colors.white,
                          elevation: _isComplete ? 4 : 0,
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
                                  children: const [
                                    Icon(Icons.verified_rounded, size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'Kodu Doğrula',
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

                    if (_verificationCode.isNotEmpty)
                      TextButton(
                        onPressed: _clearCode,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.clear_rounded,
                              size: 18,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Kodu Temizle',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 16),

                    // Gelişmiş Geri Sayım Widget'ı
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors:
                              !_canResend
                                  ? [Colors.blue.shade50, Colors.blue.shade100]
                                  : [
                                    Colors.green.shade50,
                                    Colors.green.shade100,
                                  ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color:
                              !_canResend
                                  ? Colors.blue.shade200
                                  : Colors.green.shade200,
                          width: 2,
                        ),
                      ),
                      child:
                          !_canResend
                              ? Column(
                                children: [
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        width: 70,
                                        height: 70,
                                        child: CircularProgressIndicator(
                                          value: _secondsRemaining / 60,
                                          backgroundColor: Colors.white,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.blue.shade600,
                                              ),
                                          strokeWidth: 6,
                                        ),
                                      ),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.timer_rounded,
                                            color: Colors.blue.shade600,
                                            size: 20,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            _timerText,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.blue.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Kod ${60 - _secondsRemaining} saniye önce gönderildi',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Yeni kod için lütfen bekleyin',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade500,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              )
                              : Column(
                                children: [
                                  Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade600,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check_circle_outline,
                                      color: Colors.white,
                                      size: 32,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Kod tekrar gönderilebilir!',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: ElevatedButton.icon(
                                      onPressed:
                                          _isLoading ? null : _resendCode,
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        size: 20,
                                        color: Colors.white,
                                      ),
                                      label: const Text(
                                        'Kodu Tekrar Gönder',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green.shade600,
                                        foregroundColor: Colors.white,
                                        elevation: 2,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                    ),

                    const SizedBox(height: 24),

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

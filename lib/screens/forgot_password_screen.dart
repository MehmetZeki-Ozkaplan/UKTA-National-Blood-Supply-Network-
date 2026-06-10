import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';
import 'verification_code_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({Key? key}) : super(key: key);

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _tcController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isLoading = false;
  bool _codeSent = false;
  String? _tcError;
  String? _phoneNumber;
  String? _verificationId;

  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startAnimations();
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

  @override
  void dispose() {
    _tcController.dispose();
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

  // 🔥 YENİ: Güvenlik logu kaydetme fonksiyonu
  Future<void> _logSecurityEvent(
    String action,
    String userId,
    Map<String, dynamic> details,
  ) async {
    try {
      await _firestore.collection('system_logs').add({
        'eventType': 'security_event',
        'severity': 'info',
        'userId': userId,
        'userType': 'user',
        'userEmail': '',
        'action': action,
        'entityType': 'user',
        'entityId': userId,
        'details': {
          ...details,
          'ipAddress': '',
          'userAgent': '',
          'platform': 'mobile',
        },
        'timestamp': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 90)),
        ),
      });
      print('✅ Güvenlik log kaydı oluşturuldu: $action');
    } catch (e) {
      print('⚠️ Güvenlik log kaydı oluşturulamadı: $e');
    }
  }

  // 🔥 YENİ: Bildirim oluşturma fonksiyonu
  Future<void> _createPasswordResetNotification(
    String userId,
    String userName,
  ) async {
    try {
      await _firestore.collection('notifications').add({
        'recipientUid': userId,
        'recipientType': 'user',
        'type': 'system',
        'title': 'Şifre Sıfırlama Talebi',
        'body':
            'Hesabınız için şifre sıfırlama işlemi başlatıldı. Eğer bu işlemi siz yapmadıysanız, lütfen hesabınızın güvenliğini kontrol edin.',
        'priority': 'high',
        'actionType': 'none',
        'actionData': {},
        'isRead': false,
        'readAt': null,
        'isDelivered': false,
        'deliveredAt': null,
        'relatedEntityType': 'user',
        'relatedEntityId': userId,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 30)),
        ),
        'pushSent': false,
        'pushSentAt': null,
        'fcmMessageId': '',
      });
      print('✅ Şifre sıfırlama bildirimi oluşturuldu');
    } catch (e) {
      print('⚠️ Bildirim oluşturulamadı: $e');
    }
  }

  Future<void> _sendVerificationCode() async {
    setState(() {
      _tcError = _validateTC(_tcController.text);
    });

    if (_tcError != null) {
      return;
    }

    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        String tcNumber = _tcController.text.trim();

        print('📥 TC ile kullanıcı aranıyor: $tcNumber');

        // 🔥 YENİ: users koleksiyonundan TC ile kullanıcıyı bul
        QuerySnapshot userQuery =
            await _firestore
                .collection('users')
                .where('tcNumber', isEqualTo: tcNumber)
                .limit(1)
                .get();

        if (userQuery.docs.isEmpty) {
          throw Exception(
            'Bu TC kimlik numarası ile kayıtlı kullanıcı bulunamadı.',
          );
        }

        DocumentSnapshot userDoc = userQuery.docs.first;
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        String userId = userDoc.id;
        String userName = userData['name'] ?? '';
        String phone = userData['phone'] ?? '';

        print('✅ Kullanıcı bulundu: $userName ($userId)');

        if (phone.isEmpty) {
          throw Exception('Kayıtlı telefon numarası bulunamadı.');
        }

        // Telefon numarasını temizle ve formatla (+90XXXXXXXXXX)
        String cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
        if (cleanPhone.startsWith('0')) {
          cleanPhone = cleanPhone.substring(1);
        }
        if (!cleanPhone.startsWith('90')) {
          cleanPhone = '90$cleanPhone';
        }
        String formattedPhone = '+$cleanPhone';

        setState(() {
          _phoneNumber = formattedPhone;
        });

        print('📱 Telefon numarasına SMS gönderiliyor: $formattedPhone');

        // 🔥 YENİ: Güvenlik log kaydı oluştur
        await _logSecurityEvent('password_reset_initiated', userId, {
          'tcNumber': tcNumber,
          'phoneNumber': formattedPhone,
          'previousValue': null,
          'newValue': {'resetRequested': true},
        });

        // 🔥 YENİ: Bildirim oluştur
        await _createPasswordResetNotification(userId, userName);

        // Firebase Phone Auth ile SMS gönder
        await _auth.verifyPhoneNumber(
          phoneNumber: formattedPhone,
          timeout: const Duration(seconds: 60),
          verificationCompleted: (PhoneAuthCredential credential) async {
            print('✅ Otomatik doğrulama tamamlandı');
          },
          verificationFailed: (FirebaseAuthException e) {
            print('❌ SMS gönderme başarısız: ${e.code} - ${e.message}');

            String errorMessage = 'SMS gönderilemedi';

            switch (e.code) {
              case 'invalid-phone-number':
                errorMessage =
                    'Geçersiz telefon numarası formatı: $formattedPhone';
                break;
              case 'too-many-requests':
                errorMessage =
                    'Çok fazla deneme yapıldı. Lütfen daha sonra tekrar deneyin.';
                break;
              case 'network-request-failed':
                errorMessage = 'İnternet bağlantınızı kontrol edin';
                break;
              case 'quota-exceeded':
                errorMessage =
                    'SMS kotası aşıldı. Lütfen Firebase Console\'dan kontrol edin.';
                break;
              default:
                errorMessage = 'SMS gönderilemedi (${e.code}): ${e.message}';
            }

            throw Exception(errorMessage);
          },
          codeSent: (String verificationId, int? resendToken) {
            print(
              '✅ SMS başarıyla gönderildi. Verification ID: $verificationId',
            );

            setState(() {
              _verificationId = verificationId;
              _codeSent = true;
            });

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
                          'Doğrulama kodu ${_formatPhoneForDisplay(formattedPhone)} numarasına gönderildi!',
                          style: const TextStyle(fontSize: 14),
                        ),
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

              print('🔄 Verification sayfasına yönlendiriliyor...');

              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder:
                      (context, animation, secondaryAnimation) =>
                          VerificationCodeScreen(
                            phoneNumber: _formatPhoneForDisplay(formattedPhone),
                            verificationId: verificationId,
                            tcNumber: tcNumber,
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
              );
            }
          },
          codeAutoRetrievalTimeout: (String verificationId) {
            print('⏱️ Auto-retrieval timeout: $verificationId');
            setState(() {
              _verificationId = verificationId;
            });
          },
        );

        print('⏳ verifyPhoneNumber işlemi tamamlandı, callback bekleniyor...');
      } catch (e) {
        print('❌ Hata: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      e.toString().replaceAll('Exception: ', ''),
                      style: const TextStyle(fontSize: 14),
                    ),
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
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  String _formatPhoneForDisplay(String phone) {
    if (phone.length >= 13) {
      return '${phone.substring(0, 3)} ${phone.substring(3, 6)} ${phone.substring(6, 9)} ${phone.substring(9, 11)} ${phone.substring(11)}';
    }
    return phone;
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
          height: 48,
          fit: BoxFit.contain,
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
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
                          color: Colors.red.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.lock_reset_rounded,
                          size: 40,
                          color: Colors.red.shade600,
                        ),
                      ),

                      const SizedBox(height: 24),

                      Text(
                        'Şifrenizi Sıfırlayın',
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
                          _codeSent
                              ? 'Kod gönderildi! Lütfen telefonunuzu kontrol edin.'
                              : 'TC kimlik numaranızı girin, kayıtlı telefon numaranıza şifre sıfırlama kodu göndereceğiz.',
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
                        decoration: InputDecoration(
                          labelText: 'TC Kimlik Numarası',
                          hintText: 'TC kimlik numaranızı girin',
                          prefixIcon: Icon(
                            Icons.credit_card,
                            color:
                                _tcError == null
                                    ? Colors.red.shade600
                                    : Colors.red.shade700,
                          ),
                          errorText: _tcError,
                          errorMaxLines: 2,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color:
                                  _tcError == null
                                      ? Colors.grey.shade300
                                      : Colors.red.shade400,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color:
                                  _tcError == null
                                      ? Colors.red.shade600
                                      : Colors.red.shade700,
                              width: 2,
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Colors.red.shade700,
                              width: 1,
                            ),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Colors.red.shade700,
                              width: 2,
                            ),
                          ),
                          filled: true,
                          fillColor:
                              _tcError == null
                                  ? Colors.grey.shade50
                                  : Colors.red.shade50,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 18,
                          ),
                        ),
                        validator: _validateTC,
                      ),

                      const SizedBox(height: 32),

                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _sendVerificationCode,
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
                                  : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.send_rounded, size: 20),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'Doğrulama Kodu Gönder',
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

                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacement(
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

                const SizedBox(height: 60),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

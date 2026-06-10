import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class CameraCaptureWidget extends StatefulWidget {
  final String title;
  final String instruction;
  final IconData icon;
  final Function(File) onImageCaptured;
  final String captureType; // 'conjunctiva', 'lip', 'nail'

  const CameraCaptureWidget({
    super.key,
    required this.title,
    required this.instruction,
    required this.icon,
    required this.onImageCaptured,
    required this.captureType,
  });

  @override
  State<CameraCaptureWidget> createState() => _CameraCaptureWidgetState();
}

class _CameraCaptureWidgetState extends State<CameraCaptureWidget>
    with TickerProviderStateMixin {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  File? _capturedImage;
  bool _isInitializing = true;
  String? _errorMessage;

  // Animasyon kontrolleri
  late AnimationController _pulseController;
  late AnimationController _slideController;
  late Animation<double> _pulseAnimation;
  late Animation<Offset> _slideAnimation;

  // Rehberlik durumu
  bool _showGuidance = true;
  int _currentStep = 0;
  List<String> _guidanceSteps = [];

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _setupGuidanceSteps();
    _initializeCamera();
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.elasticOut),
    );

    _slideController.forward();
  }

  void _setupGuidanceSteps() {
    switch (widget.captureType) {
      case 'conjunctiva':
        _guidanceSteps = [
          'Yeterli ışığa sahip bir yerde durun',
          'Telefonunuzu yüzünüze doğru tutun',
          'Alt göz kapağınızı parmağınızla hafifçe aşağı çekin',
          'Kameraya doğru bakın ve çekim yapın',
        ];
        break;
      case 'lip':
        _guidanceSteps = [
          'Yeterli ışığa sahip bir yerde durun',
          'Dudaklarınızı hafifçe aralayın',
          'Alt dudağınızı hafifçe aşağı çekin',
          'Kameraya yaklaştırın ve çekim yapın',
        ];
        break;
      case 'nail':
        _guidanceSteps = [
          'Elinizi düz bir yüzeye koyun',
          'Tırnağınızı kameraya doğru tutun',
          'Tırnak yatağınız net görünecek şekilde konumlandırın',
          'Odağın net olduğundan emin olun',
        ];
        break;
      default:
        _guidanceSteps = ['Lütfen talimatları takip edin'];
    }
  }

  Future<void> _initializeCamera() async {
    try {
      setState(() {
        _isInitializing = true;
        _errorMessage = null;
      });

      _cameras = await availableCameras();

      if (_cameras == null || _cameras!.isEmpty) {
        setState(() {
          _errorMessage = 'Bu cihazda kamera bulunamadı';
          _isInitializing = false;
        });
        return;
      }

      CameraDescription selectedCamera = _cameras!.first;
      for (var camera in _cameras!) {
        if (camera.lensDirection == CameraLensDirection.front) {
          selectedCamera = camera;
          break;
        }
      }

      _controller = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _controller!.initialize();

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
          _isInitializing = false;
        });

        // Rehberliği 3 saniye sonra gizle
        Future.delayed(const Duration(seconds: 8), () {
          if (mounted && _showGuidance) {
            setState(() {
              _showGuidance = false;
            });
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Kamera hatası: ${e.toString()}';
          _isInitializing = false;
          _isCameraInitialized = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _pulseController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  void _nextGuidanceStep() {
    if (_currentStep < _guidanceSteps.length - 1) {
      setState(() {
        _currentStep++;
      });
    } else {
      setState(() {
        _showGuidance = false;
      });
    }
  }

  void _toggleGuidance() {
    setState(() {
      _showGuidance = !_showGuidance;
      if (_showGuidance) {
        _currentStep = 0;
        _slideController.reset();
        _slideController.forward();
      }
    });
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      _showError('Kamera hazır değil');
      return;
    }

    try {
      final directory = await getTemporaryDirectory();
      final fileName =
          'anemia_check_${widget.captureType}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final imagePath = path.join(directory.path, fileName);

      final XFile picture = await _controller!.takePicture();
      final File imageFile = File(picture.path);
      final File savedImage = await imageFile.copy(imagePath);

      if (await savedImage.exists()) {
        setState(() {
          _capturedImage = savedImage;
        });

        widget.onImageCaptured(savedImage);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text('Fotoğraf başarıyla çekildi'),
                ],
              ),
              backgroundColor: Colors.green.shade600,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        _showError('Fotoğraf kaydedilemedi');
      }
    } catch (e) {
      _showError('Fotoğraf çekme hatası: ${e.toString()}');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _retakePicture() {
    setState(() {
      _capturedImage = null;
    });
  }

  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2) return;

    try {
      setState(() {
        _isInitializing = true;
      });

      await _controller?.dispose();

      CameraDescription newCamera;
      if (_controller!.description.lensDirection == CameraLensDirection.back) {
        newCamera = _cameras!.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.front,
          orElse: () => _cameras!.first,
        );
      } else {
        newCamera = _cameras!.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back,
          orElse: () => _cameras!.first,
        );
      }

      _controller = CameraController(
        newCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _controller!.initialize();

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
          _isInitializing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Kamera değiştirme hatası: ${e.toString()}';
          _isInitializing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 800),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          // Başlık
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.red.shade600,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Icon(widget.icon, color: Colors.white, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _toggleGuidance,
                  icon: Icon(
                    _showGuidance ? Icons.visibility_off : Icons.help_outline,
                    color: Colors.white,
                  ),
                  tooltip: _showGuidance ? 'Rehberi Gizle' : 'Rehberi Göster',
                ),
                if (_cameras != null &&
                    _cameras!.length > 1 &&
                    _isCameraInitialized)
                  IconButton(
                    onPressed: _switchCamera,
                    icon: const Icon(
                      Icons.flip_camera_ios,
                      color: Colors.white,
                    ),
                    tooltip: 'Kamerayı Değiştir',
                  ),
              ],
            ),
          ),

          Flexible(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Rehberlik paneli
                  if (_showGuidance) _buildGuidancePanel(),

                  if (_showGuidance) const SizedBox(height: 16),

                  // Kamera veya yakalanan görüntü
                  Container(
                    height: 320,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        children: [
                          _buildCameraView(),
                          if (_isCameraInitialized && _capturedImage == null)
                            _buildCameraOverlay(),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Butonlar
                  _buildActionButtons(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuidancePanel() {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blue.shade200),
        ),
        child: Column(
          children: [
            Row(
              children: [
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Icon(
                        Icons.info_outline,
                        color: Colors.blue.shade700,
                        size: 20,
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Adım ${_currentStep + 1}/${_guidanceSteps.length}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _toggleGuidance,
                  icon: Icon(
                    Icons.close,
                    color: Colors.blue.shade700,
                    size: 20,
                  ),
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Progress indicator
            LinearProgressIndicator(
              value: (_currentStep + 1) / _guidanceSteps.length,
              backgroundColor: Colors.blue.shade100,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade600),
              minHeight: 4,
            ),

            const SizedBox(height: 12),

            // Mevcut adım
            Text(
              _guidanceSteps[_currentStep],
              style: TextStyle(
                fontSize: 14,
                color: Colors.blue.shade700,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 12),

            // Adım butonları
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_currentStep > 0)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _currentStep--;
                      });
                    },
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('Önceki'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.blue.shade600,
                    ),
                  )
                else
                  const SizedBox.shrink(),

                TextButton.icon(
                  onPressed: _nextGuidanceStep,
                  icon:
                      _currentStep < _guidanceSteps.length - 1
                          ? const Icon(Icons.arrow_forward, size: 16)
                          : const Icon(Icons.check, size: 16),
                  label: Text(
                    _currentStep < _guidanceSteps.length - 1
                        ? 'Sonraki'
                        : 'Tamam',
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.blue.shade600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraOverlay() {
    return Positioned.fill(
      child: CustomPaint(
        painter: CameraOverlayPainter(
          captureType: widget.captureType,
          animationValue: _pulseAnimation.value,
        ),
      ),
    );
  }

  Widget _buildCameraView() {
    if (_capturedImage != null) {
      return Stack(
        children: [
          Positioned.fill(
            child: Image.file(_capturedImage!, fit: BoxFit.cover),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.shade600,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'Çekildi',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (_errorMessage != null) {
      return Container(
        color: Colors.grey.shade100,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Colors.red.shade600, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _initializeCamera,
              icon: const Icon(Icons.refresh),
              label: const Text('Tekrar Dene'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    if (_isInitializing) {
      return Container(
        color: Colors.grey.shade100,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.red.shade600),
            ),
            const SizedBox(height: 16),
            Text(
              'Kamera başlatılıyor...',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              'İzin vermeniz gerekebilir',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
          ],
        ),
      );
    }

    if (_isCameraInitialized && _controller != null) {
      return Stack(
        children: [
          Positioned.fill(child: CameraPreview(_controller!)),
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _controller!.description.lensDirection ==
                        CameraLensDirection.front
                    ? 'Ön Kamera'
                    : 'Arka Kamera',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      color: Colors.grey.shade100,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.camera_alt, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            'Kamera kullanılamıyor',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    if (_capturedImage == null) {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value * 0.05 + 0.95,
                  child: ElevatedButton.icon(
                    onPressed:
                        (_isCameraInitialized && !_isInitializing)
                            ? _takePicture
                            : null,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Fotoğraf Çek'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade600,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
              label: const Text('İptal'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.grey.shade600,
                side: BorderSide(color: Colors.grey.shade400),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      );
    } else {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _retakePicture,
              icon: const Icon(Icons.refresh),
              label: const Text('Tekrar Çek'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade600,
                side: BorderSide(color: Colors.red.shade600),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.check),
              label: const Text('Tamam'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      );
    }
  }
}

// Kamera overlay painter - görsel rehberler için
class CameraOverlayPainter extends CustomPainter {
  final String captureType;
  final double animationValue;

  CameraOverlayPainter({
    required this.captureType,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white.withOpacity(0.8);

    final center = Offset(size.width / 2, size.height / 2);

    switch (captureType) {
      case 'conjunctiva':
        _drawEyeGuide(canvas, size, center, paint);
        break;
      case 'lip':
        _drawLipGuide(canvas, size, center, paint);
        break;
      case 'nail':
        _drawNailGuide(canvas, size, center, paint);
        break;
    }
  }

  void _drawEyeGuide(Canvas canvas, Size size, Offset center, Paint paint) {
    // Göz şekli rehberi
    final eyeRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: size.width * 0.6 * animationValue,
        height: size.height * 0.3 * animationValue,
      ),
      const Radius.circular(30),
    );

    canvas.drawRRect(eyeRect, paint);

    // Alt göz kapağı işaret çizgisi
    final arrowPaint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.yellow.withOpacity(0.9);

    final arrowPath =
        Path()
          ..moveTo(center.dx, center.dy + 40)
          ..lineTo(center.dx - 20, center.dy + 60)
          ..moveTo(center.dx, center.dy + 40)
          ..lineTo(center.dx + 20, center.dy + 60);

    canvas.drawPath(arrowPath, arrowPaint);
  }

  void _drawLipGuide(Canvas canvas, Size size, Offset center, Paint paint) {
    // Dudak şekli rehberi
    final lipPath =
        Path()
          ..moveTo(center.dx - size.width * 0.2 * animationValue, center.dy)
          ..quadraticBezierTo(
            center.dx - size.width * 0.1,
            center.dy - 20 * animationValue,
            center.dx,
            center.dy,
          )
          ..quadraticBezierTo(
            center.dx + size.width * 0.1,
            center.dy - 20 * animationValue,
            center.dx + size.width * 0.2 * animationValue,
            center.dy,
          )
          ..quadraticBezierTo(
            center.dx + size.width * 0.1,
            center.dy + 15 * animationValue,
            center.dx,
            center.dy + 5,
          )
          ..quadraticBezierTo(
            center.dx - size.width * 0.1,
            center.dy + 15 * animationValue,
            center.dx - size.width * 0.2 * animationValue,
            center.dy,
          );

    canvas.drawPath(lipPath, paint);
  }

  void _drawNailGuide(Canvas canvas, Size size, Offset center, Paint paint) {
    // Tırnak şekli rehberi
    final nailRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: size.width * 0.4 * animationValue,
        height: size.height * 0.6 * animationValue,
      ),
      const Radius.circular(15),
    );

    canvas.drawRRect(nailRect, paint);

    // Tırnak yatağı vurgusu
    final nailBedPaint =
        Paint()
          ..style = PaintingStyle.fill
          ..color = Colors.pink.withOpacity(0.2 * animationValue);

    final nailBedRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + 20),
      width: size.width * 0.3 * animationValue,
      height: size.height * 0.2 * animationValue,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(nailBedRect, const Radius.circular(10)),
      nailBedPaint,
    );
  }

  @override
  bool shouldRepaint(CameraOverlayPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.captureType != captureType;
  }
}

// Geliştirilmiş dialog fonksiyonu
Future<File?> showCameraCaptureDialog({
  required BuildContext context,
  required String title,
  required String instruction,
  required IconData icon,
  required String captureType, // 'conjunctiva', 'lip', 'nail'
}) async {
  File? capturedFile;

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder:
        (context) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: CameraCaptureWidget(
            title: title,
            instruction: instruction,
            icon: icon,
            captureType: captureType,
            onImageCaptured: (file) {
              capturedFile = file;
            },
          ),
        ),
  );

  return capturedFile;
}

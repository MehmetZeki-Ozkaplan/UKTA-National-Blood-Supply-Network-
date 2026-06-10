import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({Key? key}) : super(key: key);

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  // Gizlilik ayarları
  bool _showProfileToPublic = false;
  bool _showPersonalInfo = true;
  bool _showContactInfo = false;
  bool _showHealthInfo = true;
  bool _showDonationHistory = true;
  bool _showLocation = false;
  bool _allowSearchByPhone = false;
  bool _allowSearchByEmail = false;
  
  // Bildirim ayarları
  bool _notifyEmergency = true;
  bool _notifyDonationReminder = true;
  bool _notifyAchievements = true;
  bool _notifyNews = false;
  bool _notifyEvents = true;
  
  // Veri paylaşım ayarları
  bool _shareDataForResearch = false;
  bool _shareDataForStatistics = true;
  bool _allowAnalytics = true;
  
  // İki faktörlü kimlik doğrulama
  bool _twoFactorEnabled = false;
  
  bool _hasChanges = false;

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: _buildAppBar(),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildPrivacySection(),
              const SizedBox(height: 16),
              _buildNotificationSection(),
              const SizedBox(height: 16),
              _buildDataSharingSection(),
              const SizedBox(height: 16),
              _buildSecuritySection(),
              const SizedBox(height: 16),
              _buildAccountSection(),
              const SizedBox(height: 32),
            ],
          ),
        ),
        bottomNavigationBar: _hasChanges ? _buildBottomBar() : null,
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.red.shade600,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => _onWillPop().then((value) {
          if (value) Navigator.pop(context);
        }),
      ),
      title: const Text(
        'Gizlilik ve Güvenlik',
        style: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: [
        if (_hasChanges)
          TextButton(
            onPressed: _saveSettings,
            child: const Text(
              'Kaydet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPrivacySection() {
    return _buildSection(
      'Gizlilik Ayarları',
      Icons.privacy_tip,
      Colors.blue,
      [
        _buildSettingItem(
          'Profili Herkese Aç',
          'Profiliniz herkese görünür olur',
          _showProfileToPublic,
          (value) => setState(() {
            _showProfileToPublic = value;
            _onSettingChanged();
          }),
          showWarning: _showProfileToPublic,
        ),
        _buildDivider(),
        _buildSettingItem(
          'Kişisel Bilgileri Göster',
          'Adınız, doğum tarihiniz vb. bilgiler',
          _showPersonalInfo,
          (value) => setState(() {
            _showPersonalInfo = value;
            _onSettingChanged();
          }),
        ),
        _buildDivider(),
        _buildSettingItem(
          'İletişim Bilgilerini Göster',
          'Telefon numaranız ve e-posta adresiniz',
          _showContactInfo,
          (value) => setState(() {
            _showContactInfo = value;
            _onSettingChanged();
          }),
          showWarning: _showContactInfo,
        ),
        _buildDivider(),
        _buildSettingItem(
          'Sağlık Bilgilerini Göster',
          'Kan grubunuz, kilo, boy bilgileri',
          _showHealthInfo,
          (value) => setState(() {
            _showHealthInfo = value;
            _onSettingChanged();
          }),
        ),
        _buildDivider(),
        _buildSettingItem(
          'Bağış Geçmişini Göster',
          'Geçmiş bağışlarınızın listesi',
          _showDonationHistory,
          (value) => setState(() {
            _showDonationHistory = value;
            _onSettingChanged();
          }),
        ),
        _buildDivider(),
        _buildSettingItem(
          'Konum Bilgilerini Paylaş',
          'Anlık konum bilgileriniz',
          _showLocation,
          (value) => setState(() {
            _showLocation = value;
            _onSettingChanged();
          }),
          showWarning: _showLocation,
        ),
      ],
    );
  }

  Widget _buildNotificationSection() {
    return _buildSection(
      'Bildirim Ayarları',
      Icons.notifications,
      Colors.orange,
      [
        _buildSettingItem(
          'Acil Durum Bildirimleri',
          'Yakın çevrenizdeki acil kan ihtiyaçları',
          _notifyEmergency,
          (value) => setState(() {
            _notifyEmergency = value;
            _onSettingChanged();
          }),
        ),
        _buildDivider(),
        _buildSettingItem(
          'Bağış Hatırlatıcıları',
          'Sonraki bağış tarihi yaklaştığında',
          _notifyDonationReminder,
          (value) => setState(() {
            _notifyDonationReminder = value;
            _onSettingChanged();
          }),
        ),
        _buildDivider(),
        _buildSettingItem(
          'Başarı Bildirimleri',
          'Yeni rozetler ve başarılarınız',
          _notifyAchievements,
          (value) => setState(() {
            _notifyAchievements = value;
            _onSettingChanged();
          }),
        ),
        _buildDivider(),
        _buildSettingItem(
          'Haber ve Duyurular',
          'Kan bağışı ile ilgili haberler',
          _notifyNews,
          (value) => setState(() {
            _notifyNews = value;
            _onSettingChanged();
          }),
        ),
        _buildDivider(),
        _buildSettingItem(
          'Etkinlik Bildirimleri',
          'Kan bağışı kampanyaları ve etkinlikler',
          _notifyEvents,
          (value) => setState(() {
            _notifyEvents = value;
            _onSettingChanged();
          }),
        ),
      ],
    );
  }

  Widget _buildDataSharingSection() {
    return _buildSection(
      'Veri Paylaşımı',
      Icons.share,
      Colors.green,
      [
        _buildSettingItem(
          'Araştırma İçin Veri Paylaşımı',
          'Verileriniz bilimsel araştırmalarda kullanılabilir',
          _shareDataForResearch,
          (value) => setState(() {
            _shareDataForResearch = value;
            _onSettingChanged();
          }),
        ),
        _buildDivider(),
        _buildSettingItem(
          'İstatistik Verileri',
          'Anonim istatistik verileri paylaşımı',
          _shareDataForStatistics,
          (value) => setState(() {
            _shareDataForStatistics = value;
            _onSettingChanged();
          }),
        ),
        _buildDivider(),
        _buildSettingItem(
          'Uygulama Analitikleri',
          'Uygulama performansı ve kullanım analitikleri',
          _allowAnalytics,
          (value) => setState(() {
            _allowAnalytics = value;
            _onSettingChanged();
          }),
        ),
        if (_shareDataForResearch || _shareDataForStatistics) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.info, color: Colors.blue.shade600, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Paylaşılan veriler tamamen anonim olup kişisel bilgileriniz korunur.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blue.shade800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSecuritySection() {
    return _buildSection(
      'Güvenlik',
      Icons.security,
      Colors.red,
      [
        _buildSettingItem(
          'Telefon ile Arama',
          'Diğer kullanıcılar sizi telefon numaranızla bulabilir',
          _allowSearchByPhone,
          (value) => setState(() {
            _allowSearchByPhone = value;
            _onSettingChanged();
          }),
          showWarning: _allowSearchByPhone,
        ),
        _buildDivider(),
        _buildSettingItem(
          'E-posta ile Arama',
          'Diğer kullanıcılar sizi e-posta adresinizle bulabilir',
          _allowSearchByEmail,
          (value) => setState(() {
            _allowSearchByEmail = value;
            _onSettingChanged();
          }),
          showWarning: _allowSearchByEmail,
        ),
        _buildDivider(),
        _buildSecurityItem(
          'İki Faktörlü Kimlik Doğrulama',
          'Hesabınızı daha güvenli hale getirin',
          _twoFactorEnabled,
          () => _toggle2FA(),
        ),
        _buildDivider(),
        _buildActionItem(
          'Şifre Değiştir',
          'Hesap şifrenizi güncelleleyin',
          Icons.lock_outline,
          () => _changePassword(),
        ),
        _buildDivider(),
        _buildActionItem(
          'Oturum Geçmişi',
          'Hesabınıza giriş yapılan cihazları görün',
          Icons.devices,
          () => _showSessionHistory(),
        ),
      ],
    );
  }

  Widget _buildAccountSection() {
    return _buildSection(
      'Hesap Yönetimi',
      Icons.account_circle,
      Colors.grey,
      [
        _buildActionItem(
          'Veri İndirme',
          'Tüm verilerinizi indirin',
          Icons.download,
          () => _downloadData(),
        ),
        _buildDivider(),
        _buildActionItem(
          'Hesap Silme Talebi',
          'Hesabınızı kalıcı olarak silin',
          Icons.delete_forever,
          () => _requestAccountDeletion(),
          isDestructive: true,
        ),
      ],
    );
  }

  Widget _buildSection(
    String title,
    IconData icon,
    Color color,
    List<Widget> children,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 0,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 16),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade800,
                  ),
                ),
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSettingItem(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged, {
    bool showWarning = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: value,
                onChanged: onChanged,
                activeColor: Colors.red.shade600,
              ),
            ],
          ),
          if (showWarning && value) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber,
                    color: Colors.orange.shade600,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bu ayar gizliliğinizi etkileyebilir',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange.shade800,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSecurityItem(
    String title,
    String subtitle,
    bool isEnabled,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isEnabled ? Colors.green.shade50 : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isEnabled ? 'Aktif' : 'Pasif',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isEnabled ? Colors.green.shade700 : Colors.grey.shade600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: Colors.grey.shade400,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionItem(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isDestructive 
                      ? Colors.red.shade50 
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: isDestructive 
                      ? Colors.red.shade600 
                      : Colors.grey.shade600,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDestructive 
                            ? Colors.red.shade600 
                            : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Divider(
        height: 1,
        color: Colors.grey.shade200,
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 0,
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _resetSettings,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.grey.shade400),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'Sıfırla',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Kaydet',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onSettingChanged() {
    setState(() {
      _hasChanges = true;
    });
  }

  void _toggle2FA() {
    if (_twoFactorEnabled) {
      _disable2FA();
    } else {
      _enable2FA();
    }
  }

  void _enable2FA() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('İki Faktörlü Kimlik Doğrulama'),
        content: const Text(
          'İki faktörlü kimlik doğrulama özelliğini etkinleştirmek için telefon numaranızı doğrulamanız gerekir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _twoFactorEnabled = true;
                _onSettingChanged();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('İki faktörlü kimlik doğrulama etkinleştirildi'),
                  backgroundColor: Colors.green.shade600,
                ),
              );
            },
            child: const Text('Etkinleştir'),
          ),
        ],
      ),
    );
  }

  void _disable2FA() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('İki Faktörlü Doğrulamayı Kapat'),
        content: const Text(
          'İki faktörlü kimlik doğrulamayı kapatmak hesabınızın güvenliğini azaltacaktır. Devam etmek istediğinizden emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _twoFactorEnabled = false;
                _onSettingChanged();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('İki faktörlü kimlik doğrulama kapatıldı'),
                  backgroundColor: Colors.orange.shade600,
                ),
              );
            },
            child: Text(
              'Kapat',
              style: TextStyle(color: Colors.red.shade600),
            ),
          ),
        ],
      ),
    );
  }

  void _changePassword() {
    // Navigate to change password screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Şifre değiştirme sayfası açılıyor...'),
        backgroundColor: Colors.blue.shade600,
      ),
    );
  }

  void _showSessionHistory() {
    // Show session history
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Oturum geçmişi gösteriliyor...'),
        backgroundColor: Colors.blue.shade600,
      ),
    );
  }

  void _downloadData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Veri İndirme'),
        content: const Text(
          'Tüm kişisel verilerinizi içeren dosya e-posta adresinize gönderilecektir. İşlem 24 saat içerisinde tamamlanacaktır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Veri indirme talebi oluşturuldu'),
                  backgroundColor: Colors.green.shade600,
                ),
              );
            },
            child: const Text('Talep Et'),
          ),
        ],
      ),
    );
  }

  void _requestAccountDeletion() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Hesap Silme',
          style: TextStyle(color: Colors.red.shade600),
        ),
        content: const Text(
          'Bu işlem geri alınamaz! Hesabınız ve tüm verileriniz kalıcı olarak silinecektir. Devam etmek istediğinizden emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _confirmAccountDeletion();
            },
            child: Text(
              'Sil',
              style: TextStyle(color: Colors.red.shade600),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmAccountDeletion() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Son Onay',
          style: TextStyle(color: Colors.red.shade600),
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hesap silme işlemini onaylamak için şifrenizi girin:'),
            SizedBox(height: 16),
            TextField(
              obscureText: true,
              decoration: InputDecoration(
                hintText: 'Şifreniz',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Hesap silme talebi oluşturuldu. 7 gün içerisinde işlem tamamlanacak.'),
                  backgroundColor: Colors.red.shade600,
                ),
              );
            },
            child: Text(
              'Hesabı Sil',
              style: TextStyle(color: Colors.red.shade600),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Değişiklikler Kaydedilmedi'),
        content: const Text(
          'Yaptığınız değişiklikler kaydedilmemiş. Sayfadan çıkmak istediğinizden emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Kalmak İstiyorum',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Çık',
              style: TextStyle(color: Colors.red.shade600),
            ),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  void _saveSettings() {
    setState(() {
      _hasChanges = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Ayarlar başarıyla kaydedildi'),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  void _resetSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Ayarları Sıfırla'),
        content: const Text(
          'Tüm gizlilik ayarları varsayılan değerlerine dönecektir. Devam etmek istediğinizden emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _showProfileToPublic = false;
                _showPersonalInfo = true;
                _showContactInfo = false;
                _showHealthInfo = true;
                _showDonationHistory = true;
                _showLocation = false;
                _allowSearchByPhone = false;
                _allowSearchByEmail = false;
                _notifyEmergency = true;
                _notifyDonationReminder = true;
                _notifyAchievements = true;
                _notifyNews = false;
                _notifyEvents = true;
                _shareDataForResearch = false;
                _shareDataForStatistics = true;
                _allowAnalytics = true;
                _hasChanges = true;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Ayarlar varsayılan değerlere döndürüldü'),
                  backgroundColor: Colors.blue.shade600,
                ),
              );
            },
            child: const Text('Sıfırla'),
          ),
        ],
      ),
    );
  }
}
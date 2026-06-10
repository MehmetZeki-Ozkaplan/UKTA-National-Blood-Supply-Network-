import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DonationHistoryScreen extends StatefulWidget {
  const DonationHistoryScreen({Key? key}) : super(key: key);

  @override
  State<DonationHistoryScreen> createState() => _DonationHistoryScreenState();
}

class _DonationHistoryScreenState extends State<DonationHistoryScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;

  final List<DonationModel> _donationHistory = [
    DonationModel(
      id: '1',
      date: '23.12.2024',
      location: 'Türk Kızılayı - Kadıköy',
      bloodType: 'A+',
      amount: '450',
      status: DonationStatus.completed,
      certificate: 'KK2024-001234',
      recipient: 'Acil Durum',
      notes: 'Deprem bölgesi için acil kan ihtiyacı',
    ),
    DonationModel(
      id: '2',
      date: '15.09.2024',
      location: 'Özel Sağlık Hastanesi',
      bloodType: 'A+',
      amount: '450',
      status: DonationStatus.completed,
      certificate: 'OSH2024-005678',
      recipient: 'Operasyon Hastası',
      notes: 'Kalp ameliyatı öncesi kan ihtiyacı',
    ),
    DonationModel(
      id: '3',
      date: '03.06.2024',
      location: 'Türk Kızılayı - Merkez',
      bloodType: 'A+',
      amount: '450',
      status: DonationStatus.completed,
      certificate: 'TK2024-009876',
      recipient: 'Kan Stoku',
      notes: 'Rutin bağış',
    ),
  ];

  final List<UpcomingDonation> _upcomingDonations = [
    UpcomingDonation(
      id: 'up1',
      date: '08.03.2025',
      time: '10:00',
      location: 'Türk Kızılayı - Kadıköy',
      status: AppointmentStatus.scheduled,
      reminder: true,
    ),
  ];

  final List<AchievementModel> _achievements = [
    AchievementModel(
      title: '1. Bağış',
      date: '10.11.2023',
      icon: Icons.favorite,
      color: Colors.red,
      description: 'İlk kan bağışınızı tamamladınız!',
    ),
    AchievementModel(
      title: '5 Bağış',
      date: '23.12.2024',
      icon: Icons.volunteer_activism,
      color: Colors.orange,
      description: '5 kan bağışını başarıyla tamamladınız!',
    ),
    AchievementModel(
      title: 'Hayat Kurtarıcı',
      date: '23.12.2024',
      icon: Icons.local_hospital,
      color: Colors.green,
      description: '21 canı kurtarmanıza yardımcı oldunuz!',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildStatsHeader(),
          _buildTabBar(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildHistoryTab(),
                _buildUpcomingTab(),
                _buildAchievementsTab(),
              ],
            ),
          ),
        ],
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
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'Bağış Geçmişi',
        style: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.file_download, color: Colors.white),
          onPressed: _exportHistory,
          tooltip: 'Geçmişi Dışa Aktar',
        ),
      ],
    );
  }

  Widget _buildStatsHeader() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.red.shade600, Colors.red.shade700],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 24, right: 24, bottom: 24),
        child: Row(
          children: [
            Expanded(child: _buildStatItem('Toplam Bağış', '7', 'defa')),
            Container(
              width: 1,
              height: 40,
              color: Colors.white.withOpacity(0.3),
            ),
            Expanded(child: _buildStatItem('Toplam Kan', '3.15', 'litre')),
            Container(
              width: 1,
              height: 40,
              color: Colors.white.withOpacity(0.3),
            ),
            Expanded(child: _buildStatItem('Kurtarılan', '21', 'can')),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, String unit) {
    return Column(
      children: [
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextSpan(
                text: ' $unit',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        labelColor: Colors.red.shade600,
        unselectedLabelColor: Colors.grey.shade600,
        indicatorColor: Colors.red.shade600,
        indicatorWeight: 3,
        labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        tabs: const [
          Tab(text: 'Geçmiş'),
          Tab(text: 'Planlanan'),
          Tab(text: 'Başarılar'),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    return RefreshIndicator(
      onRefresh: _refreshHistory,
      color: Colors.red.shade600,
      child:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _donationHistory.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _donationHistory.length,
                itemBuilder: (context, index) {
                  final donation = _donationHistory[index];
                  return _buildDonationCard(donation, index);
                },
              ),
    );
  }

  Widget _buildUpcomingTab() {
    return _upcomingDonations.isEmpty
        ? _buildEmptyUpcomingState()
        : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _upcomingDonations.length + 1,
          itemBuilder: (context, index) {
            if (index == _upcomingDonations.length) {
              return _buildScheduleNewButton();
            }
            final donation = _upcomingDonations[index];
            return _buildUpcomingDonationCard(donation);
          },
        );
  }

  Widget _buildAchievementsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _achievements.length,
      itemBuilder: (context, index) {
        final achievement = _achievements[index];
        return _buildAchievementCard(achievement, index);
      },
    );
  }

  Widget _buildDonationCard(DonationModel donation, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showDonationDetails(donation),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.red.shade100, Colors.red.shade200],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.favorite,
                        color: Colors.red.shade600,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bağış #${_donationHistory.length - index}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            donation.date,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusChip(donation.status),
                  ],
                ),
                const SizedBox(height: 16),
                _buildInfoRow(Icons.location_on, 'Konum', donation.location),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.bloodtype,
                  'Kan Grubu',
                  '${donation.bloodType} - ${donation.amount}ml',
                ),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.person, 'Alıcı', donation.recipient),
                if (donation.notes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildInfoRow(Icons.note, 'Not', donation.notes),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            () => _downloadCertificate(donation.certificate),
                        icon: const Icon(Icons.file_download, size: 18),
                        label: const Text('Sertifika'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue.shade600,
                          side: BorderSide(color: Colors.blue.shade600),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _shareDetails(donation),
                        icon: const Icon(Icons.share, size: 18),
                        label: const Text('Paylaş'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.green.shade600,
                          side: BorderSide(color: Colors.green.shade600),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingDonationCard(UpcomingDonation donation) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.shade200, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.1),
            spreadRadius: 0,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.orange.shade100, Colors.orange.shade200],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.schedule,
                    color: Colors.orange.shade600,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Planlanan Bağış',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${donation.date} - ${donation.time}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: donation.reminder,
                  onChanged: (value) => _toggleReminder(donation.id, value),
                  activeColor: Colors.orange.shade600,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow(Icons.location_on, 'Konum', donation.location),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _editAppointment(donation),
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Düzenle'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _cancelAppointment(donation.id),
                    icon: const Icon(Icons.cancel, size: 18),
                    label: const Text('İptal Et'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade600,
                      side: BorderSide(color: Colors.red.shade600),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleNewButton() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      child: ElevatedButton.icon(
        onPressed: _scheduleNewDonation,
        icon: const Icon(Icons.add, size: 24),
        label: const Text('Yeni Bağış Planla'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red.shade600,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
      ),
    );
  }

  Widget _buildAchievementCard(AchievementModel achievement, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    achievement.color.withOpacity(0.1),
                    achievement.color.withOpacity(0.2),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(achievement.icon, color: achievement.color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    achievement.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    achievement.description,
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      achievement.date,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(DonationStatus status) {
    Color color;
    String text;

    switch (status) {
      case DonationStatus.completed:
        color = Colors.green;
        text = 'Tamamlandı';
        break;
      case DonationStatus.pending:
        color = Colors.orange;
        text = 'Beklemede';
        break;
      case DonationStatus.cancelled:
        color = Colors.red;
        text = 'İptal Edildi';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.grey.shade700,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 24),
          Text(
            'Henüz bağış geçmişi yok',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'İlk kan bağışınızı yaparak hayat kurtarın',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.favorite, size: 20),
            label: const Text('Bağış Yap'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyUpcomingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.schedule, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 24),
          Text(
            'Planlanan bağış yok',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Sonraki bağışınızı planlayın',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: _scheduleNewDonation,
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Bağış Planla'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Action Methods
  Future<void> _refreshHistory() async {
    setState(() {
      _isLoading = true;
    });

    await Future.delayed(const Duration(seconds: 2));

    setState(() {
      _isLoading = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Geçmiş güncellendi'),
          backgroundColor: Colors.green.shade600,
        ),
      );
    }
  }

  void _exportHistory() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Geçmiş dışa aktarılıyor...'),
        backgroundColor: Colors.blue.shade600,
      ),
    );
  }

  void _showDonationDetails(DonationModel donation) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Bağış Detayları',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 20),
                _buildDetailRow('Tarih', donation.date),
                _buildDetailRow('Konum', donation.location),
                _buildDetailRow('Kan Grubu', donation.bloodType),
                _buildDetailRow('Miktar', '${donation.amount}ml'),
                _buildDetailRow('Alıcı', donation.recipient),
                _buildDetailRow('Sertifika No', donation.certificate),
                if (donation.notes.isNotEmpty)
                  _buildDetailRow('Notlar', donation.notes),
              ],
            ),
          ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  void _downloadCertificate(String certificateId) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sertifika indiriliyor: $certificateId'),
        backgroundColor: Colors.blue.shade600,
      ),
    );
  }

  void _shareDetails(DonationModel donation) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Bağış detayları paylaşılıyor...'),
        backgroundColor: Colors.green.shade600,
      ),
    );
  }

  void _toggleReminder(String donationId, bool value) {
    setState(() {
      final donation = _upcomingDonations.firstWhere((d) => d.id == donationId);
      donation.reminder = value;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value ? 'Hatırlatıcı açıldı' : 'Hatırlatıcı kapatıldı'),
        backgroundColor: value ? Colors.green.shade600 : Colors.orange.shade600,
      ),
    );
  }

  void _editAppointment(UpcomingDonation donation) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Randevu düzenleme sayfası açılıyor...'),
        backgroundColor: Colors.blue.shade600,
      ),
    );
  }

  void _cancelAppointment(String donationId) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Randevuyu İptal Et'),
            content: const Text(
              'Bu randevuyu iptal etmek istediğinizden emin misiniz?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Hayır'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() {
                    _upcomingDonations.removeWhere((d) => d.id == donationId);
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Randevu iptal edildi'),
                      backgroundColor: Colors.red.shade600,
                    ),
                  );
                },
                child: Text(
                  'Evet, İptal Et',
                  style: TextStyle(color: Colors.red.shade600),
                ),
              ),
            ],
          ),
    );
  }

  void _scheduleNewDonation() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Yeni bağış planlama sayfası açılıyor...'),
        backgroundColor: Colors.blue.shade600,
      ),
    );
  }
}

// Model Classes
class DonationModel {
  final String id;
  final String date;
  final String location;
  final String bloodType;
  final String amount;
  final DonationStatus status;
  final String certificate;
  final String recipient;
  final String notes;

  DonationModel({
    required this.id,
    required this.date,
    required this.location,
    required this.bloodType,
    required this.amount,
    required this.status,
    required this.certificate,
    required this.recipient,
    required this.notes,
  });
}

class UpcomingDonation {
  final String id;
  final String date;
  final String time;
  final String location;
  final AppointmentStatus status;
  bool reminder;

  UpcomingDonation({
    required this.id,
    required this.date,
    required this.time,
    required this.location,
    required this.status,
    required this.reminder,
  });
}

class AchievementModel {
  final String title;
  final String date;
  final IconData icon;
  final Color color;
  final String description;

  AchievementModel({
    required this.title,
    required this.date,
    required this.icon,
    required this.color,
    required this.description,
  });
}

// Enum Classes
enum DonationStatus { completed, pending, cancelled }

enum AppointmentStatus { scheduled, confirmed, cancelled }

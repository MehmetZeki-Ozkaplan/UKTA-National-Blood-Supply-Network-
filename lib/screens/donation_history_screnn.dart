import 'package:flutter/material.dart';

class DonationHistoryScreen extends StatefulWidget {
  const DonationHistoryScreen({Key? key}) : super(key: key);

  @override
  State<DonationHistoryScreen> createState() => _DonationHistoryScreenState();
}

class _DonationHistoryScreenState extends State<DonationHistoryScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  
  final List<Map<String, dynamic>> donationHistory = [
    {
      'date': '23.12.2024',
      'location': 'Kızılay Kan Merkezi - Ankara',
      'bloodType': 'A+',
      'amount': '450 ml',
      'status': 'Tamamlandı',
      'donor': 'Ahmet Yılmaz',
      'xpGained': 100,
    },
    {
      'date': '15.09.2024',
      'location': 'Hacettepe Üniversitesi Hastanesi',
      'bloodType': 'A+',
      'amount': '450 ml',
      'status': 'Tamamlandı',
      'donor': 'Fatma Demir',
      'xpGained': 100,
    },
    {
      'date': '08.06.2024',
      'location': 'Ankara Şehir Hastanesi',
      'bloodType': 'A+',
      'amount': '400 ml',
      'status': 'Tamamlandı',
      'donor': 'Mehmet Kaya',
      'xpGained': 90,
    },
    {
      'date': '20.03.2024',
      'location': 'Kızılay Kan Merkezi - Ankara',
      'bloodType': 'A+',
      'amount': '450 ml',
      'status': 'Tamamlandı',
      'donor': 'Ayşe Öztürk',
      'xpGained': 100,
    },
    {
      'date': '12.12.2023',
      'location': 'Gazi Üniversitesi Hastanesi',
      'bloodType': 'A+',
      'amount': '450 ml',
      'status': 'Tamamlandı',
      'donor': 'Ali Vural',
      'xpGained': 100,
    },
    {
      'date': '25.08.2023',
      'location': 'Kızılay Kan Merkezi - Ankara',
      'bloodType': 'A+',
      'amount': '450 ml',
      'status': 'Tamamlandı',
      'donor': 'Zeynep Aktaş',
      'xpGained': 100,
    },
    {
      'date': '10.05.2023',
      'location': 'Ankara Numune Hastanesi',
      'bloodType': 'A+',
      'amount': '450 ml',
      'status': 'Tamamlandı',
      'donor': 'Murat Şen',
      'xpGained': 100,
    },
  ];

  final List<Map<String, dynamic>> upcomingAppointments = [
    {
      'date': '08.03.2025',
      'time': '14:30',
      'location': 'Kızılay Kan Merkezi - Ankara',
      'status': 'Onaylandı',
      'bloodType': 'A+',
      'reminder': true,
    },
    {
      'date': '15.06.2025',
      'time': '10:00',
      'location': 'Hacettepe Üniversitesi Hastanesi',
      'status': 'Beklemede',
      'bloodType': 'A+',
      'reminder': false,
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
      appBar: AppBar(
        backgroundColor: Colors.red.shade600,
        elevation: 0,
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
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          tabs: const [
            Tab(
              text: 'Geçmiş Bağışlar',
              icon: Icon(Icons.history),
            ),
            Tab(
              text: 'Gelecek Randevular',
              icon: Icon(Icons.schedule),
            ),
          ],
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
        ),
      ),
      body: Column(
        children: [
          // İstatistik kartları
          _buildStatsSection(),
          
          // Tab içeriği
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildHistoryTab(),
                _buildAppointmentsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'Toplam Bağış',
              '7',
              Icons.favorite,
              Colors.red.shade600,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildStatCard(
              'Toplam XP',
              '690',
              Icons.star,
              Colors.amber.shade600,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildStatCard(
              'Kurtarılan Can',
              '21',
              Icons.people,
              Colors.green.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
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
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: donationHistory.length,
      itemBuilder: (context, index) {
        final donation = donationHistory[index];
        return _buildDonationCard(donation);
      },
    );
  }

  Widget _buildAppointmentsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: upcomingAppointments.length,
      itemBuilder: (context, index) {
        final appointment = upcomingAppointments[index];
        return _buildAppointmentCard(appointment);
      },
    );
  }

  Widget _buildDonationCard(Map<String, dynamic> donation) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Text(
                  donation['status'],
                  style: TextStyle(
                    color: Colors.green.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star, color: Colors.amber.shade600, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      '+${donation['xpGained']} XP',
                      style: TextStyle(
                        color: Colors.amber.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade200),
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
                      donation['date'],
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      donation['location'],
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _buildDetailRow('Kan Grubu', donation['bloodType']),
                const SizedBox(height: 8),
                _buildDetailRow('Miktar', donation['amount']),
                const SizedBox(height: 8),
                _buildDetailRow('Alıcı', donation['donor']),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildActionButton(
                'Sertifika İndir',
                Icons.download,
                Colors.blue.shade600,
                () => _downloadCertificate(donation),
              ),
              _buildActionButton(
                'Detaylar',
                Icons.info_outline,
                Colors.grey.shade600,
                () => _showDonationDetails(donation),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentCard(Map<String, dynamic> appointment) {
    final isConfirmed = appointment['status'] == 'Onaylandı';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isConfirmed ? Colors.green.shade200 : Colors.orange.shade200,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isConfirmed ? Colors.green.shade50 : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isConfirmed ? Colors.green.shade200 : Colors.orange.shade200,
                  ),
                ),
                child: Text(
                  appointment['status'],
                  style: TextStyle(
                    color: isConfirmed ? Colors.green.shade700 : Colors.orange.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (appointment['reminder'])
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.notifications_active,
                    color: Colors.blue.shade600,
                    size: 16,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Icon(
                  Icons.schedule,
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
                      '${appointment['date']} - ${appointment['time']}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      appointment['location'],
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: _buildDetailRow('Kan Grubu', appointment['bloodType']),
          ),
          
          const SizedBox(height: 16),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildActionButton(
                'İptal Et',
                Icons.cancel,
                Colors.red.shade600,
                () => _cancelAppointment(appointment),
              ),
              _buildActionButton(
                'Düzenle',
                Icons.edit,
                Colors.blue.shade600,
                () => _editAppointment(appointment),
              ),
              _buildActionButton(
                'Hatırlat',
                Icons.notifications,
                Colors.orange.shade600,
                () => _toggleReminder(appointment),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String text,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 16),
          label: Text(
            text,
            style: const TextStyle(fontSize: 12),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: color.withOpacity(0.1),
            foregroundColor: color,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8),
          ),
        ),
      ),
    );
  }

  void _downloadCertificate(Map<String, dynamic> donation) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${donation['date']} tarihli bağış sertifikası indiriliyor...'),
        backgroundColor: Colors.blue.shade600,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showDonationDetails(Map<String, dynamic> donation) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text('Bağış Detayları'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Tarih', donation['date']),
              const Divider(height: 20),
              _buildDetailRow('Lokasyon', donation['location']),
              const Divider(height: 20),
              _buildDetailRow('Kan Grubu', donation['bloodType']),
              const Divider(height: 20),
              _buildDetailRow('Miktar', donation['amount']),
              const Divider(height: 20),
              _buildDetailRow('Alıcı', donation['donor']),
              const Divider(height: 20),
              _buildDetailRow('Kazanılan XP', '${donation['xpGained']} XP'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Tamam',
                style: TextStyle(color: Colors.red.shade600),
              ),
            ),
          ],
        );
      },
    );
  }

  void _cancelAppointment(Map<String, dynamic> appointment) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Randevu İptali'),
          content: Text('${appointment['date']} tarihli randevunuzu iptal etmek istediğinizden emin misiniz?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Randevu başarıyla iptal edildi'),
                    backgroundColor: Colors.red.shade600,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: Text(
                'İptal Et',
                style: TextStyle(color: Colors.red.shade600),
              ),
            ),
          ],
        );
      },
    );
  }

  void _editAppointment(Map<String, dynamic> appointment) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Randevu düzenleme sayfasına yönlendiriliyor...'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleReminder(Map<String, dynamic> appointment) {
    setState(() {
      appointment['reminder'] = !appointment['reminder'];
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          appointment['reminder'] 
            ? 'Hatırlatma etkinleştirildi' 
            : 'Hatırlatma kapatıldı'
        ),
        backgroundColor: Colors.orange.shade600,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
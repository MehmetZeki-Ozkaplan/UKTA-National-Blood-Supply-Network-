import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({Key? key}) : super(key: key);

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen>
    with TickerProviderStateMixin {
  DateTime _selectedDate = DateTime.now();
  DateTime _focusedDay = DateTime.now();

  late AnimationController _animationController;
  late AnimationController _slideController;
  late AnimationController _bounceController;
  late AnimationController _pulseController;

  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _bounceAnimation;
  late Animation<double> _pulseAnimation;

  Map<DateTime, List<BloodDonationEvent>> _events = {};
  bool _isLoading = false;

  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _startAnimations();
    _loadEventsFromFirestore();
  }

  void _initAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutBack),
    );

    _bounceAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.elasticOut),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  void _startAnimations() {
    _animationController.forward();
    Future.delayed(const Duration(milliseconds: 300), () {
      _slideController.forward();
    });
    Future.delayed(const Duration(milliseconds: 600), () {
      _bounceController.forward();
    });
    _pulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _slideController.dispose();
    _bounceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // 🔥 YENİ SCHEMA: Firebase'den etkinlikleri yükle
  Future<void> _loadEventsFromFirestore() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        print('❌ Kullanıcı oturum açmamış');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      print('📥 Etkinlikler yükleniyor...');

      Map<DateTime, List<BloodDonationEvent>> loadedEvents = {};

      // 🔥 YENİ: appointments koleksiyonundan randevuları al
      final QuerySnapshot appointmentsSnapshot =
          await _firestore
              .collection('appointments')
              .where('donorUid', isEqualTo: currentUser.uid)
              .orderBy('appointmentDate', descending: false)
              .get();

      print('📋 ${appointmentsSnapshot.docs.length} randevu bulundu');

      for (QueryDocumentSnapshot doc in appointmentsSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;

        // Status kontrolü
        String status = data['status'] ?? 'scheduled';

        final event = BloodDonationEvent(
          id: doc.id,
          title:
              data['appointmentType'] == 'donation'
                  ? 'Kan Bağışı Randevusu'
                  : data['appointmentType'] == 'screening'
                  ? 'Sağlık Taraması'
                  : 'Takip Randevusu',
          date: (data['appointmentDate'] as Timestamp).toDate(),
          type: _getEventTypeFromStatus(status),
          hospitalName: data['hospitalName'] ?? '',
          bloodType: data['donorBloodGroup'] ?? '',
          notes: data['donorNotes'] ?? '',
          status: status,
          appointmentTime: data['appointmentTime'] ?? '',
          confirmationCode: data['confirmationCode'] ?? '',
          donationId: data['donationId'],
        );

        final dateKey = DateTime(
          event.date.year,
          event.date.month,
          event.date.day,
        );

        if (loadedEvents[dateKey] == null) {
          loadedEvents[dateKey] = [];
        }
        loadedEvents[dateKey]!.add(event);
      }

      // 🔥 YENİ: donations koleksiyonundan tamamlanmış bağışları al
      final QuerySnapshot donationsSnapshot =
          await _firestore
              .collection('donations')
              .where('donorUid', isEqualTo: currentUser.uid)
              .where('status', isEqualTo: 'completed')
              .orderBy('donationDate', descending: false)
              .get();

      print('💉 ${donationsSnapshot.docs.length} tamamlanmış bağış bulundu');

      for (QueryDocumentSnapshot doc in donationsSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;

        final event = BloodDonationEvent(
          id: doc.id,
          title: 'Kan Bağışı Yapıldı',
          date: (data['donationDate'] as Timestamp).toDate(),
          type: EventType.completed,
          hospitalName: data['hospitalName'] ?? '',
          bloodType: data['donorBloodGroup'] ?? '',
          notes: 'Başarıyla tamamlandı',
          status: 'completed',
          xpEarned: data['xpEarned'] ?? 0,
          badgesEarned: List<String>.from(data['badgesEarned'] ?? []),
          donationType: data['donationType'] ?? 'full_blood',
        );

        final dateKey = DateTime(
          event.date.year,
          event.date.month,
          event.date.day,
        );

        if (loadedEvents[dateKey] == null) {
          loadedEvents[dateKey] = [];
        }
        loadedEvents[dateKey]!.add(event);
      }

      // 🔥 YENİ: blood_donation_events koleksiyonundan diğer etkinlikleri al
      final QuerySnapshot eventsSnapshot =
          await _firestore
              .collection('blood_donation_events')
              .where('userId', isEqualTo: currentUser.uid)
              .orderBy('date', descending: false)
              .get();

      print('📅 ${eventsSnapshot.docs.length} özel etkinlik bulundu');

      for (QueryDocumentSnapshot doc in eventsSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;

        String eventStatus = data['status'] ?? 'scheduled';

        final event = BloodDonationEvent(
          id: doc.id,
          title: data['title'] ?? '',
          date: (data['date'] as Timestamp).toDate(),
          type: EventType.values.firstWhere(
            (e) => e.toString() == 'EventType.${data['type']}',
            orElse: () => EventType.reminder,
          ),
          hospitalName: data['hospitalName'] ?? '',
          bloodType: data['bloodType'] ?? '',
          notes: data['notes'] ?? '',
          status: eventStatus,
          appointmentId: data['appointmentId'],
          donationId: data['donationId'],
        );

        final dateKey = DateTime(
          event.date.year,
          event.date.month,
          event.date.day,
        );

        if (loadedEvents[dateKey] == null) {
          loadedEvents[dateKey] = [];
        }
        loadedEvents[dateKey]!.add(event);
      }

      setState(() {
        _events = loadedEvents;
        _isLoading = false;
      });

      print('✅ Toplam ${_getTotalEventsCount()} etkinlik yüklendi');
    } catch (e) {
      print('❌ Etkinlikler yüklenirken hata: $e');
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Etkinlikler yüklenirken hata oluştu: $e'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  // 🔥 YENİ: Status'tan EventType çıkar
  EventType _getEventTypeFromStatus(String status) {
    switch (status) {
      case 'completed':
        return EventType.completed;
      case 'scheduled':
      case 'confirmed':
      case 'in_progress':
        return EventType.appointment;
      case 'cancelled':
      case 'no_show':
        return EventType.cancelled;
      default:
        return EventType.appointment;
    }
  }

  int _getTotalEventsCount() {
    int count = 0;
    _events.forEach((date, events) {
      count += events.length;
    });
    return count;
  }

  // 🔥 YENİ: Yeni etkinlik Firebase'e kaydet (blood_donation_events)
  Future<void> _saveEventToFirestore(BloodDonationEvent event) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Kullanıcı oturum açmamış');
      }

      print('💾 Etkinlik kaydediliyor...');

      await _firestore.collection('blood_donation_events').add({
        'userId': currentUser.uid,
        'title': event.title,
        'date': Timestamp.fromDate(event.date),
        'type': event.type.toString().split('.').last,
        'hospitalId': null,
        'hospitalName': event.hospitalName,
        'bloodType': event.bloodType,
        'notes': event.notes,
        'status': event.status ?? 'scheduled',
        'appointmentId': null,
        'donationId': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _loadEventsFromFirestore();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Etkinlik başarıyla kaydedildi'),
            backgroundColor: Colors.green.shade600,
          ),
        );
      }

      print('✅ Etkinlik kaydedildi');
    } catch (e) {
      print('❌ Etkinlik kaydedilirken hata: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Etkinlik kaydedilirken hata: $e'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  // Firebase'den etkinlik sil
  Future<void> _deleteEventFromFirestore(String eventId) async {
    try {
      print('🗑️ Etkinlik siliniyor: $eventId');

      await _firestore
          .collection('blood_donation_events')
          .doc(eventId)
          .delete();

      await _loadEventsFromFirestore();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Etkinlik başarıyla silindi'),
            backgroundColor: Colors.orange.shade600,
          ),
        );
      }

      print('✅ Etkinlik silindi');
    } catch (e) {
      print('❌ Etkinlik silinirken hata: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Etkinlik silinirken hata: $e'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  // 🔥 YENİ: Firebase'de etkinlik güncelle
  Future<void> _updateEventInFirestore(BloodDonationEvent event) async {
    try {
      print('📝 Etkinlik güncelleniyor: ${event.id}');

      await _firestore
          .collection('blood_donation_events')
          .doc(event.id)
          .update({
            'title': event.title,
            'date': Timestamp.fromDate(event.date),
            'type': event.type.toString().split('.').last,
            'hospitalName': event.hospitalName,
            'bloodType': event.bloodType,
            'notes': event.notes,
            'status': event.status ?? 'scheduled',
            'updatedAt': FieldValue.serverTimestamp(),
          });

      await _loadEventsFromFirestore();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Etkinlik başarıyla güncellendi'),
            backgroundColor: Colors.blue.shade600,
          ),
        );
      }

      print('✅ Etkinlik güncellendi');
    } catch (e) {
      print('❌ Etkinlik güncellenirken hata: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Etkinlik güncellenirken hata: $e'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Kan Bağışı Takvimi',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.red.shade600,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.today, color: Colors.white),
            onPressed: () {
              setState(() {
                _selectedDate = DateTime.now();
                _focusedDay = DateTime.now();
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadEventsFromFirestore,
          ),
        ],
      ),
      body:
          _isLoading
              ? Center(
                child: CircularProgressIndicator(color: Colors.red.shade600),
              )
              : FadeTransition(
                opacity: _fadeAnimation,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildStatsHeader(),
                      const SizedBox(height: 20),
                      _buildCalendarWidget(),
                      const SizedBox(height: 20),
                      _buildSelectedDateInfo(),
                      const SizedBox(height: 20),
                      _buildRecentDonations(),
                      const SizedBox(height: 20),
                      _buildUpcomingEvents(),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddEventDialog,
        backgroundColor: Colors.red.shade600,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Etkinlik Ekle',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildStatsHeader() {
    final completedDonations = _getCompletedDonationsCount();
    final thisYearDonations = _getThisYearDonationsCount();

    return Container(
      margin: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(-1, 0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: _slideController,
                  curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
                ),
              ),
              child: ScaleTransition(
                scale: _bounceAnimation,
                child: _buildStatCard(
                  title: 'Toplam Bağış',
                  value: completedDonations.toString(),
                  icon: Icons.favorite,
                  color: Colors.red.shade600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: _slideController,
                  curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic),
                ),
              ),
              child: ScaleTransition(
                scale: _bounceAnimation,
                child: _buildStatCard(
                  title: 'Bu Yıl',
                  value: thisYearDonations.toString(),
                  icon: Icons.calendar_today,
                  color: Colors.orange.shade600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final isTotal = title.contains('Toplam');
    final additionalInfo = isTotal ? 'Son 2 yılda' : 'Ocak-Aralık';
    final percentage = isTotal ? '+15%' : '+3%';
    final lastDonation = isTotal ? '7 gün önce' : 'Bu ay 1 bağış';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.8), color],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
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
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  percentage,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            additionalInfo,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withOpacity(0.8),
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  isTotal ? Icons.schedule : Icons.trending_up,
                  color: Colors.white.withOpacity(0.9),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  lastDonation,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarWidget() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildCalendarHeader(),
          const SizedBox(height: 25),
          _buildWeekDaysRow(),
          const SizedBox(height: 15),
          _buildCalendarGrid(),
        ],
      ),
    );
  }

  Widget _buildCalendarHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          onPressed: () => _changeMonth(-1),
          icon: Icon(Icons.chevron_left, color: Colors.grey.shade700),
          style: IconButton.styleFrom(
            backgroundColor: Colors.grey.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
        Text(
          _getMonthYearString(_focusedDay),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        IconButton(
          onPressed: () => _changeMonth(1),
          icon: Icon(Icons.chevron_right, color: Colors.grey.shade700),
          style: IconButton.styleFrom(
            backgroundColor: Colors.grey.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeekDaysRow() {
    const weekDays = ['Paz', 'Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt'];
    return Row(
      children:
          weekDays.map((day) {
            return Expanded(
              child: Center(
                child: Text(
                  day,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            );
          }).toList(),
    );
  }

  Widget _buildCalendarGrid() {
    final daysInMonth = _getDaysInMonth(_focusedDay);
    final firstDayOfWeek = _getFirstDayOfWeek(_focusedDay);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 1,
      ),
      itemCount: 42,
      itemBuilder: (context, index) {
        final dayNumber = index - firstDayOfWeek + 1;

        if (dayNumber < 1 || dayNumber > daysInMonth) {
          return const SizedBox();
        }

        final date = DateTime(_focusedDay.year, _focusedDay.month, dayNumber);
        return _buildCalendarDay(date, dayNumber);
      },
    );
  }

  Widget _buildCalendarDay(DateTime date, int dayNumber) {
    final isSelected = _isSameDay(date, _selectedDate);
    final isToday = _isSameDay(date, DateTime.now());
    final hasEvents = _events.containsKey(date);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 600 + (dayNumber * 30)),
      curve: Curves.elasticOut,
      builder: (context, animation, child) {
        return Transform.scale(
          scale: animation,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedDate = date;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color:
                    isSelected
                        ? Colors.red.shade600
                        : isToday
                        ? Colors.red.shade100
                        : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border:
                    hasEvents && !isSelected
                        ? Border.all(color: Colors.red.shade300, width: 2)
                        : null,
                boxShadow:
                    isSelected
                        ? [
                          BoxShadow(
                            color: Colors.red.shade300,
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                        : null,
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                            isToday || isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                        color:
                            isSelected
                                ? Colors.white
                                : isToday
                                ? Colors.red.shade600
                                : Colors.black87,
                      ),
                      child: Text(dayNumber.toString()),
                    ),
                    if (hasEvents && !isSelected) ...[
                      const SizedBox(height: 2),
                      ScaleTransition(
                        scale: _pulseAnimation,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _getEventColor(date),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: _getEventColor(date).withOpacity(0.5),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSelectedDateInfo() {
    final eventsForDay = _events[_selectedDate] ?? [];

    if (eventsForDay.isEmpty) {
      return const SizedBox();
    }

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.3),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: const Interval(0.5, 1.0, curve: Curves.easeOutCubic),
        ),
      ),
      child: ScaleTransition(
        scale: _bounceAnimation,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.event,
                      color: Colors.red.shade600,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _getFormattedDate(_selectedDate),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...eventsForDay.asMap().entries.map((entry) {
                final index = entry.key;
                final event = entry.value;
                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: Duration(milliseconds: 400 + (index * 200)),
                  curve: Curves.easeOutBack,
                  builder: (context, animation, child) {
                    return Transform.translate(
                      offset: Offset(50 * (1 - animation), 0),
                      child: Opacity(
                        opacity: animation,
                        child: _buildEventCard(event),
                      ),
                    );
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEventCard(BloodDonationEvent event) {
    final color = _getEventTypeColor(event.type);
    final icon = _getEventTypeIcon(event.type);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                if (event.hospitalName.isNotEmpty)
                  Text(
                    event.hospitalName,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                if (event.appointmentTime != null &&
                    event.appointmentTime!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        event.appointmentTime!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ],
                if (event.confirmationCode != null &&
                    event.confirmationCode!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Kod: ${event.confirmationCode}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.blue.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (event.notes.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    event.notes,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
                if (event.xpEarned != null && event.xpEarned! > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.star, size: 14, color: Colors.amber.shade600),
                      const SizedBox(width: 4),
                      Text(
                        '+${event.xpEarned} XP',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.amber.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (event.bloodType.isNotEmpty && event.type == EventType.completed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green.shade600,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                event.bloodType,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          if (event.status != null && event.status != 'completed')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _getStatusColor(event.status!),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _getStatusText(event.status!),
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          // Etkinlik işlemleri menüsü (sadece blood_donation_events için)
          if (event.type == EventType.reminder ||
              (!event.id.contains('appointment') &&
                  !event.id.contains('donation')))
            PopupMenuButton<String>(
              onSelected: (value) async {
                switch (value) {
                  case 'edit':
                    _showEditEventDialog(event);
                    break;
                  case 'delete':
                    _showDeleteConfirmDialog(event);
                    break;
                }
              },
              itemBuilder:
                  (BuildContext context) => [
                    const PopupMenuItem<String>(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit, size: 16),
                          SizedBox(width: 8),
                          Text('Düzenle'),
                        ],
                      ),
                    ),
                    const PopupMenuItem<String>(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, size: 16, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Sil', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
              child: Container(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  Icons.more_vert,
                  color: Colors.grey.shade600,
                  size: 20,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 🔥 YENİ: Status renk ve text helper'ları
  Color _getStatusColor(String status) {
    switch (status) {
      case 'scheduled':
        return Colors.orange.shade600;
      case 'confirmed':
        return Colors.blue.shade600;
      case 'in_progress':
        return Colors.purple.shade600;
      case 'completed':
        return Colors.green.shade600;
      case 'cancelled':
        return Colors.red.shade600;
      case 'no_show':
        return Colors.grey.shade600;
      default:
        return Colors.grey.shade400;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'scheduled':
        return 'Planlandı';
      case 'confirmed':
        return 'Onaylandı';
      case 'in_progress':
        return 'Devam Ediyor';
      case 'completed':
        return 'Tamamlandı';
      case 'cancelled':
        return 'İptal';
      case 'no_show':
        return 'Gelmedi';
      default:
        return status;
    }
  }

  Widget _buildRecentDonations() {
    final recentDonations = _getRecentCompletedDonations();

    if (recentDonations.isEmpty) {
      return const SizedBox();
    }

    return _buildSection(
      title: 'Son Bağışlar',
      icon: Icons.history,
      iconColor: Colors.green.shade600,
      children: recentDonations.map((event) => _buildEventCard(event)).toList(),
    );
  }

  Widget _buildUpcomingEvents() {
    final upcomingEvents = _getUpcomingEvents();

    if (upcomingEvents.isEmpty) {
      return const SizedBox();
    }

    return _buildSection(
      title: 'Yaklaşan Etkinlikler',
      icon: Icons.upcoming,
      iconColor: Colors.blue.shade600,
      children: upcomingEvents.map((event) => _buildEventCard(event)).toList(),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  void _showAddEventDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder:
          (context) => Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
            ),
            child: Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 50,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Yeni Etkinlik Ekle',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),
                  _buildOptionButton(
                    title: 'Kan Bağışı Randevusu',
                    subtitle: 'Hastane ile randevu planla',
                    icon: Icons.event_note,
                    color: Colors.red.shade600,
                    onTap: () {
                      Navigator.pop(context);
                      _showAppointmentDialog();
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildOptionButton(
                    title: 'Tamamlanan Bağış',
                    subtitle: 'Geçmiş bağış kaydı ekle',
                    icon: Icons.check_circle,
                    color: Colors.green.shade600,
                    onTap: () {
                      Navigator.pop(context);
                      _showCompletedDonationDialog();
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildOptionButton(
                    title: 'Hatırlatma Ekle',
                    subtitle: 'Kişisel hatırlatma oluştur',
                    icon: Icons.notifications,
                    color: Colors.blue.shade600,
                    onTap: () {
                      Navigator.pop(context);
                      _showReminderDialog();
                    },
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildOptionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey.shade400,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  void _showAppointmentDialog() {
    final titleController = TextEditingController(text: 'Kan Bağışı Randevusu');
    final hospitalController = TextEditingController();
    final notesController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    String? selectedBloodType;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setState) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: const Text('Randevu Oluştur'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: titleController,
                          decoration: InputDecoration(
                            labelText: 'Başlık',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: hospitalController,
                          decoration: InputDecoration(
                            labelText: 'Hastane Adı',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: selectedBloodType,
                          decoration: InputDecoration(
                            labelText: 'Kan Grubu',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items:
                              ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', '0+', '0-']
                                  .map(
                                    (bg) => DropdownMenuItem(
                                      value: bg,
                                      child: Text(bg),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (value) => selectedBloodType = value,
                        ),
                        const SizedBox(height: 16),
                        InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (date != null) {
                              setState(() => selectedDate = date);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today),
                                const SizedBox(width: 12),
                                Text(_getFormattedDate(selectedDate)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: notesController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'Notlar (Opsiyonel)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('İptal'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        if (titleController.text.isNotEmpty &&
                            hospitalController.text.isNotEmpty) {
                          final event = BloodDonationEvent(
                            id: '',
                            title: titleController.text,
                            date: selectedDate,
                            type: EventType.appointment,
                            hospitalName: hospitalController.text,
                            bloodType: selectedBloodType ?? '',
                            notes: notesController.text,
                            status: 'scheduled',
                          );

                          Navigator.pop(context);
                          await _saveEventToFirestore(event);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Lütfen zorunlu alanları doldurun'),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Kaydet'),
                    ),
                  ],
                ),
          ),
    );
  }

  void _showCompletedDonationDialog() {
    final titleController = TextEditingController(text: 'Kan Bağışı Yapıldı');
    final hospitalController = TextEditingController();
    final notesController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    String? selectedBloodType;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setState) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: const Text('Tamamlanan Bağış'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: titleController,
                          decoration: InputDecoration(
                            labelText: 'Başlık',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: hospitalController,
                          decoration: InputDecoration(
                            labelText: 'Hastane Adı',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: selectedBloodType,
                          decoration: InputDecoration(
                            labelText: 'Kan Grubu',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items:
                              ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', '0+', '0-']
                                  .map(
                                    (bg) => DropdownMenuItem(
                                      value: bg,
                                      child: Text(bg),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (value) => selectedBloodType = value,
                        ),
                        const SizedBox(height: 16),
                        InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now(),
                            );
                            if (date != null) {
                              setState(() => selectedDate = date);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today),
                                const SizedBox(width: 12),
                                Text(_getFormattedDate(selectedDate)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: notesController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'Notlar (Opsiyonel)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('İptal'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        if (titleController.text.isNotEmpty &&
                            hospitalController.text.isNotEmpty &&
                            selectedBloodType != null) {
                          final event = BloodDonationEvent(
                            id: '',
                            title: titleController.text,
                            date: selectedDate,
                            type: EventType.completed,
                            hospitalName: hospitalController.text,
                            bloodType: selectedBloodType!,
                            notes: notesController.text,
                            status: 'completed',
                          );

                          Navigator.pop(context);
                          await _saveEventToFirestore(event);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Lütfen zorunlu alanları doldurun'),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Kaydet'),
                    ),
                  ],
                ),
          ),
    );
  }

  void _showReminderDialog() {
    final titleController = TextEditingController();
    final notesController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setState) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: const Text('Hatırlatma Ekle'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: titleController,
                          decoration: InputDecoration(
                            labelText: 'Hatırlatma Başlığı',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (date != null) {
                              setState(() => selectedDate = date);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today),
                                const SizedBox(width: 12),
                                Text(_getFormattedDate(selectedDate)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: notesController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'Hatırlatma Detayı',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('İptal'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        if (titleController.text.isNotEmpty) {
                          final event = BloodDonationEvent(
                            id: '',
                            title: titleController.text,
                            date: selectedDate,
                            type: EventType.reminder,
                            hospitalName: '',
                            bloodType: '',
                            notes: notesController.text,
                            status: 'scheduled',
                          );

                          Navigator.pop(context);
                          await _saveEventToFirestore(event);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Lütfen başlık alanını doldurun'),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Kaydet'),
                    ),
                  ],
                ),
          ),
    );
  }

  void _showEditEventDialog(BloodDonationEvent event) {
    final titleController = TextEditingController(text: event.title);
    final hospitalController = TextEditingController(text: event.hospitalName);
    final notesController = TextEditingController(text: event.notes);
    DateTime selectedDate = event.date;
    String? selectedBloodType =
        event.bloodType.isNotEmpty ? event.bloodType : null;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setState) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: const Text('Etkinlik Düzenle'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: titleController,
                          decoration: InputDecoration(
                            labelText: 'Başlık',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (event.type != EventType.reminder) ...[
                          TextField(
                            controller: hospitalController,
                            decoration: InputDecoration(
                              labelText: 'Hastane Adı',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            value: selectedBloodType,
                            decoration: InputDecoration(
                              labelText: 'Kan Grubu',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items:
                                [
                                      'A+',
                                      'A-',
                                      'B+',
                                      'B-',
                                      'AB+',
                                      'AB-',
                                      '0+',
                                      '0-',
                                    ]
                                    .map(
                                      (bg) => DropdownMenuItem(
                                        value: bg,
                                        child: Text(bg),
                                      ),
                                    )
                                    .toList(),
                            onChanged: (value) => selectedBloodType = value,
                          ),
                          const SizedBox(height: 16),
                        ],
                        InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (date != null) {
                              setState(() => selectedDate = date);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today),
                                const SizedBox(width: 12),
                                Text(_getFormattedDate(selectedDate)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: notesController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'Notlar (Opsiyonel)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('İptal'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final updatedEvent = BloodDonationEvent(
                          id: event.id,
                          title: titleController.text,
                          date: selectedDate,
                          type: event.type,
                          hospitalName: hospitalController.text,
                          bloodType: selectedBloodType ?? event.bloodType,
                          notes: notesController.text,
                          status: event.status,
                        );

                        Navigator.pop(context);
                        await _updateEventInFirestore(updatedEvent);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Güncelle'),
                    ),
                  ],
                ),
          ),
    );
  }

  void _showDeleteConfirmDialog(BloodDonationEvent event) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Etkinlik Sil'),
            content: Text(
              '${event.title} etkinliğini silmek istediğinizden emin misiniz?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('İptal'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await _deleteEventFromFirestore(event.id);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Sil'),
              ),
            ],
          ),
    );
  }

  // Helper methods
  void _changeMonth(int delta) {
    setState(() {
      _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + delta);
    });
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  int _getDaysInMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0).day;
  }

  int _getFirstDayOfWeek(DateTime date) {
    final firstDay = DateTime(date.year, date.month, 1);
    return firstDay.weekday % 7;
  }

  String _getMonthYearString(DateTime date) {
    const months = [
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  String _getFormattedDate(DateTime date) {
    const months = [
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Color _getEventColor(DateTime date) {
    final events = _events[date];
    if (events == null || events.isEmpty) return Colors.grey;
    return _getEventTypeColor(events.first.type);
  }

  Color _getEventTypeColor(EventType type) {
    switch (type) {
      case EventType.completed:
        return Colors.green.shade600;
      case EventType.appointment:
        return Colors.red.shade600;
      case EventType.reminder:
        return Colors.blue.shade600;
      case EventType.cancelled:
        return Colors.grey.shade600;
    }
  }

  IconData _getEventTypeIcon(EventType type) {
    switch (type) {
      case EventType.completed:
        return Icons.check_circle;
      case EventType.appointment:
        return Icons.event;
      case EventType.reminder:
        return Icons.notifications;
      case EventType.cancelled:
        return Icons.cancel;
    }
  }

  int _getCompletedDonationsCount() {
    int count = 0;
    _events.forEach((date, events) {
      for (var event in events) {
        if (event.type == EventType.completed) count++;
      }
    });
    return count;
  }

  int _getThisYearDonationsCount() {
    final currentYear = DateTime.now().year;
    int count = 0;
    _events.forEach((date, events) {
      if (date.year == currentYear) {
        for (var event in events) {
          if (event.type == EventType.completed) count++;
        }
      }
    });
    return count;
  }

  List<BloodDonationEvent> _getRecentCompletedDonations() {
    final List<BloodDonationEvent> recent = [];
    _events.forEach((date, events) {
      for (var event in events) {
        if (event.type == EventType.completed) {
          recent.add(event);
        }
      }
    });
    recent.sort((a, b) => b.date.compareTo(a.date));
    return recent.take(3).toList();
  }

  List<BloodDonationEvent> _getUpcomingEvents() {
    final List<BloodDonationEvent> upcoming = [];
    final now = DateTime.now();
    _events.forEach((date, events) {
      if (date.isAfter(now)) {
        for (var event in events) {
          if (event.type != EventType.cancelled) {
            upcoming.add(event);
          }
        }
      }
    });
    upcoming.sort((a, b) => a.date.compareTo(b.date));
    return upcoming;
  }
}

// 🔥 YENİ: EventType enum - cancelled eklendi
enum EventType { completed, appointment, reminder, cancelled }

// 🔥 YENİ SCHEMA: BloodDonationEvent class
class BloodDonationEvent {
  final String id;
  final String title;
  final DateTime date;
  final EventType type;
  final String hospitalName;
  final String bloodType;
  final String notes;

  // 🔥 YENİ: appointments ve donations koleksiyonlarından gelen alanlar
  final String? status;
  final String? appointmentTime;
  final String? confirmationCode;
  final String? appointmentId;
  final String? donationId;
  final int? xpEarned;
  final List<String>? badgesEarned;
  final String? donationType;

  BloodDonationEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.type,
    required this.hospitalName,
    required this.bloodType,
    required this.notes,
    this.status,
    this.appointmentTime,
    this.confirmationCode,
    this.appointmentId,
    this.donationId,
    this.xpEarned,
    this.badgesEarned,
    this.donationType,
  });
}

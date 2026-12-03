import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({Key? key}) : super(key: key);

  @override
  State<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  List<Map<String, String>> _contacts = [
    {
      'id': '1',
      'name': 'Ayşe Yılmaz',
      'relation': 'Eş',
      'phone': '+90 555 987 65 43',
      'email': 'ayse.yilmaz@email.com',
      'priority': '1',
    },
    {
      'id': '2',
      'name': 'Mehmet Demir',
      'relation': 'Kardeş',
      'phone': '+90 555 111 22 33',
      'email': 'mehmet.demir@email.com',
      'priority': '2',
    },
    {
      'id': '3',
      'name': 'Dr. Ali Özkan',
      'relation': 'Aile Doktoru',
      'phone': '+90 555 444 55 66',
      'email': 'dr.aliozkan@hastane.com',
      'priority': '3',
    },
  ];

  final List<String> _relationOptions = [
    'Eş',
    'Anne',
    'Baba',
    'Kardeş',
    'Çocuk',
    'Arkadaş',
    'İş Arkadaşı',
    'Aile Doktoru',
    'Komşu',
    'Diğer',
  ];

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: _buildAppBar(),
      body: _buildBody(),
      floatingActionButton: _buildFloatingActionButton(),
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
        'Acil Durum Kontakları',
        style: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: [
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.white),
          onSelected: _handleMenuSelection,
          itemBuilder:
              (context) => [
                const PopupMenuItem(
                  value: 'import',
                  child: Row(
                    children: [
                      Icon(Icons.contact_phone, size: 20),
                      SizedBox(width: 12),
                      Text('Kişilerden İçe Aktar'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'export',
                  child: Row(
                    children: [
                      Icon(Icons.share, size: 20),
                      SizedBox(width: 12),
                      Text('Dışa Aktar'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'backup',
                  child: Row(
                    children: [
                      Icon(Icons.cloud_upload, size: 20),
                      SizedBox(width: 12),
                      Text('Yedekle'),
                    ],
                  ),
                ),
              ],
        ),
      ],
    );
  }

  Widget _buildBody() {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: _contacts.isEmpty ? _buildEmptyState() : _buildContactsList(),
        ),
      ],
    );
  }

  Widget _buildHeader() {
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
        padding: const EdgeInsets.only(left: 24, right: 24, bottom: 32),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.emergency, color: Colors.white, size: 24),
                  const SizedBox(width: 12),
                  Text(
                    '${_contacts.length} Acil Kontak',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Acil durumda sizinle iletişime geçebilecek kişiler',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.white, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'En fazla 5 acil durum kontağı ekleyebilirsiniz',
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactsList() {
    return SlideTransition(
      position: _slideAnimation,
      child: ReorderableListView.builder(
        padding: const EdgeInsets.all(16),
        onReorder: _reorderContacts,
        itemCount: _contacts.length,
        itemBuilder: (context, index) {
          final contact = _contacts[index];
          return _buildContactCard(
            contact,
            index,
            key: ValueKey(contact['id']),
          );
        },
      ),
    );
  }

  Widget _buildContactCard(
    Map<String, String> contact,
    int index, {
    required Key key,
  }) {
    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: index == 0 ? Colors.red.shade200 : Colors.grey.shade200,
          width: index == 0 ? 2 : 1,
        ),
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
          onTap: () => _showContactDetails(contact),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _getPriorityColor(
                                  contact['priority'] ?? '1',
                                ).withOpacity(0.1),
                                _getPriorityColor(
                                  contact['priority'] ?? '1',
                                ).withOpacity(0.2),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: _getPriorityColor(
                                contact['priority'] ?? '1',
                              ),
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            _getRelationIcon(contact['relation'] ?? ''),
                            color: _getPriorityColor(
                              contact['priority'] ?? '1',
                            ),
                            size: 28,
                          ),
                        ),
                        if (index == 0)
                          Positioned(
                            top: 0,
                            right: 0,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: Colors.red.shade600,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.star,
                                color: Colors.white,
                                size: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  contact['name'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              if (index == 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Birincil',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.red.shade700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            contact['relation'] ?? '',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            contact['phone'] ?? '',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.drag_handle, color: Colors.grey.shade400),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildActionButton(
                        'Ara',
                        Icons.call,
                        Colors.green,
                        () => _callContact(contact['phone'] ?? ''),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildActionButton(
                        'Mesaj',
                        Icons.message,
                        Colors.blue,
                        () => _messageContact(contact['phone'] ?? ''),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildActionButton(
                        'Düzenle',
                        Icons.edit,
                        Colors.orange,
                        () => _editContact(contact),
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

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(0.1),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildEmptyState() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(60),
              ),
              child: Icon(
                Icons.contact_emergency,
                size: 60,
                color: Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'Henüz acil kontak yok',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Acil durumda sizinle iletişime geçebilecek kişileri ekleyin. Bu kişiler hayat kurtarabilir.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _addNewContact,
              icon: const Icon(Icons.add, size: 24),
              label: const Text('İlk Kontağı Ekle'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    if (_contacts.isEmpty) return const SizedBox();

    return FloatingActionButton(
      onPressed: _contacts.length >= 5 ? null : _addNewContact,
      backgroundColor:
          _contacts.length >= 5 ? Colors.grey.shade400 : Colors.red.shade600,
      child: Icon(
        _contacts.length >= 5 ? Icons.block : Icons.add,
        color: Colors.white,
      ),
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case '1':
        return Colors.red;
      case '2':
        return Colors.orange;
      case '3':
        return Colors.blue;
      case '4':
        return Colors.green;
      case '5':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getRelationIcon(String relation) {
    switch (relation.toLowerCase()) {
      case 'eş':
        return Icons.favorite;
      case 'anne':
      case 'baba':
        return Icons.family_restroom;
      case 'kardeş':
        return Icons.people;
      case 'çocuk':
        return Icons.child_care;
      case 'arkadaş':
        return Icons.person;
      case 'aile doktoru':
        return Icons.local_hospital;
      case 'komşu':
        return Icons.home;
      case 'iş arkadaşı':
        return Icons.work;
      default:
        return Icons.contact_phone;
    }
  }

  void _reorderContacts(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }
      final contact = _contacts.removeAt(oldIndex);
      _contacts.insert(newIndex, contact);

      // Update priorities
      for (int i = 0; i < _contacts.length; i++) {
        _contacts[i]['priority'] = '${i + 1}';
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Kontak önceliği güncellendi'),
        backgroundColor: Colors.green.shade600,
      ),
    );
  }

  void _handleMenuSelection(String value) {
    switch (value) {
      case 'import':
        _importFromContacts();
        break;
      case 'export':
        _exportContacts();
        break;
      case 'backup':
        _backupContacts();
        break;
    }
  }

  void _importFromContacts() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Kişiler listesi açılıyor...'),
        backgroundColor: Colors.blue.shade600,
      ),
    );
  }

  void _exportContacts() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Kontakları Dışa Aktar'),
            content: const Text(
              'Acil durum kontaklarınızı hangi formatta paylaşmak istiyorsunuz?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('İptal'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _shareContacts('Metin');
                },
                child: const Text('Metin'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _shareContacts('QR Kod');
                },
                child: const Text('QR Kod'),
              ),
            ],
          ),
    );
  }

  void _shareContacts(String format) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kontaklar $format formatında paylaşılıyor...'),
        backgroundColor: Colors.green.shade600,
      ),
    );
  }

  void _backupContacts() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Kontaklar buluta yedekleniyor...'),
        backgroundColor: Colors.blue.shade600,
      ),
    );
  }

  void _addNewContact() {
    if (_contacts.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('En fazla 5 acil durum kontağı ekleyebilirsiniz'),
          backgroundColor: Colors.orange.shade600,
        ),
      );
      return;
    }

    _showContactForm();
  }

  void _editContact(Map<String, String> contact) {
    _showContactForm(existingContact: contact);
  }

  void _showContactForm({Map<String, String>? existingContact}) {
    final isEditing = existingContact != null;
    final nameController = TextEditingController(
      text: existingContact?['name'] ?? '',
    );
    final phoneController = TextEditingController(
      text: existingContact?['phone'] ?? '',
    );
    final emailController = TextEditingController(
      text: existingContact?['email'] ?? '',
    );
    String selectedRelation =
        existingContact?['relation'] ?? _relationOptions[0];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setModalState) => Container(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom,
                  ),
                  child: SingleChildScrollView(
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
                          isEditing ? 'Kontağı Düzenle' : 'Yeni Kontak Ekle',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade800,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Name Field
                        TextField(
                          controller: nameController,
                          decoration: InputDecoration(
                            labelText: 'Ad Soyad',
                            prefixIcon: const Icon(Icons.person),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Relation Dropdown
                        DropdownButtonFormField<String>(
                          value: selectedRelation,
                          decoration: InputDecoration(
                            labelText: 'Yakınlık',
                            prefixIcon: const Icon(Icons.family_restroom),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                          ),
                          items:
                              _relationOptions.map((relation) {
                                return DropdownMenuItem(
                                  value: relation,
                                  child: Text(relation),
                                );
                              }).toList(),
                          onChanged: (value) {
                            setModalState(() {
                              selectedRelation = value!;
                            });
                          },
                        ),
                        const SizedBox(height: 16),

                        // Phone Field
                        TextField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: 'Telefon Numarası',
                            prefixIcon: const Icon(Icons.phone),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Email Field
                        TextField(
                          controller: emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: 'E-posta (Opsiyonel)',
                            prefixIcon: const Icon(Icons.email),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Action Buttons
                        Row(
                          children: [
                            if (isEditing) ...[
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _deleteContact(existingContact['id']!);
                                  },
                                  icon: const Icon(Icons.delete, size: 18),
                                  label: const Text('Sil'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red.shade600,
                                    side: BorderSide(
                                      color: Colors.red.shade600,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  if (nameController.text.isNotEmpty &&
                                      phoneController.text.isNotEmpty) {
                                    Navigator.pop(context);
                                    _saveContact(
                                      existingContact,
                                      nameController.text,
                                      selectedRelation,
                                      phoneController.text,
                                      emailController.text,
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text(
                                          'Ad ve telefon numarası gereklidir',
                                        ),
                                        backgroundColor: Colors.red.shade600,
                                      ),
                                    );
                                  }
                                },
                                icon: Icon(
                                  isEditing ? Icons.save : Icons.add,
                                  size: 18,
                                ),
                                label: Text(isEditing ? 'Güncelle' : 'Ekle'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red.shade600,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
          ),
    );
  }

  void _saveContact(
    Map<String, String>? existingContact,
    String name,
    String relation,
    String phone,
    String email,
  ) {
    setState(() {
      if (existingContact != null) {
        // Update existing contact
        final index = _contacts.indexWhere(
          (c) => c['id'] == existingContact['id'],
        );
        if (index != -1) {
          _contacts[index] = {
            'id': existingContact['id']!,
            'name': name,
            'relation': relation,
            'phone': phone,
            'email': email,
            'priority': existingContact['priority']!,
          };
        }
      } else {
        // Add new contact
        final newId = DateTime.now().millisecondsSinceEpoch.toString();
        _contacts.add({
          'id': newId,
          'name': name,
          'relation': relation,
          'phone': phone,
          'email': email,
          'priority': '${_contacts.length + 1}',
        });
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          existingContact != null ? 'Kontak güncellendi' : 'Kontak eklendi',
        ),
        backgroundColor: Colors.green.shade600,
      ),
    );
  }

  void _deleteContact(String contactId) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Kontağı Sil'),
            content: const Text(
              'Bu acil durum kontağını silmek istediğinizden emin misiniz?',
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
                    _contacts.removeWhere(
                      (contact) => contact['id'] == contactId,
                    );
                    // Update priorities
                    for (int i = 0; i < _contacts.length; i++) {
                      _contacts[i]['priority'] = '${i + 1}';
                    }
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Kontak silindi'),
                      backgroundColor: Colors.red.shade600,
                    ),
                  );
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

  void _showContactDetails(Map<String, String> contact) {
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

                // Contact Header
                Row(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _getPriorityColor(
                              contact['priority'] ?? '1',
                            ).withOpacity(0.1),
                            _getPriorityColor(
                              contact['priority'] ?? '1',
                            ).withOpacity(0.2),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(40),
                        border: Border.all(
                          color: _getPriorityColor(contact['priority'] ?? '1'),
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        _getRelationIcon(contact['relation'] ?? ''),
                        color: _getPriorityColor(contact['priority'] ?? '1'),
                        size: 40,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            contact['name'] ?? '',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            contact['relation'] ?? '',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _getPriorityColor(
                                contact['priority'] ?? '1',
                              ).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Öncelik: ${contact['priority']}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _getPriorityColor(
                                  contact['priority'] ?? '1',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // Contact Info
                _buildDetailRow('Telefon', contact['phone'] ?? ''),
                if (contact['email']?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 16),
                  _buildDetailRow('E-posta', contact['email'] ?? ''),
                ],
                const SizedBox(height: 32),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _callContact(contact['phone'] ?? '');
                        },
                        icon: const Icon(Icons.call, size: 20),
                        label: const Text('Ara'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _messageContact(contact['phone'] ?? '');
                        },
                        icon: const Icon(Icons.message, size: 20),
                        label: const Text('Mesaj'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _editContact(contact);
                    },
                    icon: const Icon(Icons.edit, size: 20),
                    label: const Text('Düzenle'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange.shade600,
                      side: BorderSide(color: Colors.orange.shade600),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            label == 'Telefon' ? Icons.phone : Icons.email,
            color: Colors.grey.shade600,
            size: 20,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _callContact(String phoneNumber) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$phoneNumber aranıyor...'),
        backgroundColor: Colors.green.shade600,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _messageContact(String phoneNumber) {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$phoneNumber\'a mesaj gönderiliyor...'),
        backgroundColor: Colors.blue.shade600,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RSZ Garage 528',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD32F2F),
          primary: const Color(0xFFD32F2F),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        fontFamily: 'Roboto',
      ),
      home: const ServiceManagementPage(),
    );
  }
}

class ServiceItem {
  ServiceItem({
    required this.name,
    required this.type,
    required this.price,
    required this.description,
  });

  String name;
  String type;
  String price;
  String description;
}

class ServiceManagementPage extends StatefulWidget {
  const ServiceManagementPage({super.key});

  @override
  State<ServiceManagementPage> createState() => _ServiceManagementPageState();
}

class _ServiceManagementPageState extends State<ServiceManagementPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _searchController = TextEditingController();

  final List<ServiceItem> _services = [
    ServiceItem(
      name: 'Ganti Oli',
      type: 'Ganti Oli',
      price: '50000 - 120000',
      description: 'Penggantian oli mesin motor.',
    ),
    ServiceItem(
      name: 'Servis Berkala',
      type: 'Servis Berkala',
      price: '100000 - 300000',
      description: 'Pemeriksaan dan perawatan rutin motor.',
    ),
    ServiceItem(
      name: 'Tune Up',
      type: 'Tune Up',
      price: '150000 - 350000',
      description: 'Pengecekan dan penyetelan performa mesin.',
    ),
  ];

  final List<String> _serviceTypes = [
    'Ganti Oli',
    'Servis Berkala',
    'Tune Up',
    'Servis Rem',
    'Servis CVT',
  ];

  String? _selectedType;
  int _selectedIndex = -1;
  int _bottomIndex = 0;
  String _searchQuery = '';

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<int> get _visibleIndexes {
    final query = _searchQuery.toLowerCase().trim();
    return List<int>.generate(_services.length, (index) => index).where((
      index,
    ) {
      final item = _services[index];
      return item.name.toLowerCase().contains(query) ||
          item.type.toLowerCase().contains(query);
    }).toList();
  }

  void _loadRecord(int index) {
    if (index < 0 || index >= _services.length) return;
    final item = _services[index];
    setState(() {
      _selectedIndex = index;
      _nameController.text = item.name;
      _selectedType = item.type;
      _priceController.text = item.price;
      _descriptionController.text = item.description;
    });
  }

  void _clearForm() {
    setState(() {
      _selectedIndex = -1;
      _nameController.clear();
      _priceController.clear();
      _descriptionController.clear();
      _selectedType = null;
    });
  }

  String? _validateServiceName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama layanan wajib diisi';
    }
    return null;
  }

  String? _validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Estimasi biaya wajib diisi';
    }

    final amounts = value.trim().split(RegExp(r'\s*-\s*'));
    if (amounts.length > 2) {
      return 'Masukkan nominal atau rentang biaya yang valid';
    }

    final parsedAmounts = amounts.map(_parsePriceAmount).toList();
    if (parsedAmounts.any((amount) => amount == null || amount <= 0)) {
      return 'Masukkan nominal positif, contoh: Rp 50.000';
    }
    if (parsedAmounts.length == 2 && parsedAmounts[0]! > parsedAmounts[1]!) {
      return 'Biaya minimum tidak boleh melebihi biaya maksimum';
    }
    return null;
  }

  int? _parsePriceAmount(String value) {
    final amount = value.trim().replaceFirst(
      RegExp(r'^rp\s*', caseSensitive: false),
      '',
    );
    if (!RegExp(r'^(?:\d+|\d{1,3}(?:[.,]\d{3})+)$').hasMatch(amount)) {
      return null;
    }
    return int.tryParse(amount.replaceAll(RegExp(r'[.,]'), ''));
  }

  void _addService() {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _services.add(
        ServiceItem(
          name: _nameController.text.trim(),
          type: _selectedType!,
          price: _priceController.text.trim(),
          description: _descriptionController.text.trim(),
        ),
      );
      _selectedIndex = _services.length - 1;
    });
    _showMessage('Data layanan berhasil ditambahkan.');
  }

  void _updateService() {
    if (_selectedIndex < 0 || _selectedIndex >= _services.length) {
      _showMessage('Pilih data yang akan diedit terlebih dahulu.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      final item = _services[_selectedIndex];
      item.name = _nameController.text.trim();
      item.type = _selectedType!;
      item.price = _priceController.text.trim();
      item.description = _descriptionController.text.trim();
    });
    _showMessage('Data layanan berhasil diperbarui.');
  }

  Future<void> _deleteService() async {
    if (_selectedIndex < 0 || _selectedIndex >= _services.length) {
      _showMessage('Pilih data yang akan dihapus terlebih dahulu.');
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Data'),
        content: Text('Hapus layanan "${_services[_selectedIndex].name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    setState(() {
      _services.removeAt(_selectedIndex);
      _clearForm();
    });
    _showMessage('Data layanan berhasil dihapus.');
  }

  void _navigateRecord(int direction) {
    if (_services.isEmpty) {
      _showMessage('Belum ada data layanan.');
      return;
    }

    int nextIndex;
    if (_selectedIndex == -1) {
      nextIndex = direction < 0 ? _services.length - 1 : 0;
    } else {
      nextIndex = (_selectedIndex + direction) % _services.length;
      if (nextIndex < 0) nextIndex = _services.length - 1;
    }
    _loadRecord(nextIndex);
  }

  void _goFirst() {
    if (_services.isNotEmpty) _loadRecord(0);
  }

  void _goLast() {
    if (_services.isNotEmpty) _loadRecord(_services.length - 1);
  }

  Future<void> _search() async {
    final controller = TextEditingController(text: _searchQuery);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cari Layanan'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Masukkan nama atau jenis layanan',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, ''),
            child: const Text('Reset'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Cari'),
          ),
        ],
      ),
    );
    if (value != null) {
      setState(() => _searchQuery = value);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _crudButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color? color,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 65,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(
            children: [
              Icon(icon, color: color ?? Colors.black87, size: 23),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 11),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _crudToolbar() {
    return Card(
      elevation: 1,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _crudButton(
              icon: Icons.first_page,
              label: 'First',
              onPressed: _goFirst,
            ),
            _crudButton(
              icon: Icons.chevron_left,
              label: 'Prev',
              onPressed: () => _navigateRecord(-1),
            ),
            _crudButton(
              icon: Icons.chevron_right,
              label: 'Next',
              onPressed: () => _navigateRecord(1),
            ),
            _crudButton(
              icon: Icons.last_page,
              label: 'Last',
              onPressed: _goLast,
            ),
            _crudButton(
              icon: Icons.refresh,
              label: 'Refresh',
              onPressed: () {
                setState(() => _searchQuery = '');
                _clearForm();
              },
            ),
            _crudButton(
              icon: Icons.add_box,
              label: 'Tambah',
              color: const Color(0xFFD32F2F),
              onPressed: _addService,
            ),
            _crudButton(
              icon: Icons.edit,
              label: 'Edit',
              onPressed: _updateService,
            ),
            _crudButton(
              icon: Icons.delete,
              label: 'Hapus',
              color: const Color(0xFFD32F2F),
              onPressed: _deleteService,
            ),
            _crudButton(icon: Icons.search, label: 'Cari', onPressed: _search),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
      ),
    );
  }

  Widget _fieldLabel(String label, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7, top: 13),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          children: [
            TextSpan(text: label),
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dataTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          _crudToolbar(),
          const SizedBox(height: 12),
          Card(
            elevation: 1,
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFEBEE),
                        border: Border(
                          left: BorderSide(color: Color(0xFFD32F2F), width: 4),
                        ),
                      ),
                      child: const Text(
                        'Input Data Layanan',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _fieldLabel('Nama Layanan', required: true),
                    TextFormField(
                      controller: _nameController,
                      decoration: _inputDecoration('Masukkan nama layanan'),
                      validator: _validateServiceName,
                    ),
                    _fieldLabel('Jenis Layanan', required: true),
                    DropdownButtonFormField<String>(
                      value: _selectedType,
                      decoration: _inputDecoration('Pilih jenis layanan'),
                      items: _serviceTypes
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(type),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _selectedType = value),
                      validator: (value) =>
                          value == null ? 'Pilih jenis layanan' : null,
                    ),
                    _fieldLabel('Estimasi Biaya', required: true),
                    TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.text,
                      decoration: _inputDecoration(
                        'Contoh: Rp 50.000 - Rp 150.000',
                      ),
                      validator: _validatePrice,
                    ),
                    _fieldLabel('Deskripsi Layanan'),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: _inputDecoration(
                        'Masukkan deskripsi layanan',
                      ),
                    ),
                    _fieldLabel('Foto Layanan'),
                    InkWell(
                      onTap: () => _showMessage(
                        'Tambahkan image_picker untuk mengaktifkan unggah foto.',
                      ),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 22),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.grey,
                            style: BorderStyle.solid,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 35,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 7),
                            Text(
                              'Pilih / Unggah Foto',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Fitur unggah foto dapat ditambahkan dengan image_picker',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _selectedIndex >= 0
                          ? 'Mode: Mengedit data ke-${_selectedIndex + 1}'
                          : 'Mode: Tambah data baru',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _listTab() {
    final indexes = _visibleIndexes;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: _crudToolbar(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Cari layanan...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
        ),
        Expanded(
          child: Card(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            clipBehavior: Clip.antiAlias,
            child: indexes.isEmpty
                ? const Center(child: Text('Data layanan tidak ditemukan.'))
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          const Color(0xFFD32F2F),
                        ),
                        headingTextStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        columns: const [
                          DataColumn(label: Text('No')),
                          DataColumn(label: Text('Nama Layanan')),
                          DataColumn(label: Text('Jenis')),
                          DataColumn(label: Text('Estimasi Biaya')),
                          DataColumn(label: Text('Aksi')),
                        ],
                        rows: indexes.map((index) {
                          final item = _services[index];
                          return DataRow(
                            selected: _selectedIndex == index,
                            onSelectChanged: (_) => _loadRecord(index),
                            cells: [
                              DataCell(Text('${index + 1}')),
                              DataCell(
                                SizedBox(width: 130, child: Text(item.name)),
                              ),
                              DataCell(Text(item.type)),
                              DataCell(
                                SizedBox(
                                  width: 145,
                                  child: Text('Rp ${item.price}'),
                                ),
                              ),
                              DataCell(
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: 'Edit',
                                      onPressed: () => _loadRecord(index),
                                      icon: const Icon(
                                        Icons.edit,
                                        color: Colors.blueGrey,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus',
                                      onPressed: () {
                                        _loadRecord(index);
                                        _deleteService();
                                      },
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Color(0xFFD32F2F),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _homePage() {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFFD32F2F),
          foregroundColor: Colors.white,
          title: const Text(
            'Kelompok RSZ | Kelas IF D 24 – RSZ Garage 528',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          bottom: const TabBar(
            indicatorColor: Colors.white,
            indicatorWeight: 4,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(icon: Icon(Icons.edit_note), text: 'Data'),
              Tab(icon: Icon(Icons.list_alt), text: 'List Data'),
            ],
          ),
        ),
        body: TabBarView(children: [_dataTab(), _listTab()]),
      ),
    );
  }

  Widget _profilePage() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: const Color(0xFFD32F2F),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Card(
          margin: const EdgeInsets.all(20),
          child: const Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: Color(0xFFFFEBEE),
                  child: Icon(Icons.person, size: 45, color: Color(0xFFD32F2F)),
                ),
                SizedBox(height: 12),
                Text(
                  'Profile Pengguna',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 5),
                Text('RSZ Garage 528'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _bottomIndex == 0 ? _homePage() : _profilePage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _bottomIndex,
        onDestinationSelected: (index) {
          setState(() => _bottomIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

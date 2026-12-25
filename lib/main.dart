import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

const _brandColor = Color(0xFFD32F2F);
const _pageBackgroundColor = Color(0xFFF7F7F8);
const _softBrandColor = Color(0xFFFFEBEE);

const _assetBanner = 'assets/images/garage_banner.png';
const _assetLogo = 'assets/images/garage_logo.png';
const _assetPhotoPlaceholder = 'assets/images/photo_placeholder.png';
const _assetOil = 'assets/images/service_oli.png';
const _assetPeriodic = 'assets/images/service_berkala.png';
const _assetTuneUp = 'assets/images/service_tuneup.png';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _configureImagePicker();
  runApp(const MyApp());
}

void _configureImagePicker() {
  final implementation = ImagePickerPlatform.instance;
  if (implementation is ImagePickerAndroid) {
    // Uses the system Photo Picker on Android 13-15, avoiding storage
    // permissions and making picked URIs readable after a process restart.
    implementation.useAndroidPhotoPicker = true;
  }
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
          seedColor: _brandColor,
          primary: _brandColor,
        ),
        scaffoldBackgroundColor: _pageBackgroundColor,
        fontFamily: 'Roboto',
      ),
      home: const ServiceManagementPage(),
    );
  }
}

@immutable
class ServiceItem {
  const ServiceItem({
    required this.name,
    required this.type,
    required this.price,
    required this.description,
    this.photoBytes,
    this.photoAsset,
  });

  final String name;
  final String type;
  final String price;
  final String description;
  final Uint8List? photoBytes;
  final String? photoAsset;

  ServiceItem copyWith({
    String? name,
    String? type,
    String? price,
    String? description,
    Uint8List? photoBytes,
    String? photoAsset,
    bool clearPhoto = false,
  }) {
    return ServiceItem(
      name: name ?? this.name,
      type: type ?? this.type,
      price: price ?? this.price,
      description: description ?? this.description,
      photoBytes: clearPhoto ? null : photoBytes ?? this.photoBytes,
      photoAsset: clearPhoto ? null : photoAsset ?? this.photoAsset,
    );
  }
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
  final _imagePicker = ImagePicker();

  final List<ServiceItem> _services = [
    ServiceItem(
      name: 'Ganti Oli',
      type: 'Ganti Oli',
      price: '50000 - 120000',
      description: 'Penggantian oli mesin motor.',
      photoAsset: _assetOil,
    ),
    ServiceItem(
      name: 'Servis Berkala',
      type: 'Servis Berkala',
      price: '100000 - 300000',
      description: 'Pemeriksaan dan perawatan rutin motor.',
      photoAsset: _assetPeriodic,
    ),
    ServiceItem(
      name: 'Tune Up',
      type: 'Tune Up',
      price: '150000 - 350000',
      description: 'Pengecekan dan penyetelan performa mesin.',
      photoAsset: _assetTuneUp,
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
  Uint8List? _selectedPhotoBytes;
  String? _selectedPhotoAsset;
  bool _isPickingPhoto = false;
  int _selectedIndex = -1;
  int _bottomIndex = 0;
  String _searchQuery = '';

  bool get _hasSelectedPhoto =>
      _selectedPhotoBytes != null || _selectedPhotoAsset != null;

  bool get _cameraSupported =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _retrieveLostPhoto();
  }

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
      _selectedPhotoBytes = item.photoBytes;
      _selectedPhotoAsset = item.photoAsset;
    });
  }

  void _clearForm() {
    setState(() {
      _selectedIndex = -1;
      _nameController.clear();
      _priceController.clear();
      _descriptionController.clear();
      _selectedType = null;
      _selectedPhotoBytes = null;
      _selectedPhotoAsset = null;
    });
  }

  Future<void> _retrieveLostPhoto() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    LostDataResponse response;
    try {
      response = await _imagePicker.retrieveLostData();
    } catch (_) {
      return;
    }
    if (response.isEmpty || response.exception != null || !mounted) return;
    final file = response.files?.firstOrNull;
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedPhotoBytes = bytes;
        _selectedPhotoAsset = null;
      });
    } catch (_) {
      // Ignore unreadable stale cache entries.
    }
  }

  Future<void> _choosePhotoSource() async {
    if (_isPickingPhoto) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pilih sumber foto',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: _softBrandColor,
                  child: Icon(Icons.photo_library_outlined, color: _brandColor),
                ),
                title: const Text('Dari Galeri'),
                subtitle: const Text('Pilih foto yang sudah tersimpan'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
              if (_cameraSupported)
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: _softBrandColor,
                    child: Icon(Icons.photo_camera_outlined, color: _brandColor),
                  ),
                  title: const Text('Ambil Foto'),
                  subtitle: const Text('Gunakan kamera perangkat'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
            ],
          ),
        ),
      ),
    );
    if (source != null && mounted) await _pickPhoto(source: source);
  }

  String _pickerErrorMessage(PlatformException error) {
    switch (error.code) {
      case 'photo_library_permission_denied':
      case 'camera_permission_denied':
        return 'Izin akses ditolak. Aktifkan izin galeri/kamera di pengaturan aplikasi.';
      case 'invalid_image':
        return 'Format gambar tidak didukung. Coba pilih foto lain.';
      case 'already_active':
        return 'Pemilih foto masih terbuka, coba lagi sebentar.';
      default:
        return 'Gagal memilih foto: ${error.message ?? error.code}';
    }
  }

  Future<void> _pickPhoto({ImageSource source = ImageSource.gallery}) async {
    if (_isPickingPhoto) return;
    setState(() => _isPickingPhoto = true);
    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
        requestFullMetadata: false,
      );
      if (image == null || !mounted) return;
      final photoBytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedPhotoBytes = photoBytes;
        _selectedPhotoAsset = null;
      });
    } on PlatformException catch (error) {
      if (mounted) _showMessage(_pickerErrorMessage(error));
    } on MissingPluginException {
      if (mounted) {
        _showMessage('Plugin pemilih foto belum tersedia pada platform ini.');
      }
    } catch (error) {
      if (mounted) _showMessage('Gagal memuat foto: $error');
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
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
          photoBytes: _selectedPhotoBytes,
          photoAsset: _selectedPhotoAsset,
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
      _services[_selectedIndex] = _services[_selectedIndex].copyWith(
        name: _nameController.text.trim(),
        type: _selectedType!,
        price: _priceController.text.trim(),
        description: _descriptionController.text.trim(),
        photoBytes: _selectedPhotoBytes,
        photoAsset: _selectedPhotoAsset,
        clearPhoto: !_hasSelectedPhoto,
      );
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
            style: FilledButton.styleFrom(backgroundColor: _brandColor),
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
    _searchController.text = _searchQuery;
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cari Layanan'),
        content: TextField(
          controller: _searchController,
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
            onPressed: () {
              _searchController.clear();
              Navigator.pop(context, '');
            },
            child: const Text('Reset'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _searchController.text),
            child: const Text('Cari'),
          ),
        ],
      ),
    );
    if (value != null) {
      setState(() {
        _searchQuery = value;
        _searchController.text = value;
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _crudButton({
    Key? buttonKey,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color? color,
  }) {
    return InkWell(
      key: buttonKey,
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
              buttonKey: const Key('add_service_button'),
              icon: Icons.add_box,
              label: 'Tambah',
              color: _brandColor,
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
              color: _brandColor,
              onPressed: _deleteService,
            ),
            _crudButton(icon: Icons.search, label: 'Cari', onPressed: _search),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    final borderRadius = BorderRadius.circular(12);
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: const BorderSide(color: _brandColor, width: 1.5),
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

  Widget _servicePhoto({
    Uint8List? bytes,
    String? asset,
    BoxFit fit = BoxFit.cover,
  }) {
    if (bytes != null) return Image.memory(bytes, fit: fit);
    if (asset != null) {
      return Image.asset(
        asset,
        fit: fit,
        errorBuilder: (_, _, _) =>
            Image.asset(_assetPhotoPlaceholder, fit: fit),
      );
    }
    return Image.asset(_assetPhotoPlaceholder, fit: fit);
  }

  Widget _bannerCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: double.infinity,
        height: 156,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              _assetBanner,
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xE6000000),
                    Color(0xA6000000),
                    Color(0x00000000),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'RSZ GARAGE 528',
                    style: TextStyle(
                      color: Color(0xFFFFCDD2),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.6,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Kelola layanan bengkel',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tambah, cari, dan perbarui layanan.',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _bannerCard(),
          const SizedBox(height: 12),
          _crudToolbar(),
          const SizedBox(height: 12),
          Card(
            elevation: 0.5,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: _softBrandColor,
                        border: Border(
                          left: BorderSide(color: _brandColor, width: 4),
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
                    _photoPicker(),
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

  Widget _photoPicker() {
    return AbsorbPointer(
      absorbing: _isPickingPhoto,
      child: Container(
        width: double.infinity,
        height: _hasSelectedPhoto ? 190 : 168,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE0E0E0)),
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _choosePhotoSource,
                child: _hasSelectedPhoto
                    ? _servicePhoto(
                        bytes: _selectedPhotoBytes,
                        asset: _selectedPhotoAsset,
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          Opacity(
                            opacity: 0.85,
                            child: Image.asset(
                              _assetPhotoPlaceholder,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const Positioned(
                            left: 0,
                            right: 0,
                            bottom: 10,
                            child: Center(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Color(0xE6FFFFFF),
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(20),
                                  ),
                                ),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  child: Text(
                                    'Ketuk untuk memilih foto layanan',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            if (_isPickingPhoto)
              const ColoredBox(
                color: Color(0x66FFFFFF),
                child: Center(
                  child: CircularProgressIndicator(color: _brandColor),
                ),
              ),
            if (_hasSelectedPhoto && !_isPickingPhoto) ...[
              Positioned(
                right: 8,
                top: 8,
                child: IconButton.filledTonal(
                  tooltip: 'Hapus foto',
                  onPressed: () => setState(() {
                    _selectedPhotoBytes = null;
                    _selectedPhotoAsset = null;
                  }),
                  icon: const Icon(Icons.close),
                ),
              ),
              Positioned(
                left: 8,
                bottom: 8,
                child: FilledButton.tonalIcon(
                  onPressed: _choosePhotoSource,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Ganti foto'),
                ),
              ),
            ],
          ],
        ),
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
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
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
                        headingRowColor: WidgetStateProperty.all(_brandColor),
                        headingTextStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        columns: const [
                          DataColumn(label: Text('No')),
                          DataColumn(label: Text('Nama Layanan')),
                          DataColumn(label: Text('Jenis')),
                          DataColumn(label: Text('Estimasi Biaya')),
                          DataColumn(label: Text('Foto')),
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
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: SizedBox(
                                    width: 48,
                                    height: 38,
                                    child: _servicePhoto(
                                      bytes: item.photoBytes,
                                      asset: item.photoAsset,
                                    ),
                                  ),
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
          toolbarHeight: 68,
          backgroundColor: _brandColor,
          foregroundColor: Colors.white,
          leading: Padding(
            padding: const EdgeInsets.only(left: 12, top: 10, bottom: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(_assetLogo, fit: BoxFit.cover),
            ),
          ),
          title: const Text(
            'RSZ Garage 528',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
        backgroundColor: _brandColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Image.asset(
              _assetBanner,
              width: double.infinity,
              height: 150,
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
            ),
            Card(
              margin: const EdgeInsets.all(20),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        width: 96,
                        height: 96,
                        child: Image.asset(_assetLogo, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'RSZ Garage 528',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Profile Bengkel',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
          ],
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

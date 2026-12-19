import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../model/kendaraan_model.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

// Form tambah / edit unit kendaraan (khusus admin & owner).
// Mengembalikan true melalui Navigator.pop jika ada perubahan.
class VehicleFormPage extends StatefulWidget {
  final Kendaraan? kendaraan;

  const VehicleFormPage({super.key, this.kendaraan});

  @override
  State<VehicleFormPage> createState() => _VehicleFormPageState();
}

class _VehicleFormPageState extends State<VehicleFormPage> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  final _kode = TextEditingController();
  final _judul = TextEditingController();
  final _tahun = TextEditingController();
  final _harga = TextEditingController();
  final _kilometer = TextEditingController();
  final _mesinCc = TextEditingController();
  final _warna = TextEditingController();
  final _nomorMesin = TextEditingController();
  final _nomorRangka = TextEditingController();
  final _plat = TextEditingController();
  final _deskripsi = TextEditingController();

  static const List<String> _transmisi = ['Manual', 'Automatic', 'CVT'];
  static const List<String> _bahanBakar = ['Bensin', 'Diesel', 'Hybrid', 'Listrik'];

  List<Map<String, dynamic>> _brands = [];
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _models = [];

  String? _brandId;
  int? _categoryId;
  String? _modelId;
  String? _selectedTransmisi;
  String? _selectedBahanBakar;
  String _kondisi = 'good';
  bool _unggulan = false;

  List<VehicleImage> _existingImages = [];
  final List<XFile> _newImages = [];

  bool _loadingMaster = true;
  bool _saving = false;
  bool _changed = false;
  String? _masterError;

  bool get _isEdit => widget.kendaraan != null;

  @override
  void initState() {
    super.initState();

    final k = widget.kendaraan;

    if (k != null) {
      _kode.text = k.kode;
      _judul.text = k.nama;
      _tahun.text = k.tahunAngka > 0 ? '${k.tahunAngka}' : '';
      _harga.text = '${k.harga}';
      _kilometer.text = k.kilometerAngka > 0 ? '${k.kilometerAngka}' : '';
      _mesinCc.text = k.kapasitasMesin > 0 ? '${k.kapasitasMesin}' : '';
      _warna.text = k.warna;
      _nomorMesin.text = k.nomorMesin;
      _nomorRangka.text = k.nomorRangka;
      _plat.text = k.platNomor;
      _deskripsi.text = k.deskripsi;
      _selectedTransmisi = k.transmisi == '-' ? null : k.transmisi;
      _selectedBahanBakar = k.bahanBakar == '-' ? null : k.bahanBakar;
      _kondisi = kKondisiKendaraan.contains(k.kondisi) ? k.kondisi : 'good';
      _unggulan = k.unggulan;
      _modelId = k.modelId.isEmpty ? null : k.modelId;
      _categoryId = k.kategoriId == 0 ? null : k.kategoriId;
      _existingImages = List<VehicleImage>.from(k.daftarGambar);
    } else {
      _kode.text = 'VH-${DateTime.now().millisecondsSinceEpoch % 1000000}';
    }

    _loadMaster();
  }

  @override
  void dispose() {
    for (final c in [
      _kode,
      _judul,
      _tahun,
      _harga,
      _kilometer,
      _mesinCc,
      _warna,
      _nomorMesin,
      _nomorRangka,
      _plat,
      _deskripsi,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  List<Map<String, dynamic>> _asList(dynamic value) {
    if (value is! List) return [];

    return value.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> _loadMaster() async {
    try {
      final results = await Future.wait([
        ApiService.instance.getBrands(),
        ApiService.instance.getCategories(),
        ApiService.instance.getModels(),
      ]);

      if (!mounted) return;

      final models = _asList(results[2].data['data']);

      setState(() {
        _brands = _asList(results[0].data['data']);
        _categories = _asList(results[1].data['data']);
        _models = models;

        // Saat edit: tentukan merek dari model yang sedang dipakai
        if (_modelId != null) {
          final current = models.where((m) => m['id'].toString() == _modelId);

          if (current.isNotEmpty) {
            _brandId = current.first['brand_id']?.toString();
            _categoryId ??= int.tryParse('${current.first['category_id']}');
          }
        }

        _loadingMaster = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadingMaster = false;
        _masterError = ApiService.errorMessage(error);
      });
    }
  }

  List<Map<String, dynamic>> get _filteredModels {
    return _models.where((m) {
      final okBrand = _brandId == null || m['brand_id'].toString() == _brandId;
      final okCategory =
          _categoryId == null || '${m['category_id']}' == '$_categoryId';

      return okBrand && okCategory;
    }).toList();
  }

  Future<String?> _askText(String title, String hint) async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text(title, style: AppText.display(20, weight: FontWeight.w600)),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    controller.dispose();

    return (result == null || result.isEmpty) ? null : result;
  }

  Future<void> _addBrand() async {
    final name = await _askText('Merek baru', 'Contoh: Toyota');

    if (name == null) return;

    try {
      final response = await ApiService.instance.createBrand(name);
      final brand = Map<String, dynamic>.from(response.data['data'] as Map);

      if (!mounted) return;

      setState(() {
        _brands = [..._brands, brand];
        _brandId = brand['id'].toString();
        _modelId = null;
      });
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Future<void> _addModel() async {
    if (_brandId == null || _categoryId == null) {
      showSnack(context, 'Pilih merek dan kategori terlebih dahulu', error: true);
      return;
    }

    final name = await _askText('Model baru', 'Contoh: Avanza 1.3 G');

    if (name == null) return;

    try {
      final response = await ApiService.instance.createModel(
        brandId: _brandId!,
        categoryId: _categoryId!,
        modelName: name,
      );

      final model = Map<String, dynamic>.from(response.data['data'] as Map);

      if (!mounted) return;

      setState(() {
        _models = [..._models, model];
        _modelId = model['id'].toString();
      });
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Future<void> _pickImages() async {
    final remaining = 10 - _existingImages.length - _newImages.length;

    if (remaining <= 0) {
      showSnack(context, 'Maksimal 10 foto per unit', error: true);
      return;
    }

    final files = await _picker.pickMultiImage(maxWidth: 2000, imageQuality: 88);

    if (files.isEmpty || !mounted) return;

    setState(() => _newImages.addAll(files.take(remaining)));
  }

  Future<void> _deleteExisting(VehicleImage image) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus foto?',
      message: 'Foto ini akan dihapus dari unit.',
      confirmLabel: 'Hapus',
      danger: true,
    );

    if (!ok || !mounted) return;

    try {
      await ApiService.instance.deleteVehicleImage(image.id);

      if (!mounted) return;

      _changed = true;
      setState(() => _existingImages.removeWhere((i) => i.id == image.id));
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Future<void> _setPrimary(VehicleImage image) async {
    try {
      await ApiService.instance.setPrimaryImage(image.id);

      if (!mounted) return;

      _changed = true;
      setState(() {
        _existingImages = _existingImages
            .map(
              (i) => VehicleImage(id: i.id, url: i.url, isPrimary: i.id == image.id),
            )
            .toList();
      });
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  String? _required(
    String? value,
    String label, {
    int? maxLength,
  }) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    if (maxLength != null && value.trim().length > maxLength) {
      return '$label maksimal $maxLength karakter';
    }

    return null;
  }

  String? _optionalInt(
    String? value,
    String label, {
    int? min,
    int? max,
  }) {
    if (value == null || value.trim().isEmpty) return null;

    final parsed = int.tryParse(value.trim());
    if (parsed == null) return '$label harus berupa bilangan bulat';
    if (min != null && parsed < min) return '$label minimal $min';
    if (max != null && parsed > max) return '$label maksimal $max';

    return null;
  }

  Object? _textOrNull(TextEditingController c) {
    final text = c.text.trim();

    return text.isEmpty ? null : text;
  }

  Object? _intOrNull(TextEditingController c) {
    final text = c.text.trim();

    return text.isEmpty ? null : int.tryParse(text);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_modelId == null) {
      showSnack(context, 'Pilih merek, kategori, dan model kendaraan', error: true);
      return;
    }

    final body = <String, dynamic>{
      'model_id': _modelId,
      'vehicle_code': _kode.text.trim(),
      'title': _judul.text.trim(),
      'year': int.parse(_tahun.text.trim()),
      'price': int.parse(_harga.text.trim()),
      'mileage': _intOrNull(_kilometer),
      'engine_capacity': _intOrNull(_mesinCc),
      'transmission': _selectedTransmisi,
      'fuel_type': _selectedBahanBakar,
      'color': _textOrNull(_warna),
      'engine_number': _textOrNull(_nomorMesin),
      'chassis_number': _textOrNull(_nomorRangka),
      'license_plate': _textOrNull(_plat),
      'description': _textOrNull(_deskripsi),
      'vehicle_condition': _kondisi,
      'is_featured': _unggulan,
    };

    setState(() => _saving = true);

    try {
      String vehicleId;

      if (_isEdit) {
        vehicleId = widget.kendaraan!.id!;

        // Kode unit tidak dikirim ulang jika tidak berubah (hindari cek duplikat)
        if (body['vehicle_code'] == widget.kendaraan!.kode) {
          body.remove('vehicle_code');
        }

        await ApiService.instance.updateVehicle(vehicleId, body);
      } else {
        final response = await ApiService.instance.createVehicle(body);
        vehicleId = response.data['data']['id'].toString();
      }

      _changed = true;

      String? imageError;

      if (_newImages.isNotEmpty) {
        try {
          await ApiService.instance.uploadVehicleImages(vehicleId, _newImages);
        } catch (error) {
          imageError = ApiService.errorMessage(error);
        }
      }

      if (!mounted) return;

      if (imageError != null) {
        showSnack(
          context,
          'Unit tersimpan, tetapi foto gagal diunggah: $imageError',
          error: true,
        );
      } else {
        showSnack(context, _isEdit ? 'Unit berhasil diperbarui' : 'Unit berhasil ditambahkan');
      }

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 12),
      child: SectionLabel(title),
    );
  }

  Widget _gap() => const SizedBox(height: 12);

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      dropdownColor: AppColors.surfaceElevated,
      decoration: InputDecoration(labelText: label),
      items: items,
      onChanged: onChanged,
    );
  }

  Widget _imageTile({
    required Widget image,
    required VoidCallback onDelete,
    VoidCallback? onPrimary,
    bool primary = false,
  }) {
    return Stack(
      children: [
        Positioned.fill(
          child: ClipRRect(borderRadius: BorderRadius.circular(4), child: image),
        ),
        if (primary)
          const Positioned(left: 4, top: 4, child: MicroBadge('Utama')),
        Positioned(
          right: 2,
          top: 2,
          child: InkWell(
            onTap: onDelete,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.canvas.withValues(alpha: 0.75),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close_rounded, size: 16),
            ),
          ),
        ),
        if (onPrimary != null && !primary)
          Positioned(
            left: 2,
            bottom: 2,
            child: InkWell(
              onTap: onPrimary,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.canvas.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text('Jadikan utama', style: AppText.body(10, color: AppColors.goldLight)),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final models = _filteredModels;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_isEdit ? 'Edit Unit' : 'Tambah Unit')),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.hairlineGold)),
            ),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
              onPressed: (_saving || _loadingMaster) ? null : _save,
              child: _saving
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.canvas),
                    )
                  : Text(_isEdit ? 'Simpan Perubahan' : 'Tambahkan Unit'),
                  ),
                ),
              ),
            ),
          ),
        ),
        body: _loadingMaster
            ? const Center(child: CircularProgressIndicator())
            : _masterError != null
            ? EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Data katalog gagal dimuat',
                message: _masterError,
                action: FilledButton(
                  onPressed: () {
                    setState(() {
                      _loadingMaster = true;
                      _masterError = null;
                    });
                    _loadMaster();
                  },
                  child: const Text('Coba Lagi'),
                ),
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _section('Foto unit (maks. 10)'),
                            SizedBox(
                              height: 110,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  InkWell(
                                    onTap: _pickImages,
                                    child: Container(
                                      width: 110,
                                      margin: const EdgeInsets.only(right: 10),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceElevated,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: AppColors.hairlineGoldStrong),
                                      ),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.add_photo_alternate_outlined, color: AppColors.gold),
                                          SizedBox(height: 6),
                                          Text('Tambah foto', style: AppText.body(13, weight: FontWeight.w600)),
                                        ],
                                      ),
                                    ),
                                  ),
                                  for (final image in _existingImages)
                                    Container(
                                      width: 110,
                                      margin: const EdgeInsets.only(right: 10),
                                      child: _imageTile(
                                        image: NetImage(image.url),
                                        primary: image.isPrimary,
                                        onPrimary: () => _setPrimary(image),
                                        onDelete: () => _deleteExisting(image),
                                      ),
                                    ),
                                  for (final file in _newImages)
                                    Container(
                                      width: 110,
                                      margin: const EdgeInsets.only(right: 10),
                                      child: _imageTile(
                                        image: FutureBuilder<Uint8List>(
                                          future: file.readAsBytes(),
                                          builder: (context, snapshot) {
                                            final bytes = snapshot.data;

                                            if (bytes == null) {
                                              return Container(color: AppColors.surfaceElevated);
                                            }

                                            return Image.memory(bytes, fit: BoxFit.cover);
                                          },
                                        ),
                                        onDelete: () => setState(() => _newImages.remove(file)),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (_newImages.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  '${_newImages.length} foto baru akan diunggah saat disimpan.',
                                  style: AppText.body(12, color: AppColors.textMuted),
                                ),
                              ),
                            _section('Identitas unit'),
                            _dropdown<String>(
                              label: 'Merek',
                              value: _brands.any((b) => b['id'].toString() == _brandId) ? _brandId : null,
                              items: [
                                for (final b in _brands)
                                  DropdownMenuItem(
                                    value: b['id'].toString(),
                                    child: Text(b['name']?.toString() ?? '-'),
                                  ),
                              ],
                              onChanged: (v) => setState(() {
                                _brandId = v;
                                _modelId = null;
                              }),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: _addBrand,
                                icon: const Icon(Icons.add_rounded, size: 16),
                                label: const Text('Merek baru'),
                              ),
                            ),
                            _dropdown<int>(
                              label: 'Kategori',
                              value: _categories.any((c) => c['id'] == _categoryId) ? _categoryId : null,
                              items: [
                                for (final c in _categories)
                                  DropdownMenuItem(
                                    value: int.tryParse('${c['id']}'),
                                    child: Text(c['name']?.toString() ?? '-'),
                                  ),
                              ],
                              onChanged: (v) => setState(() {
                                _categoryId = v;
                                _modelId = null;
                              }),
                            ),
                            _gap(),
                            _dropdown<String>(
                              label: 'Model',
                              value: models.any((m) => m['id'].toString() == _modelId) ? _modelId : null,
                              items: [
                                for (final m in models)
                                  DropdownMenuItem(
                                    value: m['id'].toString(),
                                    child: Text(m['model_name']?.toString() ?? '-'),
                                  ),
                              ],
                              onChanged: (v) => setState(() => _modelId = v),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: _addModel,
                                icon: const Icon(Icons.add_rounded, size: 16),
                                label: const Text('Model baru'),
                              ),
                            ),
                            TextFormField(
                              controller: _kode,
                              decoration: const InputDecoration(labelText: 'Kode unit'),
                              validator: (v) => _required(v, 'Kode unit', maxLength: 30),
                            ),
                            _gap(),
                            TextFormField(
                              controller: _judul,
                              decoration: const InputDecoration(
                                labelText: 'Nama / judul listing',
                                hintText: 'Contoh: Toyota Avanza 1.3 G 2022',
                              ),
                              validator: (v) => _required(v, 'Nama unit', maxLength: 150),
                            ),
                            _section('Harga & spesifikasi'),
                            TextFormField(
                              controller: _harga,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Harga (Rp)',
                                prefixText: 'Rp ',
                              ),
                              validator: (v) =>
                                  _required(v, 'Harga') ??
                                  _optionalInt(v, 'Harga', min: 1, max: 9999999999999),
                            ),
                            _gap(),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _tahun,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(labelText: 'Tahun'),
                                    validator: (v) =>
                                        _required(v, 'Tahun') ??
                                        _optionalInt(
                                          v,
                                          'Tahun',
                                          min: 1901,
                                          max: DateTime.now().year,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _kilometer,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(labelText: 'Kilometer'),
                                    validator: (v) => _optionalInt(v, 'Kilometer', min: 0, max: 4294967295),
                                  ),
                                ),
                              ],
                            ),
                            _gap(),
                            Row(
                              children: [
                                Expanded(
                                  child: _dropdown<String>(
                                    label: 'Transmisi',
                                    value: _transmisi.contains(_selectedTransmisi) ? _selectedTransmisi : null,
                                    items: [
                                      for (final t in _transmisi)
                                        DropdownMenuItem(value: t, child: Text(t)),
                                    ],
                                    onChanged: (v) => setState(() => _selectedTransmisi = v),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _dropdown<String>(
                                    label: 'Bahan bakar',
                                    value: _bahanBakar.contains(_selectedBahanBakar) ? _selectedBahanBakar : null,
                                    items: [
                                      for (final b in _bahanBakar)
                                        DropdownMenuItem(value: b, child: Text(b)),
                                    ],
                                    onChanged: (v) => setState(() => _selectedBahanBakar = v),
                                  ),
                                ),
                              ],
                            ),
                            _gap(),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _warna,
                                    decoration: const InputDecoration(labelText: 'Warna'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _mesinCc,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Kapasitas mesin',
                                      suffixText: 'cc',
                                    ),
                                    validator: (v) => _optionalInt(v, 'Kapasitas mesin', min: 0, max: 4294967295),
                                  ),
                                ),
                              ],
                            ),
                            _gap(),
                            _dropdown<String>(
                              label: 'Kondisi',
                              value: _kondisi,
                              items: [
                                for (final c in kKondisiKendaraan)
                                  DropdownMenuItem(value: c, child: Text(kondisiLabelOf(c))),
                              ],
                              onChanged: (v) => setState(() => _kondisi = v ?? 'good'),
                            ),
                            _section('Dokumen kendaraan (internal)'),
                            TextFormField(
                              controller: _plat,
                              textCapitalization: TextCapitalization.characters,
                              decoration: const InputDecoration(labelText: 'Plat nomor'),
                            ),
                            _gap(),
                            TextFormField(
                              controller: _nomorMesin,
                              decoration: const InputDecoration(labelText: 'Nomor mesin'),
                            ),
                            _gap(),
                            TextFormField(
                              controller: _nomorRangka,
                              decoration: const InputDecoration(labelText: 'Nomor rangka'),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Data ini hanya terlihat oleh admin dan owner.',
                                style: AppText.body(12, color: AppColors.textMuted),
                              ),
                            ),
                            _section('Deskripsi'),
                            TextFormField(
                              controller: _deskripsi,
                              minLines: 4,
                              maxLines: 8,
                              decoration: const InputDecoration(
                                hintText: 'Kondisi, riwayat servis, kelengkapan, dll.',
                              ),
                            ),
                            const SizedBox(height: 14),
                            SwitchListTile(
                              value: _unggulan,
                              onChanged: (v) => setState(() => _unggulan = v),
                              contentPadding: EdgeInsets.zero,
                              title: Text('Tampilkan sebagai unggulan', style: AppText.body(14)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

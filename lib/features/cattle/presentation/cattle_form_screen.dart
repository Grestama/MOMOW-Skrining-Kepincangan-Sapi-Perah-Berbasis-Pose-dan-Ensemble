import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/momow_components.dart';
import '../domain/cattle.dart';
import 'cattle_avatar.dart';

/// Screen 04 (Form) — Register or edit a cow with minimal farmer-friendly inputs.
class CattleFormScreen extends ConsumerStatefulWidget {
  const CattleFormScreen({
    super.key,
    this.cattleId,
    this.selectForScreening = false,
  });

  final String? cattleId;
  final bool selectForScreening;

  @override
  ConsumerState<CattleFormScreen> createState() => _CattleFormScreenState();
}

class _CattleFormScreenState extends ConsumerState<CattleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _customBreedCtrl = TextEditingController();

  static const _commonBreeds = [
    'Friesian Holstein',
    'Sapi Perah Persilangan',
    'Jersey',
    'Lainnya',
  ];

  String _selectedBreed = 'Friesian Holstein';
  String? _photoPath;
  bool _removePhoto = false;
  Cattle? _existing;
  bool _loadingExisting = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.cattleId != null) {
      _loadExisting();
    }
  }

  Future<void> _loadExisting() async {
    setState(() => _loadingExisting = true);
    final cow = await ref.read(cattleRepositoryProvider).getById(widget.cattleId!);
    if (!mounted) return;
    if (cow != null) {
      _existing = cow;
      _nameCtrl.text = cow.name;
      _tagCtrl.text = cow.tagNumber;
      if (cow.ageMonths != null) {
        _ageCtrl.text = '${cow.ageMonths}';
      }
      _notesCtrl.text = cow.notes ?? '';
      _photoPath = cow.photoPath;
      if (_commonBreeds.contains(cow.breed)) {
        _selectedBreed = cow.breed;
      } else {
        _selectedBreed = 'Lainnya';
        _customBreedCtrl.text = cow.breed;
      }
    }
    setState(() => _loadingExisting = false);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _tagCtrl.dispose();
    _ageCtrl.dispose();
    _notesCtrl.dispose();
    _customBreedCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1080,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() {
          _photoPath = picked.path;
          _removePhoto = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka foto saat ini. Coba lagi nanti.'),
        ),
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final breed = _selectedBreed == 'Lainnya' &&
              _customBreedCtrl.text.trim().isNotEmpty
          ? _customBreedCtrl.text.trim()
          : _selectedBreed;
      final parsedAge = int.tryParse(_ageCtrl.text.trim());

      final repo = ref.read(cattleRepositoryProvider);
      final Cattle savedCow;
      if (_existing != null) {
        savedCow = await repo.update(
          _existing!,
          name: _nameCtrl.text,
          tagNumber: _tagCtrl.text,
          newSourcePhotoPath: _photoPath,
          removePhoto: _removePhoto,
          breed: breed,
          ageMonths: parsedAge,
          notes: _notesCtrl.text,
        );
      } else {
        savedCow = await repo.create(
          name: _nameCtrl.text,
          tagNumber: _tagCtrl.text,
          sourcePhotoPath: _photoPath,
          breed: breed,
          ageMonths: parsedAge,
          notes: _notesCtrl.text,
        );
      }

      ref.invalidate(cattleListProvider);
      ref.invalidate(allCattleProvider);
      ref.invalidate(cattleDetailProvider(savedCow.id));
      ref.invalidate(herdSummaryProvider);

      if (widget.selectForScreening) {
        ref.read(screeningSessionProvider.notifier).selectCattle(savedCow);
      }

      if (!mounted) return;
      if (widget.selectForScreening) {
        context.pushReplacement('/examine/guide');
      } else {
        context.pop(savedCow);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.cattleId != null;

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      appBar: AppBar(
        title: Text(isEdit ? 'Ubah Data Sapi' : 'Tambah Sapi Baru'),
      ),
      body: _loadingExisting
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Column(
                          children: [
                            CattleAvatar(
                              name: _nameCtrl.text.isEmpty
                                  ? 'Sapi'
                                  : _nameCtrl.text,
                              photoPath: _removePhoto ? null : _photoPath,
                              size: 96,
                              radius: 28,
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _pickPhoto(ImageSource.camera),
                                  icon: const Icon(Icons.photo_camera_rounded,
                                      size: 18),
                                  label: const Text('Kamera'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _pickPhoto(ImageSource.gallery),
                                  icon: const Icon(Icons.photo_library_rounded,
                                      size: 18),
                                  label: const Text('Galeri'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Nama sapi *',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: Melati',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nama sapi wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Nomor identitas *',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _tagCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: SAPI-01 atau nomor eartag',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nomor identitas wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Jenis sapi',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _commonBreeds.map((breed) {
                          return ChoiceChip(
                            label: Text(breed),
                            selected: _selectedBreed == breed,
                            onSelected: (_) =>
                                setState(() => _selectedBreed = breed),
                          );
                        }).toList(),
                      ),
                      if (_selectedBreed == 'Lainnya') ...[
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _customBreedCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Tuliskan jenis sapi',
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        'Usia dalam bulan (opsional)',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: 'Kosongkan jika belum diketahui',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Catatan tambahan (opsional)',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _notesCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: Sedang masa laktasi atau kandang A2',
                        ),
                      ),
                      const SizedBox(height: 24),
                      MomowPrimaryButton(
                        label: widget.selectForScreening
                            ? 'Simpan & Lanjut Periksa'
                            : (isEdit ? 'Simpan Perubahan' : 'Simpan Data Sapi'),
                        icon: Icons.check_rounded,
                        isLoading: _saving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

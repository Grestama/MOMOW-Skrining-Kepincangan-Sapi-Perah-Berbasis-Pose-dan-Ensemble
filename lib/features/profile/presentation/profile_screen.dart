import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/momo_mascot.dart';
import '../../../core/widgets/momow_components.dart';
import '../../screening/data/model_config_loader.dart';

/// Screen 13 — Farmer profile, preferences, privacy, guide, about, and local reset.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _editProfileSheet() async {
    final current = ref.read(farmerProfileProvider);
    final farmerCtrl = TextEditingController(text: current.farmerName);
    final farmCtrl = TextEditingController(text: current.farmName);

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MomowColors.milkWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ubah Profil Peternak',
                style: Theme.of(ctx).textTheme.headlineSmall),
            const SizedBox(height: 14),
            TextField(
              controller: farmerCtrl,
              decoration: const InputDecoration(labelText: 'Nama peternak'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: farmCtrl,
              decoration: const InputDecoration(labelText: 'Nama peternakan'),
            ),
            const SizedBox(height: 18),
            MomowPrimaryButton(
              label: 'Simpan Profil',
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      await ref.read(farmerProfileProvider.notifier).updateProfile(
            farmerName: farmerCtrl.text.trim().isEmpty
                ? 'Sahabat Peternak'
                : farmerCtrl.text.trim(),
            farmName: farmCtrl.text.trim().isEmpty
                ? 'Peternakan Sapi Perah'
                : farmCtrl.text.trim(),
            notificationsEnabled: current.notificationsEnabled,
            reminderDays: current.reminderDays,
          );
    }
    farmerCtrl.dispose();
    farmCtrl.dispose();
  }

  Future<void> _openAboutDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tentang MOMOW'),
        content: const Text(
          'MOMOW — Every Step Matters.\n'
          'Versi 1.0.0\n\n'
          'Aplikasi pendamping skrining awal kesehatan langkah sapi perah untuk peternak Indonesia. '
          'Semua catatan ternak disimpan secara lokal di perangkat Anda.\n\n'
          'Catatan: Hasil MOMOW merupakan skrining awal, bukan diagnosis dokter hewan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _openPrivacyDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Privasi Data'),
        content: const Text(
          '• Data sapi, foto, video, dan riwayat pemeriksaan tersimpan secara lokal di perangkat ini.\n'
          '• MOMOW tidak mengunggah video Anda ke server eksternal tanpa izin.\n'
          '• Anda dapat menghapus rekaman, riwayat, atau mereset seluruh data lokal kapan saja.\n'
          '• Izin kamera hanya diminta saat Anda mengambil foto atau merekam video.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  Future<void> _openResearchSettingsSheet() async {
    final engine = ref.read(inferenceEngineProvider);
    final availability = await engine.validateAndLoad();
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MomowColors.milkWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Consumer(
        builder: (context, sheetRef, _) {
          final currentMode =
              sheetRef.watch(farmerProfileProvider).selectedModelMode;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pengaturan Model & Riset',
                    style: Theme.of(ctx).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  StatusBadge(
                    label: availability.isReady
                        ? 'Model ONNX Tervalidasi (${availability.validatedModels.join(", ")})'
                        : (availability.userMessage ?? 'Model belum tersedia'),
                    tone: availability.isReady
                        ? StatusTone.normal
                        : StatusTone.attention,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Pilih konfigurasi model skrining (untuk demonstrasi dan validasi riset):',
                    style: Theme.of(ctx).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  RadioGroup<ModelSelectionMode>(
                    groupValue: currentMode,
                    onChanged: (val) async {
                      if (val == null) return;
                      await sheetRef
                          .read(farmerProfileProvider.notifier)
                          .updateModelMode(val);
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: ModelSelectionMode.values
                          .map(
                            (mode) => RadioListTile<ModelSelectionMode>(
                              value: mode,
                              title: Text(mode.researchLabel),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  MomowPrimaryButton(
                    label: 'Buka Kamera / Mode Demonstrasi',
                    icon: Icons.science_rounded,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      context.push('/examine/camera');
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(farmerProfileProvider);

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Text(
              'Profil & Pengaturan',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 14),
            MomowCard(
              color: MomowColors.sunnyYellowSoft,
              borderColor: Colors.transparent,
              child: Row(
                children: [
                  const MomoMascot(
                    expression: MomoExpression.welcoming,
                    size: 72,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.farmerName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          profile.farmName,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: MomowColors.darkForest),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ubah profil',
                    onPressed: _editProfileSheet,
                    icon: const Icon(Icons.edit_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MomowCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    secondary: const Icon(
                      Icons.notifications_active_rounded,
                      color: MomowColors.meadowGreen,
                    ),
                    title: const Text('Pengaturan notifikasi'),
                    subtitle: const Text(
                      'Pengingat pemeriksaan berkala setiap minggu',
                    ),
                    value: profile.notificationsEnabled,
                    onChanged: (enabled) {
                      ref.read(farmerProfileProvider.notifier).updateProfile(
                            farmerName: profile.farmerName,
                            farmName: profile.farmName,
                            notificationsEnabled: enabled,
                            reminderDays: profile.reminderDays,
                          );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    minVerticalPadding: 14,
                    leading: const Icon(
                      Icons.menu_book_rounded,
                      color: MomowColors.infoBlue,
                    ),
                    title: const Text('Panduan penggunaan'),
                    subtitle: const Text('Cara merekam langkah sapi yang benar'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/examine/guide'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    minVerticalPadding: 14,
                    leading: const Icon(
                      Icons.shield_rounded,
                      color: MomowColors.meadowGreen,
                    ),
                    title: const Text('Privasi data'),
                    subtitle: const Text('Penyimpanan lokal dan kendali data'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _openPrivacyDialog,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    minVerticalPadding: 14,
                    leading: const Icon(
                      Icons.info_outline_rounded,
                      color: MomowColors.darkForest,
                    ),
                    title: const Text('Tentang MOMOW'),
                    subtitle: const Text('Every Step Matters • Versi 1.0.0'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _openAboutDialog,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    minVerticalPadding: 14,
                    leading: const Icon(
                      Icons.tune_rounded,
                      color: MomowColors.secondaryText,
                    ),
                    title: const Text('Mode Demonstrasi & Validasi'),
                    subtitle: const Text(
                      'Pengaturan uji riset untuk demonstrasi',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _openResearchSettingsSheet,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MomowCard(
              color: MomowColors.concernCoralBg,
              borderColor: Colors.transparent,
              onTap: () async {
                final ok = await showConfirmActionDialog(
                  context,
                  title: 'Reset Data Lokal?',
                  message:
                      'Seluruh data sapi, foto, rekaman video, dan riwayat pemeriksaan di perangkat ini akan dihapus permanen.',
                  confirmLabel: 'Ya, Reset Semua',
                );
                if (!ok) return;
                await ref
                    .read(farmerProfileProvider.notifier)
                    .resetAllLocalData();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Semua data lokal telah dibersihkan.'),
                  ),
                );
              },
              child: Row(
                children: [
                  const Icon(
                    Icons.delete_forever_rounded,
                    color: MomowColors.concernCoral,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Reset data lokal',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: MomowColors.concernCoral,
                                  ),
                        ),
                        Text(
                          'Hapus seluruh catatan sapi dan riwayat dari perangkat',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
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
}

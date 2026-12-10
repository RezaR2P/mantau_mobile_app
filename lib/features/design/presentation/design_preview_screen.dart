import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/group_panel.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/live_indicator.dart';
import '../../../core/widgets/metric_text.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_dot.dart';

/// Galeri token dan komponen, hanya untuk pengembangan.
/// Daftarkan rute `/design` di router (lihat catatan Fase 1); di rilis
/// layar ini menampilkan kotak kosong.
class DesignPreviewScreen extends StatefulWidget {
  const DesignPreviewScreen({super.key});

  @override
  State<DesignPreviewScreen> createState() => _DesignPreviewScreenState();
}

class _DesignPreviewScreenState extends State<DesignPreviewScreen> {
  bool _switch = true;
  int _nav = 0;
  int _chip = 0;

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('Galeri desain')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.md, 0, AppSpacing.md, AppSpacing.xl),
        children: [
          const SectionHeader('LOGO (HANYA LOGIN / SPLASH)'),
          const GroupPanel(children: [
            Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(child: BrandLogo(width: 200)),
            ),
          ]),
          const SectionHeader('WARNA'),
          const _Swatches(),
          const SectionHeader('HURUF'),
          GroupPanel(children: [
            _sample('Judul 22 / 700', AppText.title),
            _sample('Heading 17 / 700', AppText.heading),
            _sample('Isi 14 / 400, teks biasa', AppText.body),
            _sample('Isi tebal 14 / 600', AppText.bodyStrong),
            _sample('Keterangan 12 / 400', AppText.caption),
            const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  MetricText('62', unit: 'km/j', large: true),
                  SizedBox(width: AppSpacing.lg),
                  MetricText('B 1234 XYZ'),
                ],
              ),
            ),
          ]),
          const SectionHeader('INDIKATOR DATA'),
          const GroupPanel(children: [
            Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Wrap(spacing: 20, runSpacing: 10, children: [
                LiveIndicator(mode: LiveMode.live),
                LiveIndicator(mode: LiveMode.polling),
                LiveIndicator(mode: LiveMode.offline),
              ]),
            ),
          ]),
          const SectionHeader('STATUS'),
          GroupPanel(children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Wrap(spacing: 20, runSpacing: 10, children: [
                for (final s in ['active', 'idle', 'offline', 'alert'])
                  StatusDot.forStatus(s),
              ]),
            ),
          ]),
          const SectionHeader('KENDARAAN'),
          GroupPanel(dividerIndent: 52, children: [
            AppListRow(
              icon: PhosphorIconsRegular.car,
              title: 'Avanza Hitam',
              subtitle: 'B 1234 XYZ · 2 menit lalu',
              trailing: const Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  MetricText('62', unit: 'km/j'),
                  SizedBox(height: 3),
                  StatusDot(color: AppColors.moving, label: 'Bergerak'),
                ],
              ),
              showChevron: true,
              onTap: () {},
            ),
            AppListRow(
              icon: PhosphorIconsRegular.motorcycle,
              title: 'Vario Merah',
              subtitle: 'D 5678 ABC · 14 menit lalu',
              trailing: const StatusDot(color: AppColors.idle, label: 'Diam'),
              showChevron: true,
              onTap: () {},
            ),
            AppListRow(
              icon: PhosphorIconsRegular.truck,
              title: 'Pickup Operasional',
              subtitle: 'F 9012 DEF · kemarin',
              trailing:
                  const StatusDot(color: AppColors.offline, label: 'Offline'),
              showChevron: true,
              onTap: () {},
            ),
          ]),
          const SectionHeader('DETAIL'),
          const GroupPanel(children: [
            KeyValueRow('Kecepatan', '62 km/j'),
            KeyValueRow('Koordinat', '-6.20881, 106.84560'),
            KeyValueRow('Perangkat', 'MNT-001'),
          ]),
          const SectionHeader('TOMBOL'),
          Column(
            children: [
              FilledButton(onPressed: () {}, child: const Text('Masuk')),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(onPressed: () {}, child: const Text('Tambah kendaraan')),
              const SizedBox(height: AppSpacing.sm),
              TextButton(onPressed: () {}, child: const Text('Lupa kata sandi')),
              const SizedBox(height: AppSpacing.sm),
              const FilledButton(onPressed: null, child: Text('Nonaktif')),
            ],
          ),
          const SectionHeader('INPUT'),
          const Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  hintText: 'Surel',
                  prefixIcon: Icon(PhosphorIconsRegular.envelopeSimple, size: 20),
                ),
              ),
              SizedBox(height: AppSpacing.sm),
              TextField(
                obscureText: true,
                decoration: InputDecoration(
                  hintText: 'Kata sandi',
                  prefixIcon: Icon(PhosphorIconsRegular.lock, size: 20),
                ),
              ),
              SizedBox(height: AppSpacing.sm),
              TextField(
                decoration: InputDecoration(
                  hintText: 'Dengan galat',
                  errorText: 'Serial tidak ditemukan',
                ),
              ),
            ],
          ),
          const SectionHeader('KONTROL'),
          GroupPanel(children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              child: Row(
                children: [
                  const Expanded(
                      child: Text('Notifikasi masuk area', style: AppText.body)),
                  Switch(
                      value: _switch,
                      onChanged: (v) => setState(() => _switch = v)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Wrap(spacing: 8, children: [
                for (var i = 0; i < 3; i++)
                  ChoiceChip(
                    label: Text(['Semua', 'Bergerak', 'Offline'][i]),
                    selected: _chip == i,
                    onSelected: (_) => setState(() => _chip = i),
                  ),
              ]),
            ),
          ]),
          const SectionHeader('NAVIGASI'),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: DecoratedBox(
              decoration:
                  BoxDecoration(border: Border.all(color: AppColors.line)),
              child: AppBottomNav(
                currentIndex: _nav,
                onTap: (i) => setState(() => _nav = i),
                items: const [
                  AppNavItem(
                      label: 'Beranda',
                      icon: PhosphorIconsRegular.house,
                      activeIcon: PhosphorIconsFill.house),
                  AppNavItem(
                      label: 'Peta',
                      icon: PhosphorIconsRegular.mapTrifold,
                      activeIcon: PhosphorIconsFill.mapTrifold),
                  AppNavItem(
                      label: 'Kendaraan',
                      icon: PhosphorIconsRegular.car,
                      activeIcon: PhosphorIconsFill.car),
                  AppNavItem(
                      label: 'Notifikasi',
                      icon: PhosphorIconsRegular.bell,
                      activeIcon: PhosphorIconsFill.bell,
                      badge: 3),
                  AppNavItem(
                      label: 'Profil',
                      icon: PhosphorIconsRegular.user,
                      activeIcon: PhosphorIconsFill.user),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sample(String text, TextStyle style) => Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: 10),
        child: Align(
            alignment: Alignment.centerLeft, child: Text(text, style: style)),
      );
}

class _Swatches extends StatelessWidget {
  const _Swatches();

  @override
  Widget build(BuildContext context) {
    const items = <(String, Color)>[
      ('paper', AppColors.paper),
      ('panel', AppColors.panel),
      ('line', AppColors.line),
      ('ink', AppColors.ink),
      ('ink2', AppColors.ink2),
      ('ink3', AppColors.ink3),
      ('accent', AppColors.accent),
      ('accentSoft', AppColors.accentSoft),
      ('moving', AppColors.moving),
      ('idle', AppColors.idle),
      ('offline', AppColors.offline),
      ('alert', AppColors.alert),
    ];
    return GroupPanel(children: [
      Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (name, color) in items)
              SizedBox(
                width: 72,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.line),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(name, style: AppText.caption),
                  ],
                ),
              ),
          ],
        ),
      ),
    ]);
  }
}

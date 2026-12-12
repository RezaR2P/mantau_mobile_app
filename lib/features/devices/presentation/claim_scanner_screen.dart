import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/claim_code.dart';

/// Memindai QR klaim dan mengembalikan [ClaimCode] lewat Navigator.pop.
/// Dibuka dengan Navigator.push agar tidak perlu rute baru.
class ClaimScannerScreen extends StatefulWidget {
  const ClaimScannerScreen({super.key});

  @override
  State<ClaimScannerScreen> createState() => _ClaimScannerScreenState();
}

class _ClaimScannerScreenState extends State<ClaimScannerScreen> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  String? _message;
  Timer? _messageTimer;
  bool _done = false;

  @override
  void dispose() {
    _messageTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;

    for (final barcode in capture.barcodes) {
      final code = parseClaimCode(barcode.rawValue);
      if (code != null) {
        _done = true;
        Navigator.of(context).pop(code);
        return;
      }
    }

    // QR lain (bukan dari skrip provisioning): beri tahu, lalu hilangkan
    setState(() => _message = 'QR ini bukan kode klaim perangkat Mantau');
    _messageTimer?.cancel();
    _messageTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _message = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Pindai QR perangkat'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          // Bingkai pemandu di tengah layar
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
          // Kamera gagal dibuka (izin ditolak atau tidak ada kamera)
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              if (state.error == null) return const SizedBox.shrink();
              return Container(
                color: Colors.black,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'Kamera tidak bisa dipakai. Izinkan akses kamera di '
                  'pengaturan, atau isi nomor seri dan kunci secara manual.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: Colors.white),
                ),
              );
            },
          ),
          Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: AppSpacing.xl,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_message != null)
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.alert,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                      child: Text(
                        _message!,
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(color: Colors.white),
                      ),
                    ),
                  Text(
                    'Arahkan kamera ke QR yang dibuat oleh provision.sh',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

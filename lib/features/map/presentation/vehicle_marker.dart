import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/plate_badge.dart';
import '../../vehicles/domain/vehicle.dart';
import '../../vehicles/presentation/status_pill.dart';
import '../../vehicles/presentation/vehicle_type_icon.dart';

/// Offline memakai abu-abu yang lebih gelap dari titik status di daftar,
/// supaya penanda tetap jelas di atas peta tanpa menyilaukan.
Color _markerColor(VehicleStatus status) =>
    status == VehicleStatus.offline ? AppColors.ink3 : status.color;

/// Penanda kendaraan di peta: lingkaran warna status dengan cincin putih,
/// datar tanpa bayangan. Yang terpilih lebih besar, bercincin aksen, dan
/// berlabel plat. Panah kecil di tepi lingkaran menunjukkan arah hadap
/// (heading) bila datanya ada dan kendaraan tidak offline.
class VehicleMarker extends StatelessWidget {
  const VehicleMarker({
    super.key,
    required this.vehicle,
    required this.isSelected,
    required this.onTap,
  });

  final Vehicle vehicle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = isSelected ? 50.0 : 40.0;
    final heading = vehicle.status == VehicleStatus.offline
        ? null
        : vehicle.location?.heading;

    final circle = Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: _markerColor(vehicle.status),
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? AppColors.accent : AppColors.panel,
              width: 3,
            ),
          ),
          child: Icon(
            vehicle.type.icon,
            size: isSelected ? 24 : 20,
            color: AppColors.onAccent,
          ),
        ),
        if (heading != null)
          // Panah arah: 0 derajat = utara, searah jarum jam.
          TweenAnimationBuilder<double>(
            tween: Tween(end: heading),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOut,
            builder: (context, degrees, child) =>
                Transform.rotate(angle: degrees * math.pi / 180, child: child),
            child: SizedBox(
              width: size + 14,
              height: size + 14,
              child: Align(
                alignment: Alignment.topCenter,
                child: CustomPaint(
                  size: const Size(12, 9),
                  painter: _HeadingArrowPainter(
                    color: _markerColor(vehicle.status),
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return Semantics(
      button: true,
      label: '${vehicle.name}, ${vehicle.plateNumber}, ${vehicle.status.label}',
      child: GestureDetector(
        onTap: onTap,
        child: Center(
          child: isSelected
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PlateBadge(vehicle.plateNumber, compact: true),
                    const SizedBox(height: 4),
                    circle,
                  ],
                )
              : circle,
        ),
      ),
    );
  }
}

class _HeadingArrowPainter extends CustomPainter {
  const _HeadingArrowPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    // Cincin putih tipis agar panah terbaca di atas tile terang.
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.panel
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_HeadingArrowPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Lapisan penanda satu kendaraan yang posisinya berinterpolasi halus
/// antar pembaruan realtime/polling, bukan melompat.
class AnimatedVehicleMarkerLayer extends StatefulWidget {
  const AnimatedVehicleMarkerLayer({
    super.key,
    required this.vehicle,
    required this.isSelected,
    required this.onTap,
  });

  final Vehicle vehicle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<AnimatedVehicleMarkerLayer> createState() =>
      _AnimatedVehicleMarkerLayerState();
}

class _AnimatedVehicleMarkerLayerState extends State<AnimatedVehicleMarkerLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late LatLng _from = _pointOf(widget.vehicle);
  late LatLng _to = _from;

  static LatLng _pointOf(Vehicle vehicle) =>
      LatLng(vehicle.location!.latitude, vehicle.location!.longitude);

  LatLng get _current {
    final t = Curves.easeOut.transform(_controller.value);
    return LatLng(
      _from.latitude + (_to.latitude - _from.latitude) * t,
      _from.longitude + (_to.longitude - _from.longitude) * t,
    );
  }

  @override
  void didUpdateWidget(AnimatedVehicleMarkerLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = _pointOf(widget.vehicle);
    if (next.latitude == _to.latitude && next.longitude == _to.longitude) {
      return;
    }
    _from = _current;
    _to = next;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => MarkerLayer(
        markers: [
          Marker(
            point: _current,
            width: widget.isSelected ? 110 : 64,
            height: widget.isSelected ? 92 : 64,
            alignment: Alignment.center,
            child: VehicleMarker(
              vehicle: widget.vehicle,
              isSelected: widget.isSelected,
              onTap: widget.onTap,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;

/// Basemap OpenFreeMap gaya Liberty: vector tile berwarna dengan jalan
/// dan label tegas, mirip rasa Google Maps, gratis tanpa API key.
/// Atribusi wajib: lihat mapAttribution().
const _libertyStyleUrl = 'https://tiles.openfreemap.org/styles/liberty';

/// Style dimuat sekali dan dipakai bersama semua peta di app.
/// Tidak di-dispose karena umurnya sepanjang app.
Future<vt.Style>? _styleFuture;

Future<vt.Style> _loadStyle() =>
    _styleFuture ??= vt.StyleReader(uri: _libertyStyleUrl).read();

/// Layer basemap untuk semua peta Mantau. Selama style vector belum
/// termuat (atau gagal dimuat, mis. offline saat pertama kali), peta
/// memakai tile raster OpenStreetMap standar sebagai cadangan supaya
/// tidak pernah kosong.
Widget mantauTileLayer() => const _MantauTileLayer();

class _MantauTileLayer extends StatelessWidget {
  const _MantauTileLayer();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<vt.Style>(
      future: _loadStyle(),
      builder: (context, snapshot) {
        final style = snapshot.data;
        if (style == null) {
          return TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'me.ezaa.mantau',
          );
        }
        return vt.VectorTileLayer(
          theme: style.theme,
          tileProviders: style.providers,
          rasterSources: style.rasterSources,
          sprites: style.sprites,
          glyphs: style.glyphs,
        );
      },
    );
  }
}

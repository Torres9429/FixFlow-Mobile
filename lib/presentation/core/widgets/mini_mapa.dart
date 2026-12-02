import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Minimapa de solo lectura con el punto de la incidencia (design.md §5, §7).
///
/// Se usa dentro de listas con scroll en B4 (revisión de reporte) y C2/D2/E4
/// (detalle de incidencia); por eso desactiva gestos y usa lite mode en Android.
class MiniMapa extends StatefulWidget {
  const MiniMapa({
    super.key,
    required this.latitud,
    required this.longitud,
    this.alto = 160,
    this.zoom = 16,
  });

  final double latitud;
  final double longitud;
  final double alto;
  final double zoom;

  @override
  State<MiniMapa> createState() => _MiniMapaState();
}

class _MiniMapaState extends State<MiniMapa> {
  GoogleMapController? _controller;

  LatLng get _destino => LatLng(widget.latitud, widget.longitud);

  @override
  void didUpdateWidget(MiniMapa oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.latitud != widget.latitud || oldWidget.longitud != widget.longitud) {
      _controller?.moveCamera(CameraUpdate.newLatLng(_destino));
    }
  }

  @override
  void dispose() {
    _controller = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: SizedBox(
        height: widget.alto,
        width: double.infinity,
        child: DecoratedBox(
          decoration: const BoxDecoration(color: AppColors.surfaceMuted),
          child: GoogleMap(
            key: const Key('mini_mapa_google'),
            initialCameraPosition: CameraPosition(target: _destino, zoom: widget.zoom),
            markers: {
              Marker(
                markerId: const MarkerId('incidencia'),
                position: _destino,
              ),
            },
            liteModeEnabled: defaultTargetPlatform == TargetPlatform.android,
            compassEnabled: false,
            mapToolbarEnabled: false,
            myLocationButtonEnabled: false,
            myLocationEnabled: false,
            zoomControlsEnabled: false,
            scrollGesturesEnabled: false,
            zoomGesturesEnabled: false,
            rotateGesturesEnabled: false,
            tiltGesturesEnabled: false,
            onMapCreated: (controller) => _controller = controller,
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/l10n.dart';
import 'maps_loader_stub.dart' if (dart.library.js_interop) 'maps_loader_web.dart';

/// Set once at start-up. False means "show a message instead of a map".
bool mapsAvailable = false;

Future<void> initMaps() async => mapsAvailable = await loadMapsScript(AppConfig.mapsKey);

/// Builds the map only when Google Maps is usable, so there is never a red error box.
class MapGuard extends StatelessWidget {
  const MapGuard({super.key, required this.builder, this.message});
  final WidgetBuilder builder;
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (mapsAvailable) return builder(context);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      alignment: Alignment.center,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.map_outlined, size: 40, color: AppColors.textGrey),
          const SizedBox(height: 8),
          Text(
            message ?? 'Map is not available. A Google Maps key has not been set up.'.tr,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textGrey),
          ),
        ]),
      ),
    );
  }
}

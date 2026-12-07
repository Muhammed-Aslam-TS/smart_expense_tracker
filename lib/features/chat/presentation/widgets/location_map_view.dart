import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/models/chat_models.dart';
import '../../../../core/theme/antigravity_colors.dart';
import '../providers/chat_providers.dart';

/// Embedded OpenStreetMap preview card rendered inside a chat message bubble
/// for Current Location and Live Location messages.
class InlineLocationMapCard extends StatelessWidget {
  const InlineLocationMapCard({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.title,
    required this.isLive,
    required this.onTap,
  });

  final double latitude;
  final double longitude;
  final String title;
  final bool isLive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final target = LatLng(latitude, longitude);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 240,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: theme.colorScheme.surface,
          border: Border.all(color: theme.colorScheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 130,
              child: IgnorePointer(
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: target,
                    initialZoom: 15,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.antigravity.expensetracker',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: target,
                          width: 36,
                          height: 36,
                          child: Icon(
                            Icons.location_pin,
                            size: 36,
                            color: isLive
                                ? AppColors.incomeGreen
                                : theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Icon(
                    isLive ? Icons.sensors_rounded : Icons.location_on_rounded,
                    size: 16,
                    color: isLive
                        ? AppColors.incomeGreen
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}',
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.open_in_full_rounded, size: 14),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen interactive OpenStreetMap view showing a pinned location
/// and all active live-sharing participants in [roomId].
class LiveMapScreen extends ConsumerStatefulWidget {
  const LiveMapScreen({
    super.key,
    required this.roomId,
    required this.roomTitle,
    required this.initialLatitude,
    required this.initialLongitude,
  });

  final String roomId;
  final String roomTitle;
  final double initialLatitude;
  final double initialLongitude;

  @override
  ConsumerState<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends ConsumerState<LiveMapScreen> {
  final MapController _mapController = MapController();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final liveAsync = ref.watch(liveLocationsProvider(widget.roomId));
    final liveEntries = liveAsync.valueOrNull ?? const <LiveLocationEntry>[];
    final initialCenter = LatLng(widget.initialLatitude, widget.initialLongitude);

    final markers = <Marker>[
      if (liveEntries.isEmpty)
        Marker(
          point: initialCenter,
          width: 44,
          height: 44,
          child: Icon(
            Icons.location_pin,
            size: 42,
            color: theme.colorScheme.primary,
          ),
        )
      else
        for (final entry in liveEntries)
          Marker(
            point: LatLng(entry.latitude, entry.longitude),
            width: 110,
            height: 64,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.incomeGreen,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    entry.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Icon(
                  Icons.location_pin,
                  size: 32,
                  color: AppColors.incomeGreen,
                ),
              ],
            ),
          ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.roomTitle} · Map'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final target = liveEntries.isNotEmpty
              ? LatLng(liveEntries.first.latitude, liveEntries.first.longitude)
              : initialCenter;
          _mapController.move(target, 15);
        },
        child: const Icon(Icons.my_location_rounded),
      ),
      body: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: initialCenter,
          initialZoom: 15,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.antigravity.expensetracker',
          ),
          MarkerLayer(markers: markers),
        ],
      ),
    );
  }
}

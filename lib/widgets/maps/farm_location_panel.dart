import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/validators.dart';
import '../../core/utils/messages.dart';
import '../../services/location/farm_location.dart';
import '../common/farm_photos.dart';

const _mapKey = String.fromEnvironment('MAPTILER_API_KEY');

Future<void> openFarmMap(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  final text = AppLocalizations.of(context);
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank');
    if (!opened && context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(text.mapOpenFailed)));
    }
  } catch (_) {
    if (context.mounted) messenger.showSnackBar(SnackBar(content: Text(text.mapOpenFailed)));
  }
}

typedef LocateFarm = Future<FarmCoordinates> Function();

/// Location permission is requested only when explicitly tapped, never on startup.
Future<FarmCoordinates> locateFarm() async {
  if (!kIsWeb) {
    if (!await Geolocator.isLocationServiceEnabled()) throw const _LocationFailure(false);
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      throw const _LocationFailure(true);
    }
  }
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
  );
  final point = FarmCoordinates.fromValues(position.latitude, position.longitude);
  if (point == null) throw const _LocationFailure(false);
  return point;
}

class _LocationFailure implements Exception {
  const _LocationFailure(this.permission);
  final bool permission;
}

class FarmLocationEditor extends StatefulWidget {
  const FarmLocationEditor({
    super.key, required this.latitude, required this.longitude, required this.searchQuery,
    this.locate = locateFarm,
  });
  final TextEditingController latitude;
  final TextEditingController longitude;
  final String Function() searchQuery;
  final LocateFarm locate;

  @override
  FarmLocationEditorState createState() => FarmLocationEditorState();
}

class FarmLocationEditorState extends State<FarmLocationEditor> {
  final _paste = TextEditingController();
  bool _locating = false;
  bool _manual = false;
  String? _error;

  FarmCoordinates? get _point => FarmCoordinates.parse(widget.latitude.text, widget.longitude.text);

  @override
  void dispose() {
    _paste.dispose();
    super.dispose();
  }

  void _select(FarmCoordinates point) {
    _paste.clear();
    widget.latitude.text = point.latitude.toStringAsFixed(6);
    widget.longitude.text = point.longitude.toStringAsFixed(6);
    setState(() => _error = null);
  }

  Future<void> _getLocation() async {
    if (_locating) return;
    final text = AppLocalizations.of(context);
    setState(() { _locating = true; _error = null; });
    try {
      final point = await widget.locate();
      if (mounted) _select(point);
    } catch (error) {
      if (mounted) setState(() {
        _error = error is _LocationFailure && error.permission
            ? text.locationPermission : text.locationUnavailable;
      });
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  // Save must apply a pending paste and must not race an outstanding GPS request.
  bool prepareForSave() {
    if (_locating) {
      setState(() => _error = AppLocalizations.of(context).locationWait);
      return false;
    }
    if (_paste.text.trim().isNotEmpty && !_pasteCoordinates()) return false;
    if ((widget.latitude.text.trim().isNotEmpty || widget.longitude.text.trim().isNotEmpty) && _point == null) {
      setState(() { _manual = true; _error = AppLocalizations.of(context).locationInvalid; });
      return false;
    }
    return true;
  }

  bool _pasteCoordinates() {
    final point = FarmCoordinates.parsePair(_paste.text);
    if (point != null) {
      _select(point);
      _paste.clear();
      return true;
    }
    setState(() => _error = AppLocalizations.of(context).locationInvalid);
    return false;
  }

  String? _validate(String? value, bool latitude) {
    final text = AppLocalizations.of(context);
    final other = latitude ? widget.longitude.text : widget.latitude.text;
    if ((value ?? '').trim().isEmpty != other.trim().isEmpty) {
      return text.coordinatePairRequired;
    }
    return text.validation(Validators.optionalRange(value, latitude ? 90 : 180));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _LocationPhoto(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: AnimatedBuilder(
              animation: Listenable.merge([widget.latitude, widget.longitude]),
              builder: (context, _) {
                final point = _point;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(text.farmLocation, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 5),
                    Text(text.locationDescription, style: TextStyle(color: colors.onSurfaceVariant)),
                    const SizedBox(height: 12),
                    if (point != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(12)),
                        child: Row(children: [
                          Icon(Icons.location_on_outlined, color: colors.onPrimaryContainer),
                          const SizedBox(width: 10),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(text.locationDraft, style: TextStyle(fontWeight: FontWeight.w700, color: colors.onPrimaryContainer)),
                            Text(point.display, style: TextStyle(color: colors.onPrimaryContainer)),
                          ])),
                          IconButton(
                            tooltip: text.copyCoordinates,
                            onPressed: () => _copy(context, point),
                            icon: const Icon(Icons.copy_outlined, size: 18),
                          ),
                        ]),
                      ),
                    if (point != null) const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const ValueKey('locate-farm'),
                      onPressed: _locating ? null : _getLocation,
                      icon: _locating ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.my_location),
                      label: Text(_locating ? text.locating : text.useCurrentLocation),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const ValueKey('farm-satellite'),
                      onPressed: () => openFarmMap(context, point?.satelliteUrl ?? farmSearchUrl(widget.searchQuery())),
                      icon: const Icon(Icons.satellite_alt_outlined),
                      label: Text(point == null ? text.openMapSearch : text.openSatellite),
                    ),
                    if (point != null && _mapKey.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final chosen = await showDialog<FarmCoordinates>(
                            context: context,
                            builder: (_) => _SatellitePreview(initial: point, keyValue: _mapKey, editable: true),
                          );
                          if (chosen != null && mounted) _select(chosen);
                        },
                        icon: const Icon(Icons.map_outlined),
                        label: Text(text.viewSatellite),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(text.satelliteHelp, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                    const SizedBox(height: 10),
                    TextField(
                      key: const ValueKey("farm-coordinate-paste"),
                      controller: _paste,
                      decoration: InputDecoration(
                        labelText: text.locationInputHint,
                      ),
                      onSubmitted: (_) => _pasteCoordinates(),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _locating ? null : _pasteCoordinates,
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(text.locationUseCoordinates),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => _manual = !_manual),
                      icon: Icon(_manual ? Icons.expand_less : Icons.expand_more),
                      label: Text(text.editLocation),
                    ),
                    // Keep validation active even when manual fields are collapsed.
                    Offstage(
                      offstage: !_manual,
                      child: Column(
                        children: [
                          TextFormField(
                            key: const ValueKey('farm-latitude'),
                            controller: widget.latitude,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                            validator: (v) => _validate(v, true),
                            decoration: InputDecoration(labelText: text.latitude),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            key: const ValueKey('farm-longitude'),
                            controller: widget.longitude,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                            validator: (v) => _validate(v, false),
                            decoration: InputDecoration(labelText: text.longitude),
                          ),
                        ],
                      ),
                    ),
                    if ((widget.latitude.text.trim().isNotEmpty || widget.longitude.text.trim().isNotEmpty) && point == null)
                      Padding(padding: const EdgeInsets.only(top: 6), child: Text(text.locationInvalid, style: TextStyle(color: colors.error))),
                    if (_error != null)
                      Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: TextStyle(color: colors.error))),
                    const SizedBox(height: 8),
                    Text(text.locationAccuracy, style: Theme.of(context).textTheme.bodySmall),
                    Text(text.locationPrivacy, style: Theme.of(context).textTheme.bodySmall),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _copy(BuildContext context, FarmCoordinates point) async {
  final messenger = ScaffoldMessenger.of(context);
  final text = AppLocalizations.of(context);
  await Clipboard.setData(ClipboardData(text: point.display));
  if (context.mounted) messenger.showSnackBar(SnackBar(content: Text(text.coordinatesCopied)));
}

class _LocationPhoto extends StatelessWidget {
  const _LocationPhoto();
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const FarmPhoto(FarmPhotos.aerial, width: double.infinity, height: 140, radius: 0),
        PositionedDirectional(
          bottom: 8, start: 8, end: 8,
          child: Text(AppLocalizations.of(context).mapIllustration,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, color: Colors.white, backgroundColor: Color(0xBB142C22)),
          ),
        ),
      ],
    );
  }
}

/// Read-only farm detail for saved coordinates. No external request on build.
class FarmLocationSummary extends StatelessWidget {
  const FarmLocationSummary({super.key, this.point, required this.onEdit});
  final FarmCoordinates? point;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const _LocationPhoto(),
        Padding(
          padding: const EdgeInsets.all(15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(text.farmLocation, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(point?.display ?? text.locationNotSet),
            const SizedBox(height: 12),
            if (point != null) ...[
              FilledButton.icon(
                onPressed: () => openFarmMap(context, point!.satelliteUrl),
                icon: const Icon(Icons.satellite_alt_outlined), label: Text(text.openSatellite),
              ),
              if (_mapKey.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => showDialog<FarmCoordinates>(
                    context: context,
                    builder: (_) => _SatellitePreview(initial: point!, keyValue: _mapKey),
                  ),
                  icon: const Icon(Icons.map_outlined), label: Text(text.viewSatellite),
                ),
              TextButton.icon(onPressed: () => _copy(context, point!), icon: const Icon(Icons.copy_outlined), label: Text(text.copyCoordinates)),
            ],
            OutlinedButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_location_alt_outlined), label: Text(text.editLocation)),
          ]),
        ),
      ]),
    );
  }
}

/// Optional static satellite map with a central pin and zoom controls. Tapping
/// a location recenters the image using the Web Mercator projection.
class _SatellitePreview extends StatefulWidget {
  const _SatellitePreview({required this.initial, required this.keyValue, this.editable = false});
  final FarmCoordinates initial;
  final String keyValue;
  final bool editable;
  @override
  State<_SatellitePreview> createState() => _SatellitePreviewState();
}

class _SatellitePreviewState extends State<_SatellitePreview> {
  late FarmCoordinates _center = widget.initial;
  int _zoom = 16;
  bool _loaded = false;
  static const _width = 640;
  static const _height = 400;

  void _move(FarmCoordinates point) {
    setState(() { _center = point; _loaded = false; });
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final url = _center.previewUrl(widget.keyValue, zoom: _zoom, width: _width, height: _height);
    return AlertDialog(
      title: Text(text.viewSatellite),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              final h = w * _height / _width;
              return SizedBox(
                width: w, height: h,
                child: Stack(fit: StackFit.expand, children: [
                  Image.network(
                    url.toString(), fit: BoxFit.fill,
                    key: ValueKey(url.toString()),
                    frameBuilder: (context, child, frame, synchronouslyLoaded) {
                      if (frame != null || synchronouslyLoaded) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && !_loaded && url == _center.previewUrl(widget.keyValue, zoom: _zoom, width: _width, height: _height)) {
                            setState(() => _loaded = true);
                          }
                        });
                      }
                      return child;
                    },
                    loadingBuilder: (context, child, progress) => progress == null
                        ? child : const Center(child: CircularProgressIndicator()),
                    errorBuilder: (_, _, _) => Center(child: Text(text.mapOpenFailed)),
                  ),
                  if (_loaded) ...[
                    if (widget.editable)
                      GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTapUp: (event) {
                          final p = event.localPosition;
                          final selected = _center.offsetByPixels((p.dx - w / 2) * _width / w,
                              (p.dy - h / 2) * _height / h, _zoom);
                          if (selected != null) _move(selected);
                        },
                      ),
                    const IgnorePointer(child: Center(child: Icon(Icons.add_location_alt, color: Colors.white, shadows: [Shadow(color: Colors.black, blurRadius: 8)], size: 30))),
                  ],
                ]),
              );
            }),
            const SizedBox(height: 8),
            Text(_center.display),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(tooltip: AppLocalizations.of(context).zoomOut,
                onPressed: _zoom <= 5 ? null : () => setState(() { _zoom--; _loaded = false; }),
                icon: const Icon(Icons.zoom_out)),
              IconButton(tooltip: AppLocalizations.of(context).zoomIn, onPressed: _zoom >= 19 ? null : () => setState(() { _zoom++; _loaded = false; }),
                icon: const Icon(Icons.zoom_in)),
              IconButton(onPressed: () => openFarmMap(context, _center.satelliteUrl),
                icon: const Icon(Icons.open_in_new), tooltip: text.openSatellite),
            ]),
            Text(text.locationAccuracy, style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(text.cancel)),
        if (widget.editable) FilledButton(onPressed: _loaded ? () => Navigator.pop(context, _center) : null,
          child: Text(text.locationUseCoordinates)),
      ],
    );
  }
}

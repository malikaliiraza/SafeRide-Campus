import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

/// State for the live map (v0.7.0).
///
/// Holds the phone's current GPS position and the trail of real fixes
/// collected while the map screen is open. The trail starts empty and
/// only ever holds fixes the phone actually reported — recorded trips
/// store no coordinates (see [RecordedTrip]), so there is no persisted
/// path to draw, and nothing is invented or seeded here.
///
/// Kept free of any plugin so the logic is unit-testable; the screen
/// feeds it fixes from [LocationService].
class MapViewModel extends ChangeNotifier {
  LatLng? _currentPosition;

  /// Real GPS fixes received since the map screen opened, oldest first.
  final List<LatLng> _trail = <LatLng>[];

  /// When on, the map recentres on each new fix.
  bool _followMe = true;

  LatLng? get currentPosition => _currentPosition;

  /// The trail of real fixes, oldest first. Empty until the first fix.
  List<LatLng> get pathPoints => List<LatLng>.unmodifiable(_trail);

  bool get hasPosition => _currentPosition != null;

  /// Where the map should centre: the current position, or null when
  /// there is no fix yet.
  LatLng? get centre => _currentPosition;

  bool get followMe => _followMe;

  /// Records one real GPS fix: it becomes the current position and is
  /// appended to the trail. A fix identical to the previous one (the
  /// GPS repeating a fix while the bus waits) is not added twice.
  void applyFix(LatLng point) {
    _currentPosition = point;
    if (_trail.isEmpty || _trail.last != point) {
      _trail.add(point);
    }
    notifyListeners();
  }

  void toggleFollowMe() {
    _followMe = !_followMe;
    notifyListeners();
  }

  void setFollowMe(bool value) {
    if (_followMe == value) return;
    _followMe = value;
    notifyListeners();
  }

  /// Clears the trail (the current position is kept).
  void clearTrail() {
    _trail.clear();
    notifyListeners();
  }
}

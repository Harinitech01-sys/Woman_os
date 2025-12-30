import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import 'coimbatore_zones.dart';

class SensorData {
  final List<double> accel, gyro;
  final double lat, lon;
  final String zoneId;
  SensorData(this.accel, this.gyro, this.lat, this.lon, this.zoneId);
}

enum RiskState { SAFE, SUSPICIOUS, DANGER }
enum AlertState { MONITORING, FALL_DETECTED, SAFETY_CHECK, EMERGENCY, SAFE_CONFIRMED }

class RiskAlert {
  final RiskState risk;
  final AlertState alert;
  final double score;
  final List<double> accel, gyro;
  final String location;
  final int secondsSinceFall;
  
  RiskAlert(this.risk, this.alert, this.score, this.accel, this.gyro, this.location, this.secondsSinceFall);
}

class RiskEngine {
  Timer? _safetyTimer;
  bool _fallDetected = false;
  int _secondsSinceFall = 0;
  final StreamController<RiskAlert> _alertController = StreamController<RiskAlert>.broadcast();

  // 🔥 FRIEND'S PERFECT STREAM - REAL LAPTOP SENSORS!
  Stream<RiskAlert> getLiveRiskAlerts(String zoneId) {
    accelerometerEvents.asyncMap((accelEvent) async {
      final gyroEvent = await gyroscopeEvents.first;
      
      final data = SensorData(
        [accelEvent.x, accelEvent.y, accelEvent.z],
        [gyroEvent.x, gyroEvent.y, gyroEvent.z],
        29.1, 75.6,  // NÄrnaund coords
        zoneId,
      );
      
      return _processRealSensors(data);
    }).listen((alert) {
      _alertController.add(alert);
    });
    
    return _alertController.stream;
  }

  RiskAlert _processRealSensors(SensorData data) {
    final isFall = detectFall(data.accel, data.gyro);
    final isInactive = detectInactivity(data);
    final multiplier = getZoneMultiplier(data.zoneId);
    final score = calculateScore(isFall, isInactive, multiplier);
    final risk = getRiskState(score);

    // 🔥 FALL DETECTION LOGIC
    if (isFall && !_fallDetected) {
      _fallDetected = true;
      _secondsSinceFall = 0;
      _startSafetyCountdown();
    }

    if (_fallDetected) {
      _secondsSinceFall++;
      
      if (_secondsSinceFall >= 60) {
        // 60s reached → SAFETY_CHECK!
        return RiskAlert(risk, AlertState.SAFETY_CHECK, score, data.accel, data.gyro, data.zoneId, _secondsSinceFall);
      }
      return RiskAlert(risk, AlertState.FALL_DETECTED, score, data.accel, data.gyro, data.zoneId, _secondsSinceFall);
    }

    return RiskAlert(risk, AlertState.MONITORING, score, data.accel, data.gyro, data.zoneId, 0);
  }

  void _startSafetyCountdown() {
    _safetyTimer?.cancel();
    _safetyTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_secondsSinceFall >= 65) {  // Auto emergency if no response
        _alertController.add(RiskAlert(
          RiskState.DANGER,
          AlertState.EMERGENCY,
          100.0,
          [0,0,0], [0,0,0],
          'NÄrnaund - NO RESPONSE!',
          _secondsSinceFall,
        ));
      }
    });
  }

  // 🔥 FRIEND CALLS THESE (User Response)
  void userIsSafe() {
    _fallDetected = false;
    _secondsSinceFall = 0;
    _safetyTimer?.cancel();
    _alertController.add(RiskAlert(
      RiskState.SAFE,
      AlertState.SAFE_CONFIRMED,
      0.0,
      [0,0,9.8], [0,0,0],
      'NÄrnaund - User Safe',
      0,
    ));
  }

  void triggerEmergency() {
    _alertController.add(RiskAlert(
      RiskState.DANGER,
      AlertState.EMERGENCY,
      100.0,
      [0,0,0], [0,0,0],
      'NÄrnaund - SOS TRIGGERED!',
      _secondsSinceFall,
    ));
  }

  @override
  void dispose() {
    _safetyTimer?.cancel();
    _alertController.close();
  }

  // YOUR EXISTING DETECTION LOGIC
  double getZoneMultiplier(String zoneId) => CoimbatoreZones.zoneRisks[zoneId] ?? 1.0;
  
  bool detectFall(List<double> accel, List<double> gyro) {
    double magnitude = sqrt(accel[0]*accel[0] + accel[1]*accel[1] + accel[2]*accel[2]);
    return magnitude < 1.0 && gyro[2].abs() > 1.5;  // Real laptop fall
  }
  
  bool detectInactivity(SensorData data) {
    return data.accel[0].abs() < 0.15 && data.accel[1].abs() < 0.15;
  }
  
  double calculateScore(bool isFall, bool isInactive, double zoneMult) {
    double score = 0;
    if (isFall) score += 50;
    if (isInactive) score += 25;
    return (score * zoneMult).clamp(0, 100);
  }
  
  RiskState getRiskState(double score) {
    if (score > 70) return RiskState.DANGER;
    if (score > 35) return RiskState.SUSPICIOUS;
    return RiskState.SAFE;
  }
}

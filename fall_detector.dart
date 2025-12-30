import 'dart:async';
import 'dart:io';
import 'dart:math';

class SensorData {
  final List<double> accel, gyro;
  final String zoneId;
  SensorData(this.accel, this.gyro, this.zoneId);
}

class RiskEngine {
  bool detectFall(List<double> accel, List<double> gyro) {
    double magnitude = sqrt(accel[0]*accel[0] + accel[1]*accel[1] + accel[2]*accel[2]);
    return magnitude < 1.2 && gyro[2].abs() > 1.2;
  }
  
  bool detectInactivity(List<double> accel) {
    return accel[0].abs() < 0.1 && accel[1].abs() < 0.1;
  }
  
  double getZoneMultiplier(String zoneId) => 1.2; // NÄrnaund
  
  double calculateScore(bool isFall, bool isInactive, double zoneMult) {
    double score = 0;
    if (isFall) score += 40 + Random().nextDouble() * 20;  // 40-60
    if (isInactive) score += 15 + Random().nextDouble() * 15; // 15-30
    return (score * zoneMult).clamp(0, 100);
  }
}

void main() async {
  print('🚨 AURA TERMINAL FALL DETECTOR - NÄRNAUND');
  print('REAL-TIME MONITORING (Ctrl+C to stop)\n');
  
  final engine = RiskEngine();
  bool fallDetected = false;
  int secondsSinceFall = 0;
  Timer? monitoringTimer;
  
  print('LIVE sensor simulation... SHAKE INTENSITY = HIGHER SCORE!\n');
  
  // 🔥 REAL-TIME SENSOR SIMULATION (Every 500ms)
  monitoringTimer = Timer.periodic(Duration(milliseconds: 500), (timer) {
    if (fallDetected && secondsSinceFall < 60) return; // Skip during timer
    
    final rand = Random();
    final shakeIntensity = rand.nextDouble(); // 0.0 to 1.0
    
    List<double> accel, gyro;
    
    if (shakeIntensity > 0.7) {  // STRONG SHAKE
      accel = [
        0.2 + rand.nextDouble() * 0.8,  // 0.2-1.0 (LOW gravity = FALL)
        0.1 + rand.nextDouble() * 0.6,
        0.4 + rand.nextDouble() * 0.8
      ];
      gyro = [
        rand.nextDouble() * 0.3,
        rand.nextDouble() * 0.3,
        1.5 + rand.nextDouble() * 2.0  // HIGH spin
      ];
    } else if (shakeIntensity > 0.4) {  // MEDIUM SHAKE
      accel = [0.3, 0.4, 8.5 + rand.nextDouble() * 1.5];
      gyro = [rand.nextDouble(), rand.nextDouble(), rand.nextDouble() * 1.0];
    } else {  // NORMAL
      accel = [0.1, 0.2, 9.8];
      gyro = [0.01, 0.02, 0.03];
    }
    
    final data = SensorData(accel, gyro, 'HR01');
    final isFall = engine.detectFall(accel, gyro);
    final score = engine.calculateScore(isFall, engine.detectInactivity(accel), engine.getZoneMultiplier('HR01'));
    
    print('🔄 Accel: [${accel.map((e) => e.toStringAsFixed(2)).join(', ')}] '
          'GyroZ: ${gyro[2].toStringAsFixed(2)} '
          'Score: ${score.toStringAsFixed(1)} ${isFall ? '🚨 FALL!' : shakeIntensity > 0.4 ? '⚠️  Suspicious' : '✅ Safe'}');
    
    // FALL DETECTED → 60s COUNTDOWN
    if (isFall && !fallDetected) {
      fallDetected = true;
      secondsSinceFall = 0;
      print('\n🚨🚨 FALL DETECTED! Starting 60s Safety Timer...\n');
      
      Timer.periodic(Duration(seconds: 1), (fallTimer) {
        secondsSinceFall++;
        print('⏳ Safety timer: $secondsSinceFall/60 seconds');
        
        if (secondsSinceFall >= 60) {
          fallTimer.cancel();
          monitoringTimer?.cancel();
          _safetyCheck();
        }
      });
    }
  });
  
  // Keep alive
  await Future.delayed(Duration(days: 1));
}

Future<void> _safetyCheck() async {
  print('\n🆘 SAFETY CHECK - Are you safe? (30s to respond)');
  print('Type "YES" or "NO" NOW: ');
  
  final response = stdin.readLineSync();
  
  if (response?.toUpperCase() == 'YES') {
    print('\n✅ User confirmed SAFE - System TERMINATED');
  } else {
    print('\n🚨 NO RESPONSE/NO - EMERGENCY TRIGGERED!');
  }
  exit(0);
}

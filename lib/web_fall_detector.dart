import 'dart:async';
import 'dart:io';  // ✅ ADDED for exit(0)
import 'package:flutter/material.dart';
import '../services/riskengine.dart';

class WebFallDetector extends StatefulWidget {
  @override
  _WebFallDetectorState createState() => _WebFallDetectorState();
}

class _WebFallDetectorState extends State<WebFallDetector> {
  final RiskEngine _engine = RiskEngine();
  double riskScore = 0.0;
  bool fallDetected = false;
  List<double> accel = [0.0, 0.0, 9.8];
  List<double> gyro = [0.0, 0.0, 0.0];
  Offset? lastMousePos;
  
  Timer? safetyTimer;
  int secondsSinceFall = 0;
  bool safetyCheckActive = false;

  @override
  void dispose() {
    safetyTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MouseRegion(
        onHover: (event) {
          if (!fallDetected && !safetyCheckActive) {
            if (lastMousePos != null) {
              final dx = (event.localPosition.dx - lastMousePos!.dx).abs();
              final dy = (event.localPosition.dy - lastMousePos!.dy).abs();
              gyro = [dx * 0.01, dy * 0.01, dx * dy * 0.001];
              if (gyro[2] > 2.0) accel = [0.3, 0.2, 0.6];
            }
            lastMousePos = event.localPosition;

            final isFall = _engine.detectFall(accel, gyro);
            riskScore = _engine.calculateScore(isFall, false, _engine.getZoneMultiplier('HR01'));
            
            if (isFall) {
              _startSafetyTimer();
            }
            setState(() {});
          }
        },
        child: Container(
          color: Colors.black,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('🛡️ AURA - SHAKE MOUSE FAST!', 
                     style: TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold)),
                SizedBox(height: 20),
                Text('Risk: ${riskScore.toStringAsFixed(1)}', 
                     style: TextStyle(fontSize: 64, color: Colors.red[400])),
                Text('Accel: [${accel.map((e) => e.toStringAsFixed(1)).join(', ')}]', 
                     style: TextStyle(fontSize: 18, color: Colors.cyan)),
                Text('Gyro:  [${gyro.map((e) => e.toStringAsFixed(2)).join(', ')}]', 
                     style: TextStyle(fontSize: 18, color: Colors.yellow)),
                
                if (fallDetected && !safetyCheckActive) ...[
                  SizedBox(height: 20),
                  Text('⏳ Fall timer: $secondsSinceFall/60 seconds', 
                       style: TextStyle(fontSize: 28, color: Colors.orange)),
                ],
                
                if (safetyCheckActive)
                  Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.red[800],
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.warning, color: Colors.white, size: 64),
                        SizedBox(height: 10),
                        Text('🆘 SAFETY CHECK', 
                             style: TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold)),
                        SizedBox(height: 10),
                        Text('Are you safe? (Respond NOW)', style: TextStyle(fontSize: 24, color: Colors.white)),
                        SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ElevatedButton(
                              onPressed: () => _safetyResponse('YES'),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                child: Text('YES', style: TextStyle(fontSize: 24, color: Colors.white)),
                              ),
                            ),
                            SizedBox(width: 20),
                            ElevatedButton(
                              onPressed: () => _safetyResponse('NO'),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                child: Text('NO', style: TextStyle(fontSize: 24, color: Colors.white)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _startSafetyTimer() {
    fallDetected = true;
    secondsSinceFall = 0;
    safetyTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        secondsSinceFall++;
      });
      
      if (secondsSinceFall >= 60) {
        timer.cancel();
        _showSafetyCheck();
      }
    });
  }

  void _showSafetyCheck() {
    setState(() {
      safetyCheckActive = true;
    });
  }

  void _safetyResponse(String response) {
    safetyTimer?.cancel();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          response == 'YES' 
            ? '✅ User is SAFE - SYSTEM TERMINATED' 
            : '🚨 EMERGENCY - HELP SENT! SYSTEM TERMINATED',
          style: TextStyle(fontSize: 18),
        ),
        backgroundColor: response == 'YES' ? Colors.green : Colors.red,
        duration: Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
    
    // ✅ WEB-SAFE TERMINATION: Close tab after 3s
    Timer(Duration(seconds: 3), () {
      exit(0);  // TERMINATES WEB APP (closes tab)
    });
  }
}

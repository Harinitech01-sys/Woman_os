class FirebaseSchemas {
  static Map<String, dynamic> userDoc = {
    'name': 'string',
    'phone': 'string',
    'zones': ['CBE05', 'CBE02'],
    'preferences': {'alert_threshold': 30},
  };

  static Map<String, dynamic> alertLog = {
    'userId': 'string',
    'timestamp': '2025-12-27T06:00:00Z',
    'riskState': 'SAFE|SUSPICIOUS|DANGER',
    'score': 45.5,
    'zoneId': 'CBE05',
    'sensorData': {'accel': [0.2, 0.1, 0.5], 'gyro': [0, 0, 3.5]},
  };

  static Map<String, dynamic> incidentDoc = {
    'userId': 'string',
    'timestamp': '2025-12-27T06:00:00Z',
    'severity': 'DANGER',
    'location': {'lat': 11.0168, 'lon': 76.9558},
    'zoneId': 'CBE05',
    'response': 'SMS sent',
    'status': 'resolved|ongoing',
  };
}

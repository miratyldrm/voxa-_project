class UserSession {
  static final UserSession _instance = UserSession._internal();
  factory UserSession() => _instance;
  UserSession._internal();

  int? userId;
  String? userName;
  String? email;
  String? displayName;
  String? profilePicture;
  int dailyWordGoal = 10;
  int interval1 = 1; // 1. tekrar (gün)
  int interval2 = 7; // 2. tekrar
  int interval3 = 30; // 3. tekrar
  int interval4 = 90; // 4. tekrar
  int interval5 = 180; // 5. tekrar
  int interval6 = 365; // 6. tekrar
  bool soundEnabled = true;
  bool vibrationEnabled = true;
  int reminderHour = 20;
  int reminderMinute = 0;

  void setUser(Map<String, dynamic> userData) {
    userId = userData['UserID'] as int?;
    userName = userData['UserName'] as String?;
    email = userData['Email'] as String? ?? '';
    displayName = userData['DisplayName'] as String? ?? '';
    profilePicture = userData['ProfilePicture'] as String? ?? '';
    dailyWordGoal = (userData['DailyWordGoal'] as int?) ?? 10;
    interval1 = (userData['Interval1'] as int?) ?? 1;
    interval2 = (userData['Interval2'] as int?) ?? 7;
    interval3 = (userData['Interval3'] as int?) ?? 30;
    interval4 = (userData['Interval4'] as int?) ?? 90;
    interval5 = (userData['Interval5'] as int?) ?? 180;
    interval6 = (userData['Interval6'] as int?) ?? 365;
    soundEnabled = ((userData['SoundEnabled'] as int?) ?? 1) == 1;
    vibrationEnabled = ((userData['VibrationEnabled'] as int?) ?? 1) == 1;
    reminderHour = (userData['ReminderHour'] as int?) ?? 20;
    reminderMinute = (userData['ReminderMinute'] as int?) ?? 0;
  }

  String get displayLabel => (displayName != null && displayName!.isNotEmpty)
      ? displayName!
      : (userName ?? 'Kullanıcı');
  String get initial =>
      displayLabel.isNotEmpty ? displayLabel[0].toUpperCase() : 'K';

  void clear() {
    userId = null;
    userName = null;
    email = null;
    displayName = null;
    profilePicture = null;
    dailyWordGoal = 10;
    interval1 = 1;
    interval2 = 7;
    interval3 = 30;
    interval4 = 90;
    interval5 = 180;
    interval6 = 365;
    soundEnabled = true;
    vibrationEnabled = true;
    reminderHour = 20;
    reminderMinute = 0;
  }

  bool get isLoggedIn => userId != null;
}

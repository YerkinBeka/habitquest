import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'browser_notifications_stub.dart'
    if (dart.library.html) 'browser_notifications_web.dart'
    as browser_notifications;

void main() {
  runApp(const HabitQuestApp());
}

class WaterHabitPlan {
  const WaterHabitPlan({
    required this.habitId,
    required this.title,
    required this.liters,
    required this.reminderMode,
    required this.everyHours,
    required this.fromHour,
    required this.fromMinute,
    required this.toHour,
    required this.toMinute,
    required this.specificTimes,
    required this.startDateIso,
    required this.createdAtIso,
  });

  final int habitId;
  final String title;
  final double liters;
  final String reminderMode;
  final int everyHours;
  final int fromHour;
  final int fromMinute;
  final int toHour;
  final int toMinute;
  final List<String> specificTimes;
  final String startDateIso;
  final String createdAtIso;

  bool get usesIntervalMode => reminderMode == 'interval';

  DateTime get startDate => DateTime.parse(startDateIso);

  TimeOfDay get fromTime => TimeOfDay(hour: fromHour, minute: fromMinute);

  TimeOfDay get toTime => TimeOfDay(hour: toHour, minute: toMinute);

  List<TimeOfDay> get specificTimeValues =>
      specificTimes.map(_parseStoredTime).toList();

  int get reminderCount {
    if (usesIntervalMode) {
      final generated = generateReminderDateTimes(
        forDate: DateUtils.dateOnly(startDate),
      );
      return generated.isEmpty ? 0 : generated.length;
    }
    return specificTimes.length;
  }

  int get amountPerReminderMl {
    final count = reminderCount;
    if (count == 0) {
      return 0;
    }
    return ((liters * 1000) / count).round();
  }

  List<DateTime> generateReminderDateTimes({required DateTime forDate}) {
    final day = DateUtils.dateOnly(forDate);
    final start = DateTime(day.year, day.month, day.day, fromHour, fromMinute);
    final end = DateTime(day.year, day.month, day.day, toHour, toMinute);

    if (usesIntervalMode) {
      if (!end.isAfter(start) || everyHours <= 0) {
        return const [];
      }

      final dates = <DateTime>[];
      var current = start;
      while (!current.isAfter(end)) {
        dates.add(current);
        current = current.add(Duration(hours: everyHours));
      }
      return dates;
    }

    return specificTimeValues
        .map(
          (time) =>
              DateTime(day.year, day.month, day.day, time.hour, time.minute),
        )
        .toList()
      ..sort();
  }

  WaterHabitPlan copyWith({
    int? habitId,
    String? title,
    double? liters,
    String? reminderMode,
    int? everyHours,
    int? fromHour,
    int? fromMinute,
    int? toHour,
    int? toMinute,
    List<String>? specificTimes,
    String? startDateIso,
    String? createdAtIso,
  }) {
    return WaterHabitPlan(
      habitId: habitId ?? this.habitId,
      title: title ?? this.title,
      liters: liters ?? this.liters,
      reminderMode: reminderMode ?? this.reminderMode,
      everyHours: everyHours ?? this.everyHours,
      fromHour: fromHour ?? this.fromHour,
      fromMinute: fromMinute ?? this.fromMinute,
      toHour: toHour ?? this.toHour,
      toMinute: toMinute ?? this.toMinute,
      specificTimes: specificTimes ?? this.specificTimes,
      startDateIso: startDateIso ?? this.startDateIso,
      createdAtIso: createdAtIso ?? this.createdAtIso,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'habitId': habitId,
      'title': title,
      'liters': liters,
      'reminderMode': reminderMode,
      'everyHours': everyHours,
      'fromHour': fromHour,
      'fromMinute': fromMinute,
      'toHour': toHour,
      'toMinute': toMinute,
      'specificTimes': specificTimes,
      'startDateIso': startDateIso,
      'createdAtIso': createdAtIso,
    };
  }

  static WaterHabitPlan fromJson(Map<String, dynamic> json) {
    return WaterHabitPlan(
      habitId: json['habitId'] as int? ?? 0,
      title: json['title'] as String? ?? 'Drink Water',
      liters: (json['liters'] as num?)?.toDouble() ?? 2,
      reminderMode: json['reminderMode'] as String? ?? 'interval',
      everyHours: json['everyHours'] as int? ?? 3,
      fromHour: json['fromHour'] as int? ?? 9,
      fromMinute: json['fromMinute'] as int? ?? 0,
      toHour: json['toHour'] as int? ?? 23,
      toMinute: json['toMinute'] as int? ?? 0,
      specificTimes: List<String>.from(
        json['specificTimes'] as List? ?? const [],
      ),
      startDateIso:
          json['startDateIso'] as String? ??
          DateUtils.dateOnly(DateTime.now()).toIso8601String(),
      createdAtIso:
          json['createdAtIso'] as String? ?? DateTime.now().toIso8601String(),
    );
  }
}

class WaterReminderEvent {
  const WaterReminderEvent({
    required this.id,
    required this.habitId,
    required this.habitTitle,
    required this.scheduledAtIso,
    required this.liters,
    required this.amountMl,
    required this.status,
    this.completedAtIso,
  });

  final String id;
  final int habitId;
  final String habitTitle;
  final String scheduledAtIso;
  final double liters;
  final int amountMl;
  final String status;
  final String? completedAtIso;

  DateTime get scheduledAt => DateTime.parse(scheduledAtIso);

  WaterReminderEvent copyWith({
    String? id,
    int? habitId,
    String? habitTitle,
    String? scheduledAtIso,
    double? liters,
    int? amountMl,
    String? status,
    String? completedAtIso,
  }) {
    return WaterReminderEvent(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      habitTitle: habitTitle ?? this.habitTitle,
      scheduledAtIso: scheduledAtIso ?? this.scheduledAtIso,
      liters: liters ?? this.liters,
      amountMl: amountMl ?? this.amountMl,
      status: status ?? this.status,
      completedAtIso: completedAtIso ?? this.completedAtIso,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'habitId': habitId,
      'habitTitle': habitTitle,
      'scheduledAtIso': scheduledAtIso,
      'liters': liters,
      'amountMl': amountMl,
      'status': status,
      'completedAtIso': completedAtIso,
    };
  }

  static WaterReminderEvent fromJson(Map<String, dynamic> json) {
    return WaterReminderEvent(
      id: json['id'] as String,
      habitId: json['habitId'] as int? ?? 0,
      habitTitle: json['habitTitle'] as String? ?? 'Drink Water',
      scheduledAtIso: json['scheduledAtIso'] as String,
      liters: (json['liters'] as num?)?.toDouble() ?? 2,
      amountMl: json['amountMl'] as int? ?? 0,
      status: json['status'] as String? ?? 'pending',
      completedAtIso: json['completedAtIso'] as String?,
    );
  }
}

TimeOfDay _parseStoredTime(String value) {
  final parts = value.split(':');
  final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
  final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return TimeOfDay(hour: hour, minute: minute);
}

String _storeTime(TimeOfDay time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _formatTime(TimeOfDay time) => _storeTime(time);

String _formatDateLabel(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.'
      '${date.year}';
}

bool isWaterPlanFinishedFromData(
  WaterHabitPlan plan,
  List<WaterReminderEvent> allEvents,
) {
  final schedule = plan.generateReminderDateTimes(
    forDate: DateUtils.dateOnly(plan.startDate),
  );
  final events = allEvents
      .where((event) => event.habitId == plan.habitId)
      .toList();
  final resolvedCount = events
      .where((event) => event.status == 'done' || event.status == 'missed')
      .length;
  final hasActive = events.any(
    (event) => event.status == 'pending' || event.status == 'awaiting',
  );
  return !hasActive && resolvedCount >= schedule.length;
}

Future<T?> showPrettyDialog<T>({
  required BuildContext context,
  required IconData icon,
  required Color accentColor,
  required String title,
  required String message,
  required List<Widget> actions,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A0B4F7A),
                blurRadius: 30,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(icon, color: accentColor, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF12324B),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                message,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: Color(0xFF4C6477),
                ),
              ),
              const SizedBox(height: 22),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: actions),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> showInfoAlert(
  BuildContext context, {
  required String title,
  required String message,
  IconData icon = Icons.info_outline,
  Color accentColor = const Color(0xFF0EA5E9),
}) {
  return showPrettyDialog<void>(
    context: context,
    icon: icon,
    accentColor: accentColor,
    title: title,
    message: message,
    actions: [
      FilledButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('OK'),
      ),
    ],
  );
}

class AppPageBackground extends StatelessWidget {
  const AppPageBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF8FBFF), Color(0xFFF2F8FD), Color(0xFFFCFEFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -60,
            right: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x40A7E3FF), Color(0x00A7E3FF)],
                ),
              ),
            ),
          ),
          Positioned(
            left: -50,
            bottom: 40,
            child: Container(
              width: 160,
              height: 160,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x30C8F1E3), Color(0x00C8F1E3)],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class AppSectionTitle extends StatelessWidget {
  const AppSectionTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF12324B),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: const Color(0xFF6A8193)),
          ),
        ],
      ],
    );
  }
}

class AppGlassCard extends StatelessWidget {
  const AppGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE1EDF7)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140B4F7A),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class HabitQuestApp extends StatefulWidget {
  const HabitQuestApp({super.key});

  @override
  State<HabitQuestApp> createState() => _HabitQuestAppState();
}

class _HabitQuestAppState extends State<HabitQuestApp> {
  static const int _storageSchemaVersion = 2;
  static const String _storageSchemaVersionKey =
      'habitquest_storage_schema_version';
  static const String _tokenStorageKey = 'habitquest_token';
  static const String _userStorageKey = 'habitquest_user';
  static const String _tabStorageKey = 'habitquest_tab_index';

  String? _token;
  Map<String, dynamic>? _user;
  int _selectedTabIndex = 0;
  bool _isRestoringSession = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final storedSchemaVersion = prefs.getInt(_storageSchemaVersionKey) ?? 0;
    if (storedSchemaVersion < _storageSchemaVersion) {
      await prefs.remove('habitquest_water_plans');
      await prefs.remove('habitquest_water_events');
      await prefs.setInt(_storageSchemaVersionKey, _storageSchemaVersion);
    }
    final savedToken = prefs.getString(_tokenStorageKey);
    final savedUser = prefs.getString(_userStorageKey);
    final savedTabIndex = prefs.getInt(_tabStorageKey) ?? 0;

    Map<String, dynamic>? parsedUser;
    if (savedUser != null && savedUser.isNotEmpty) {
      try {
        parsedUser = Map<String, dynamic>.from(jsonDecode(savedUser) as Map);
      } catch (_) {
        parsedUser = null;
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _token = savedToken;
      _user = parsedUser;
      _selectedTabIndex = (savedTabIndex.clamp(0, 3) as num).toInt();
      _isRestoringSession = false;
    });
  }

  Future<void> _persistSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_storageSchemaVersionKey, _storageSchemaVersion);

    if (_token == null) {
      await prefs.remove(_tokenStorageKey);
    } else {
      await prefs.setString(_tokenStorageKey, _token!);
    }

    if (_user == null) {
      await prefs.remove(_userStorageKey);
    } else {
      await prefs.setString(_userStorageKey, jsonEncode(_user));
    }

    await prefs.setInt(_tabStorageKey, _selectedTabIndex);
  }

  void _handleLoginSuccess({
    required String token,
    required Map<String, dynamic> user,
  }) {
    setState(() {
      _token = token;
      _user = user;
    });
    _persistSession();
  }

  void _handleLogout() {
    setState(() {
      _token = null;
      _user = null;
      _selectedTabIndex = 0;
    });
    _persistSession();
  }

  void _handleTabChanged(int index) {
    setState(() {
      _selectedTabIndex = index;
    });
    _persistSession();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HabitQuest',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF4F8FC),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0EA5E9),
          brightness: Brightness.light,
        ),
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: const Color(0xFF183B56),
          displayColor: const Color(0xFF12324B),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF4F8FC),
          foregroundColor: Color(0xFF12324B),
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: Color(0xFF12324B),
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF8FBFE),
          hintStyle: const TextStyle(color: Color(0xFF8AA0B2)),
          labelStyle: const TextStyle(color: Color(0xFF4C6477)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFD7E3EE)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF0EA5E9), width: 1.4),
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          margin: EdgeInsets.zero,
          elevation: 0,
          shadowColor: const Color(0x140B4F7A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFD8E7F3)),
          ),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: Color(0xFFDDF1FF),
          shadowColor: Color(0x140B4F7A),
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(color: Color(0xFF12324B), fontWeight: FontWeight.w600),
          ),
        ),
      ),
      home: _isRestoringSession
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _token == null
          ? AuthFlow(onLoginSuccess: _handleLoginSuccess)
          : MainShell(
              token: _token!,
              user: _user ?? const <String, dynamic>{},
              onLogout: _handleLogout,
              initialIndex: _selectedTabIndex,
              onTabChanged: _handleTabChanged,
            ),
    );
  }
}

class ApiService {
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl;
    }

    if (kIsWeb) {
      final host = Uri.base.host.toLowerCase();
      final isLocalWeb =
          host == 'localhost' || host == '127.0.0.1' || host.isEmpty;

      if (!isLocalWeb) {
        return Uri.base.origin;
      }

      return 'http://127.0.0.1:8000';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }

    return 'http://127.0.0.1:8000';
  }

  static Future<Map<String, dynamic>> login({
    required String phoneNumber,
    required String password,
  }) async {
    return _sendRequest(
      () => http.post(
        Uri.parse('$baseUrl/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone_number': phoneNumber, 'password': password}),
      ),
    );
  }

  static Future<Map<String, dynamic>> sendVerificationCode(
    String phoneNumber,
  ) async {
    final uri = Uri.parse(
      '$baseUrl/api/auth/send-code',
    ).replace(queryParameters: {'phone_number': phoneNumber});
    return _sendRequest(() => http.post(uri));
  }

  static Future<Map<String, dynamic>> register({
    required String username,
    required String phoneNumber,
    required String password,
    required String code,
  }) async {
    final uri = Uri.parse('$baseUrl/api/auth/register').replace(
      queryParameters: {
        'username': username,
        'phone_number': phoneNumber,
        'password': password,
        'code': code,
      },
    );
    return _sendRequest(() => http.post(uri));
  }

  static Future<Map<String, dynamic>> forgotPassword(String phoneNumber) async {
    final uri = Uri.parse(
      '$baseUrl/api/auth/forgot-password',
    ).replace(queryParameters: {'phone_number': phoneNumber});
    return _sendRequest(() => http.post(uri));
  }

  static Future<Map<String, dynamic>> resetPassword({
    required String phoneNumber,
    required String code,
    required String newPassword,
  }) async {
    return _sendRequest(
      () => http.post(
        Uri.parse('$baseUrl/api/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone_number': phoneNumber,
          'code': code,
          'new_password': newPassword,
        }),
      ),
    );
  }

  static Future<Map<String, dynamic>> getHabitsLibrary() async {
    return _sendRequest(
      () => http.get(Uri.parse('$baseUrl/api/habits/library')),
    );
  }

  static Future<Map<String, dynamic>> getSelectedHabits(String token) async {
    return _sendRequest(
      () => http.get(
        Uri.parse('$baseUrl/api/habits/selected'),
        headers: _authHeaders(token),
      ),
    );
  }

  static Future<Map<String, dynamic>> addHabitFromLibrary({
    required String title,
    required String token,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/api/habits/add-from-library',
    ).replace(queryParameters: {'title': title});
    return _sendRequest(() => http.post(uri, headers: _authHeaders(token)));
  }

  static Future<Map<String, dynamic>> completeHabit({
    required int habitId,
    required String token,
  }) async {
    return _sendRequest(
      () => http.post(
        Uri.parse('$baseUrl/api/habits/$habitId/complete'),
        headers: _authHeaders(token),
      ),
    );
  }

  static Future<Map<String, dynamic>> deleteHabit({
    required int habitId,
    required String token,
  }) async {
    return _sendRequest(
      () => http.delete(
        Uri.parse('$baseUrl/api/habits/$habitId'),
        headers: _authHeaders(token),
      ),
    );
  }

  static Future<Map<String, dynamic>> getLeaderboard() async {
    return _sendRequest(
      () => http.get(Uri.parse('$baseUrl/api/statistics/leaderboard')),
    );
  }

  static Future<Map<String, dynamic>> getMyStats(String token) async {
    return _sendRequest(
      () => http.get(
        Uri.parse('$baseUrl/api/statistics/my-stats'),
        headers: _authHeaders(token),
      ),
    );
  }

  static Future<Map<String, dynamic>> getHistory(String token) async {
    return _sendRequest(
      () => http.get(
        Uri.parse('$baseUrl/api/history/'),
        headers: _authHeaders(token),
      ),
    );
  }

  static Future<Map<String, dynamic>> getProfile(String token) async {
    return _sendRequest(
      () => http.get(
        Uri.parse('$baseUrl/api/profile/me'),
        headers: _authHeaders(token),
      ),
    );
  }

  static Map<String, String> _authHeaders(String token) {
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> _sendRequest(
    Future<http.Response> Function() request,
  ) async {
    try {
      final response = await request();
      final body = _decodeBody(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': body};
      }

      return {
        'success': false,
        'error': _extractError(body, response.statusCode),
      };
    } catch (_) {
      return {
        'success': false,
        'error':
            'Could not connect to backend. Current API URL: $baseUrl. '
            'For public web deployment, build with '
            '--dart-define=API_BASE_URL=https://your-backend-url.onrender.com',
      };
    }
  }

  static dynamic _decodeBody(String body) {
    if (body.isEmpty) {
      return const <String, dynamic>{};
    }
    try {
      return jsonDecode(body);
    } catch (_) {
      return body;
    }
  }

  static String _extractError(dynamic body, int statusCode) {
    if (body is Map<String, dynamic>) {
      final detail = body['detail'];
      if (detail is String && detail.isNotEmpty) {
        return detail;
      }
      final message = body['message'];
      if (message is String && message.isNotEmpty) {
        return message;
      }
      return 'Request failed with status $statusCode';
    }
    if (body is String && body.isNotEmpty) {
      return body;
    }
    return 'Request failed with status $statusCode';
  }
}

class AuthFlow extends StatefulWidget {
  const AuthFlow({super.key, required this.onLoginSuccess});

  final void Function({
    required String token,
    required Map<String, dynamic> user,
  })
  onLoginSuccess;

  @override
  State<AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<AuthFlow> {
  bool _showRegister = false;
  bool _showResetPassword = false;

  @override
  Widget build(BuildContext context) {
    Widget child;

    if (_showResetPassword) {
      child = ResetPasswordPage(
        onBack: () => setState(() => _showResetPassword = false),
      );
    } else if (_showRegister) {
      child = RegisterPage(onBack: () => setState(() => _showRegister = false));
    } else {
      child = LoginPage(
        onLoginSuccess: widget.onLoginSuccess,
        onCreateAccount: () => setState(() => _showRegister = true),
        onForgotPassword: () => setState(() => _showResetPassword = true),
      );
    }

    return child;
  }
}

class KzPhoneFormatter extends TextInputFormatter {
  int _take(String value, int end) => value.length < end ? value.length : end;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '+7 ',
        selection: TextSelection.collapsed(offset: 3),
      );
    }

    var normalized = digits;
    if (normalized.startsWith('8')) {
      normalized = '7${normalized.substring(1)}';
    }
    if (!normalized.startsWith('7')) {
      normalized = '7$normalized';
    }
    if (normalized.length > 11) {
      normalized = normalized.substring(0, 11);
    }

    final local = normalized.length > 1 ? normalized.substring(1) : '';
    final buffer = StringBuffer('+7');

    if (local.isNotEmpty) {
      buffer.write(' (');
      buffer.write(local.substring(0, _take(local, 3)));
      if (local.length >= 3) {
        buffer.write(')');
      }
    }
    if (local.length > 3) {
      buffer.write(' ');
      buffer.write(local.substring(3, _take(local, 6)));
    }
    if (local.length > 6) {
      buffer.write(' ');
      buffer.write(local.substring(6, _take(local, 8)));
    }
    if (local.length > 8) {
      buffer.write(' ');
      buffer.write(local.substring(8, _take(local, 10)));
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

List<TextInputFormatter> get _phoneInputFormatters {
  return [
    FilteringTextInputFormatter.allow(RegExp(r'[\d+\s()-]')),
    KzPhoneFormatter(),
  ];
}

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.onLoginSuccess,
    required this.onCreateAccount,
    required this.onForgotPassword,
  });

  final void Function({
    required String token,
    required Map<String, dynamic> user,
  })
  onLoginSuccess;
  final VoidCallback onCreateAccount;
  final VoidCallback onForgotPassword;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _phoneController = TextEditingController(text: '+7 ');
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_phoneController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Enter phone number and password.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.login(
      phoneNumber: _phoneController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) {
      return;
    }

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>;
      widget.onLoginSuccess(
        token: data['access_token'] as String,
        user: Map<String, dynamic>.from(data['user'] as Map),
      );
    } else {
      setState(() {
        _errorMessage = result['error'] as String;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'HabitQuest',
      subtitle: 'Login first, then the app opens on Habits.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _phoneController,
            style: const TextStyle(color: Color(0xFF111111)),
            keyboardType: TextInputType.phone,
            inputFormatters: _phoneInputFormatters,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              hintText: '+7 (777) 777 77-77',
              prefixIcon: Icon(Icons.phone),
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            style: const TextStyle(color: Color(0xFF111111)),
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                ),
              ),
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            ErrorBox(message: _errorMessage!),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _isLoading ? null : _handleLogin,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Login'),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: widget.onForgotPassword,
                child: const Text('Forgot Password?'),
              ),
              TextButton(
                onPressed: widget.onCreateAccount,
                child: const Text('Create Account'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static const String _demoVerificationCode = '3758';

  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController(text: '+7 ');
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSendingCode = false;
  bool _isRegistering = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  String? _verificationCode;

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (_phoneController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Enter phone number first.');
      return;
    }

    setState(() {
      _isSendingCode = true;
      _errorMessage = null;
      _verificationCode = null;
    });

    final result = await ApiService.sendVerificationCode(
      _phoneController.text.trim(),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isSendingCode = false;
      if (result['success'] == true) {
        _verificationCode = _demoVerificationCode;
        _codeController.text = _demoVerificationCode;
      } else {
        _errorMessage = result['error'] as String;
      }
    });
  }

  Future<void> _register() async {
    if (_usernameController.text.trim().length < 3) {
      setState(() => _errorMessage = 'Username must be at least 3 characters.');
      return;
    }
    if (_codeController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Enter the verification code.');
      return;
    }
    if (_passwordController.text.length < 5) {
      setState(() => _errorMessage = 'Password must be at least 5 characters.');
      return;
    }

    setState(() {
      _isRegistering = true;
      _errorMessage = null;
    });

    final result = await ApiService.register(
      username: _usernameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      password: _passwordController.text,
      code: _codeController.text.trim(),
    );

    if (!mounted) {
      return;
    }

    if (result['success'] == true) {
      await showInfoAlert(
        context,
        title: 'Account Created',
        message: 'Your account was created successfully. You can log in now.',
        icon: Icons.check_circle_outline,
        accentColor: const Color(0xFF2E7D32),
      );
      widget.onBack();
    } else {
      setState(() {
        _errorMessage = result['error'] as String;
        _isRegistering = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Create Account',
      subtitle:
          'For the study version, the code 3758 is shown and filled in automatically after sending.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _usernameController,
            style: const TextStyle(color: Color(0xFF111111)),
            decoration: const InputDecoration(
              labelText: 'Username',
              hintText: 'john_doe',
              prefixIcon: Icon(Icons.person),
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _phoneController,
            style: const TextStyle(color: Color(0xFF111111)),
            keyboardType: TextInputType.phone,
            inputFormatters: _phoneInputFormatters,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              hintText: '+7 (777) 777 77-77',
              prefixIcon: Icon(Icons.phone),
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton(
              onPressed: _isSendingCode ? null : _sendCode,
              child: _isSendingCode
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Send Verification Code'),
            ),
          ),
          if (_verificationCode != null) ...[
            const SizedBox(height: 16),
            InfoBox(title: 'Code for testing', message: _verificationCode!),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _codeController,
            style: const TextStyle(color: Color(0xFF111111)),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Verification Code',
              hintText: '3758',
              prefixIcon: Icon(Icons.security),
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            style: const TextStyle(color: Color(0xFF111111)),
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: 'Min 5 chars, 2 digits, 1 special symbol.',
              prefixIcon: const Icon(Icons.lock),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                ),
              ),
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            ErrorBox(message: _errorMessage!),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: widget.onBack,
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _isRegistering ? null : _register,
                  child: _isRegistering
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Create Account'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _phoneController = TextEditingController(text: '+7 ');
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSendingCode = false;
  bool _isResetting = false;
  bool _obscurePassword = true;
  String? _verificationCode;
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (_phoneController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Enter phone number first.');
      return;
    }

    setState(() {
      _isSendingCode = true;
      _errorMessage = null;
    });

    final result = await ApiService.forgotPassword(
      _phoneController.text.trim(),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isSendingCode = false;
      if (result['success'] == true) {
        final data = result['data'] as Map<String, dynamic>;
        _verificationCode = data['code'] as String?;
      } else {
        _errorMessage = result['error'] as String;
      }
    });
  }

  Future<void> _resetPassword() async {
    if (_codeController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      setState(() => _errorMessage = 'Enter code and new password.');
      return;
    }

    setState(() {
      _isResetting = true;
      _errorMessage = null;
    });

    final result = await ApiService.resetPassword(
      phoneNumber: _phoneController.text.trim(),
      code: _codeController.text.trim(),
      newPassword: _passwordController.text,
    );

    if (!mounted) {
      return;
    }

    if (result['success'] == true) {
      await showInfoAlert(
        context,
        title: 'Password Updated',
        message: 'Your password was reset successfully.',
        icon: Icons.lock_reset,
        accentColor: const Color(0xFF2E7D32),
      );
      widget.onBack();
    } else {
      setState(() {
        _errorMessage = result['error'] as String;
        _isResetting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Reset Password',
      subtitle: 'Request a code, then set a new password.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _phoneController,
            style: const TextStyle(color: Color(0xFF111111)),
            keyboardType: TextInputType.phone,
            inputFormatters: _phoneInputFormatters,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              hintText: '+7 (777) 777 77-77',
              prefixIcon: Icon(Icons.phone),
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton(
              onPressed: _isSendingCode ? null : _sendCode,
              child: _isSendingCode
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Send Reset Code'),
            ),
          ),
          if (_verificationCode != null) ...[
            const SizedBox(height: 16),
            InfoBox(title: 'Code for testing', message: _verificationCode!),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _codeController,
            style: const TextStyle(color: Color(0xFF111111)),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Reset Code',
              prefixIcon: Icon(Icons.security),
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            style: const TextStyle(color: Color(0xFF111111)),
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: 'New Password',
              helperText: 'Min 5 chars, 2 digits, 1 special symbol.',
              prefixIcon: const Icon(Icons.lock),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                ),
              ),
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            ErrorBox(message: _errorMessage!),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: widget.onBack,
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _isResetting ? null : _resetPassword,
                  child: _isResetting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Reset Password'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.token,
    required this.user,
    required this.onLogout,
    required this.initialIndex,
    required this.onTabChanged,
  });

  final String token;
  final Map<String, dynamic> user;
  final VoidCallback onLogout;
  final int initialIndex;
  final ValueChanged<int> onTabChanged;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HabitsPage(token: widget.token, userId: widget.user['id'] as int? ?? 0),
      StatisticsPage(token: widget.token),
      HistoryPage(token: widget.token, userId: widget.user['id'] as int? ?? 0),
      ProfilePage(
        token: widget.token,
        fallbackUser: widget.user,
        onLogout: widget.onLogout,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          widget.onTabChanged(index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Habits',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Statistics',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class HabitsPage extends StatefulWidget {
  const HabitsPage({super.key, required this.token, required this.userId});

  final String token;
  final int userId;

  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _library = [];
  List<dynamic> _selectedHabits = [];
  Map<int, WaterHabitPlan> _waterPlans = {};
  List<WaterReminderEvent> _waterEvents = [];
  final Map<String, Timer> _timers = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  String get _waterPlansStorageKey =>
      'habitquest_water_plans_user_${widget.userId}';
  String get _waterEventsStorageKey =>
      'habitquest_water_events_user_${widget.userId}';

  @override
  void dispose() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final libraryResult = await ApiService.getHabitsLibrary();
    final selectedResult = await ApiService.getSelectedHabits(widget.token);
    final waterPlans = await _loadStoredWaterPlans();
    final waterEvents = await _loadStoredWaterEvents();

    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = false;
      if (libraryResult['success'] != true) {
        _errorMessage = libraryResult['error'] as String;
        return;
      }
      if (selectedResult['success'] != true) {
        _errorMessage = selectedResult['error'] as String;
        return;
      }
      _library = List<dynamic>.from(libraryResult['data'] as List);
      _selectedHabits = List<dynamic>.from(selectedResult['data'] as List);
      final selectedIds = _selectedHabits
          .map((habit) => habit['id'])
          .whereType<int>()
          .toSet();
      _waterPlans = {
        for (final entry in waterPlans.entries)
          if (selectedIds.contains(entry.key)) entry.key: entry.value,
      };
      _waterEvents = waterEvents;
    });

    await _saveWaterPlans();
    _scheduleWaterReminders();
  }

  Future<Map<int, WaterHabitPlan>> _loadStoredWaterPlans() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_waterPlansStorageKey);
    if (raw == null || raw.isEmpty) {
      return {};
    }
    final decoded = jsonDecode(raw) as List;
    final plans = decoded
        .map(
          (item) =>
              WaterHabitPlan.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
    return {for (final plan in plans) plan.habitId: plan};
  }

  Future<List<WaterReminderEvent>> _loadStoredWaterEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_waterEventsStorageKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    final decoded = jsonDecode(raw) as List;
    return decoded
        .map(
          (item) => WaterReminderEvent.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<void> _saveWaterPlans() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _waterPlans.values.map((plan) => plan.toJson()).toList(),
    );
    await prefs.setString(_waterPlansStorageKey, encoded);
  }

  Future<void> _saveWaterEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _waterEvents.map((event) => event.toJson()).toList(),
    );
    await prefs.setString(_waterEventsStorageKey, encoded);
  }

  void _scheduleWaterReminders() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();

    final now = DateTime.now();
    for (final plan in _waterPlans.values) {
      final planDay = DateUtils.dateOnly(plan.startDate);
      if (planDay.isAfter(DateUtils.dateOnly(now))) {
        continue;
      }
      for (final scheduledAt in plan.generateReminderDateTimes(
        forDate: planDay,
      )) {
        if (scheduledAt.isBefore(now)) {
          continue;
        }
        final eventId = '${plan.habitId}_${scheduledAt.toIso8601String()}';
        if (_timers.containsKey(eventId)) {
          continue;
        }
        _timers[eventId] = Timer(scheduledAt.difference(now), () {
          _triggerWaterReminder(plan, scheduledAt);
        });
      }
    }
  }

  Future<void> _triggerWaterReminder(
    WaterHabitPlan plan,
    DateTime scheduledAt,
  ) async {
    final eventId = '${plan.habitId}_${scheduledAt.toIso8601String()}';
    final existingIndex = _waterEvents.indexWhere(
      (event) => event.id == eventId,
    );
    if (existingIndex == -1) {
      _waterEvents = [
        ..._waterEvents,
        WaterReminderEvent(
          id: eventId,
          habitId: plan.habitId,
          habitTitle: plan.title,
          scheduledAtIso: scheduledAt.toIso8601String(),
          liters: plan.liters,
          amountMl: plan.amountPerReminderMl,
          status: 'pending',
        ),
      ];
      await _saveWaterEvents();
    }

    if (!mounted) {
      return;
    }

    await browser_notifications.ensureNotificationPermission();
    browser_notifications.showBrowserNotification(
      title: 'Drink Water Reminder',
      body:
          'Пейте воду ${plan.liters.toStringAsFixed(plan.liters.truncateToDouble() == plan.liters ? 0 : 1)} л',
    );

    await showInfoAlert(
      context,
      title: 'Water Reminder',
      message: 'Time to drink ${plan.amountPerReminderMl} ml of water now.',
      icon: Icons.water_drop_outlined,
      accentColor: const Color(0xFF0EA5E9),
    );

    _timers['confirm_$eventId'] = Timer(const Duration(minutes: 1), () {
      _triggerWaterFollowUp(eventId);
    });

    setState(() {});
  }

  Future<void> _triggerWaterFollowUp(String eventId) async {
    final index = _waterEvents.indexWhere((event) => event.id == eventId);
    if (index == -1) {
      return;
    }
    final current = _waterEvents[index];
    if (current.status == 'done' || current.status == 'missed') {
      return;
    }

    _waterEvents[index] = current.copyWith(status: 'awaiting');
    await _saveWaterEvents();

    await browser_notifications.ensureNotificationPermission();
    browser_notifications.showBrowserNotification(
      title: 'Water Check-in',
      body: 'Вы пили воду? Откройте приложение и выберите Да или Нет.',
    );

    if (!mounted) {
      return;
    }

    setState(() {});

    if (ModalRoute.of(context)?.isCurrent ?? false) {
      await _showDrinkConfirmationDialog(_waterEvents[index]);
    }
  }

  Future<void> _showDrinkConfirmationDialog(WaterReminderEvent event) async {
    if (!mounted) {
      return;
    }
    await showPrettyDialog<void>(
      context: context,
      icon: Icons.local_drink_outlined,
      accentColor: const Color(0xFF0EA5E9),
      title: 'Water Check-in',
      message:
          'Did you drink ${event.amountMl} ml of water for "${event.habitTitle}"?',
      barrierDismissible: false,
      actions: [
        OutlinedButton(
          onPressed: () async {
            Navigator.of(context).pop();
            await _markReminderMissed(event);
          },
          child: const Text('No'),
        ),
        const SizedBox(width: 10),
        FilledButton(
          onPressed: () async {
            Navigator.of(context).pop();
            await _markReminderDone(event);
          },
          child: const Text('Yes'),
        ),
      ],
    );
  }

  Future<void> _markReminderDone(WaterReminderEvent event) async {
    final result = await ApiService.completeHabit(
      habitId: event.habitId,
      token: widget.token,
    );

    if (result['success'] != true) {
      if (!mounted) {
        return;
      }
      await showInfoAlert(
        context,
        title: 'Action Failed',
        message: result['error'] as String,
        icon: Icons.error_outline,
        accentColor: const Color(0xFFCB3A31),
      );
      return;
    }

    final index = _waterEvents.indexWhere((item) => item.id == event.id);
    if (index != -1) {
      _waterEvents[index] = event.copyWith(
        status: 'done',
        completedAtIso: DateTime.now().toIso8601String(),
      );
      await _saveWaterEvents();
    }

    if (!mounted) {
      return;
    }

    await showInfoAlert(
      context,
      title: 'Great Job',
      message: 'You completed the reminder and earned +5 points.',
      icon: Icons.emoji_events_outlined,
      accentColor: const Color(0xFF2E7D32),
    );
    await _loadData();
  }

  Future<void> _markReminderMissed(WaterReminderEvent event) async {
    final index = _waterEvents.indexWhere((item) => item.id == event.id);
    if (index != -1) {
      _waterEvents[index] = event.copyWith(status: 'missed');
      await _saveWaterEvents();
    }
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  Future<void> _addHabit(Map<String, dynamic> habit) async {
    final title = habit['title'] as String? ?? 'Habit';
    if (title == 'Drink Water') {
      final existingWaterHabit = _selectedHabits
          .cast<Map<String, dynamic>?>()
          .firstWhere((item) => item?['title'] == title, orElse: () => null);
      if (existingWaterHabit != null) {
        final existingHabitId = existingWaterHabit['id'] as int? ?? 0;
        if (!_isWaterPlanFinished(existingHabitId)) {
          await showInfoAlert(
            context,
            title: 'Water Plan Active',
            message:
                'This water habit still has active tasks. Complete or resolve them first, then you can choose it again.',
            icon: Icons.schedule,
            accentColor: const Color(0xFF0EA5E9),
          );
          return;
        }
      }

      final draft = await Navigator.of(context).push<WaterHabitPlan>(
        MaterialPageRoute(builder: (_) => WaterHabitConfigPage(title: title)),
      );

      if (draft == null || !mounted) {
        return;
      }

      final approved = await showPrettyDialog<bool>(
        context: context,
        icon: Icons.task_alt,
        accentColor: const Color(0xFF0EA5E9),
        title: 'Confirm Water Plan',
        message:
            'Do you want to save this water plan?\n\n${draft.reminderCount} reminders per day, about ${draft.amountPerReminderMl} ml each.',
        barrierDismissible: false,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes'),
          ),
        ],
      );

      if (approved != true) {
        return;
      }

      final result = await ApiService.addHabitFromLibrary(
        title: title,
        token: widget.token,
      );

      if (result['success'] != true &&
          (result['error'] as String?) == 'Habit already added' &&
          existingWaterHabit != null) {
        final existingHabitId = existingWaterHabit['id'] as int? ?? 0;
        final deleteResult = await ApiService.deleteHabit(
          habitId: existingHabitId,
          token: widget.token,
        );
        if (deleteResult['success'] == true) {
          _waterPlans.remove(existingHabitId);
          _waterEvents.removeWhere((event) => event.habitId == existingHabitId);
          await _saveWaterPlans();
          await _saveWaterEvents();
          final retryResult = await ApiService.addHabitFromLibrary(
            title: title,
            token: widget.token,
          );
          if (!mounted) {
            return;
          }
          if (retryResult['success'] == true) {
            final createdHabit = Map<String, dynamic>.from(
              retryResult['data'] as Map,
            );
            final habitId = createdHabit['id'] as int? ?? 0;
            _waterPlans[habitId] = draft.copyWith(
              habitId: habitId,
              title: title,
            );
            await _saveWaterPlans();
            await browser_notifications.ensureNotificationPermission();
            await _loadData();
            await showInfoAlert(
              context,
              title: 'Plan Saved',
              message: 'A new water plan was created successfully.',
              icon: Icons.check_circle_outline,
              accentColor: const Color(0xFF2E7D32),
            );
            return;
          }
        }
      }

      if (!mounted) {
        return;
      }

      if (result['success'] == true) {
        final createdHabit = Map<String, dynamic>.from(result['data'] as Map);
        final habitId = createdHabit['id'] as int? ?? 0;
        _waterPlans[habitId] = draft.copyWith(habitId: habitId, title: title);
        await _saveWaterPlans();
        await browser_notifications.ensureNotificationPermission();
        await _loadData();
        await showInfoAlert(
          context,
          title: 'Plan Saved',
          message: 'Your water plan was saved successfully.',
          icon: Icons.check_circle_outline,
          accentColor: const Color(0xFF2E7D32),
        );
      } else {
        await showInfoAlert(
          context,
          title: 'Could Not Save Plan',
          message: result['error'] as String,
          icon: Icons.error_outline,
          accentColor: const Color(0xFFCB3A31),
        );
      }
      return;
    }

    final result = await ApiService.addHabitFromLibrary(
      title: title,
      token: widget.token,
    );

    if (!mounted) {
      return;
    }

    if (result['success'] == true) {
      await showInfoAlert(
        context,
        title: 'Habit Added',
        message: '$title was added to your habits.',
        icon: Icons.check_circle_outline,
        accentColor: const Color(0xFF2E7D32),
      );
      await _loadData();
    } else {
      await showInfoAlert(
        context,
        title: 'Could Not Add Habit',
        message: result['error'] as String,
        icon: Icons.error_outline,
        accentColor: const Color(0xFFCB3A31),
      );
    }
  }

  Future<void> _completeHabit(int habitId, String title) async {
    final result = await ApiService.completeHabit(
      habitId: habitId,
      token: widget.token,
    );

    if (!mounted) {
      return;
    }

    if (result['success'] == true) {
      await showInfoAlert(
        context,
        title: 'Habit Completed',
        message: '$title completed successfully. You earned +5 points.',
        icon: Icons.emoji_events_outlined,
        accentColor: const Color(0xFF2E7D32),
      );
      await _loadData();
    } else {
      await showInfoAlert(
        context,
        title: 'Could Not Complete Habit',
        message: result['error'] as String,
        icon: Icons.error_outline,
        accentColor: const Color(0xFFCB3A31),
      );
    }
  }

  Future<void> _deleteHabitIfAllowed({
    required int habitId,
    required String title,
    required int totalCompleted,
  }) async {
    if (totalCompleted > 0) {
      await showInfoAlert(
        context,
        title: 'Cannot Delete Habit',
        message:
            'This habit has already been completed. Only habits not done yet can be deleted.',
        icon: Icons.lock_outline,
        accentColor: const Color(0xFFCB3A31),
      );
      return;
    }

    final confirmed = await showPrettyDialog<bool>(
      context: context,
      icon: Icons.delete_outline,
      accentColor: const Color(0xFFCB3A31),
      title: 'Delete Habit',
      message: 'Do you want to remove "$title" from Selected Habits?',
      barrierDismissible: false,
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('No'),
        ),
        const SizedBox(width: 10),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFCB3A31),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    );

    if (confirmed != true) {
      return;
    }

    final result = await ApiService.deleteHabit(
      habitId: habitId,
      token: widget.token,
    );

    if (result['success'] == true) {
      _waterPlans.remove(habitId);
      _waterEvents.removeWhere((event) => event.habitId == habitId);
      await _saveWaterPlans();
      await _saveWaterEvents();
      if (!mounted) {
        return;
      }
      await showInfoAlert(
        context,
        title: 'Habit Deleted',
        message: '"$title" was removed successfully.',
        icon: Icons.check_circle_outline,
        accentColor: const Color(0xFF2E7D32),
      );
      await _loadData();
      return;
    }

    if (!mounted) {
      return;
    }
    await showInfoAlert(
      context,
      title: 'Could Not Delete Habit',
      message: result['error'] as String,
      icon: Icons.error_outline,
      accentColor: const Color(0xFFCB3A31),
    );
  }

  bool _isSelected(String title) {
    if (title == 'Drink Water') {
      final existing = _selectedHabits.cast<Map<String, dynamic>?>().firstWhere(
        (habit) => habit?['title'] == title,
        orElse: () => null,
      );
      if (existing != null) {
        final habitId = existing['id'] as int? ?? 0;
        return !_isWaterPlanFinished(habitId);
      }
    }
    return _selectedHabits.any((habit) => habit['title'] == title);
  }

  bool _isWaterPlanFinished(int habitId) {
    final plan = _waterPlans[habitId];
    if (plan == null) {
      return false;
    }
    return isWaterPlanFinishedFromData(plan, _waterEvents);
  }

  List<WaterReminderEvent> get _pendingWaterEvents {
    final items =
        _waterEvents
            .where(
              (event) =>
                  event.status == 'pending' || event.status == 'awaiting',
            )
            .toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return items;
  }

  List<WaterReminderEvent> get _missedWaterEvents {
    final items =
        _waterEvents.where((event) => event.status == 'missed').toList()
          ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final visibleSelectedHabits = _selectedHabits.where((habit) {
      final habitId = habit['id'] as int? ?? 0;
      final title = habit['title'] as String? ?? '';
      final plan = _waterPlans[habitId];
      if (title == 'Drink Water' &&
          plan != null &&
          _isWaterPlanFinished(habitId)) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Habits')),
      body: AppPageBackground(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const AppSectionTitle(
                title: 'Daily Habits',
                subtitle:
                    'Choose routines, track progress, and stay consistent.',
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFA21CF7), Color(0xFF3B82F6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x261C3FAA),
                      blurRadius: 30,
                      offset: Offset(0, 16),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(
                            Icons.track_changes_outlined,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Your active habits',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${visibleSelectedHabits.length}',
                                style: const TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _StatMiniCard(
                            icon: Icons.menu_book_outlined,
                            title: '${_library.length}',
                            subtitle: 'Library',
                            light: true,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatMiniCard(
                            icon: Icons.water_drop_outlined,
                            title: '${_pendingWaterEvents.length}',
                            subtitle: 'Pending',
                            light: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (_errorMessage != null) ...[
                ErrorBox(message: _errorMessage!),
                const SizedBox(height: 16),
              ],
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                const AppSectionTitle(
                  title: 'Habit Library',
                  subtitle: 'Choose a habit and add it to your daily flow.',
                ),
                const SizedBox(height: 12),
                ..._library.map((habit) {
                  final title = habit['title'] as String? ?? 'Habit';
                  final selected = _isSelected(title);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppGlassCard(
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F8FC),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              habit['icon'] as String? ?? '[]',
                              style: const TextStyle(fontSize: 30),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  habit['description'] as String? ?? '',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: const Color(0xFF6A8193),
                                        height: 1.35,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          FilledButton(
                            onPressed: selected
                                ? null
                                : () => _addHabit(
                                    Map<String, dynamic>.from(habit as Map),
                                  ),
                            child: Text(selected ? 'Added' : 'Add'),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 20),
                const AppSectionTitle(
                  title: 'Selected Habits',
                  subtitle: 'Your active habits ready for action.',
                ),
                const SizedBox(height: 12),
                if (visibleSelectedHabits.isEmpty)
                  const AppGlassCard(
                    child: Text(
                      'No habits selected yet. Add one from the library above.',
                    ),
                  )
                else
                  ...visibleSelectedHabits.map((habit) {
                    final title = habit['title'] as String? ?? 'Habit';
                    final id = habit['id'] as int? ?? 0;
                    final streak = habit['streak'] as int? ?? 0;
                    final totalCompleted =
                        habit['total_completed'] as int? ?? 0;
                    final waterPlan = _waterPlans[id];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppGlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F8FC),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    habit['icon'] as String? ?? '[]',
                                    style: const TextStyle(fontSize: 28),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          _SoftInfoChip(
                                            label:
                                                'Category: ${habit['category'] ?? 'General'}',
                                          ),
                                          _SoftInfoChip(
                                            label: 'Streak: $streak',
                                          ),
                                          _SoftInfoChip(
                                            label: 'Completed: $totalCompleted',
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (waterPlan != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3FAFF),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFDCEFFD),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Daily plan: ${waterPlan.reminderCount} times, ~${waterPlan.amountPerReminderMl} ml each',
                                      style: const TextStyle(
                                        color: Color(0xFF0B7CC1),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Start date: ${_formatDateLabel(waterPlan.startDate)}',
                                      style: const TextStyle(
                                        color: Color(0xFF4C6477),
                                      ),
                                    ),
                                    if (_isWaterPlanFinished(id)) ...[
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Plan finished. You can choose this habit again.',
                                        style: TextStyle(
                                          color: Color(0xFF2E7D32),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: waterPlan != null
                                  ? [
                                      FilledButton.tonalIcon(
                                        onPressed: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  WaterHabitDetailsPage(
                                                    plan: waterPlan,
                                                    events: _waterEvents
                                                        .where(
                                                          (event) =>
                                                              event.habitId ==
                                                              id,
                                                        )
                                                        .toList(),
                                                  ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.visibility_outlined,
                                        ),
                                        label: const Text('View'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: totalCompleted == 0
                                            ? () => _deleteHabitIfAllowed(
                                                habitId: id,
                                                title: title,
                                                totalCompleted: totalCompleted,
                                              )
                                            : null,
                                        icon: const Icon(Icons.delete_outline),
                                        label: const Text('Delete'),
                                      ),
                                    ]
                                  : [
                                      FilledButton.icon(
                                        onPressed: id == 0
                                            ? null
                                            : () => _completeHabit(id, title),
                                        icon: const Icon(Icons.check),
                                        label: const Text('Complete'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: totalCompleted == 0
                                            ? () => _deleteHabitIfAllowed(
                                                habitId: id,
                                                title: title,
                                                totalCompleted: totalCompleted,
                                              )
                                            : null,
                                        icon: const Icon(Icons.delete_outline),
                                        label: const Text('Delete'),
                                      ),
                                    ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                if (_pendingWaterEvents.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const AppSectionTitle(
                    title: 'Pending Water Confirmations',
                    subtitle: 'Confirm whether you completed each reminder.',
                  ),
                  const SizedBox(height: 12),
                  ..._pendingWaterEvents.map((event) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppGlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${event.habitTitle} at ${event.scheduledAt.hour.toString().padLeft(2, '0')}:${event.scheduledAt.minute.toString().padLeft(2, '0')}',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Confirm the reminder and keep your streak growing.',
                              style: TextStyle(color: Color(0xFF4C6477)),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _markReminderMissed(event),
                                    child: const Text('No'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () => _markReminderDone(event),
                                    child: const Text('Yes'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
                if (_missedWaterEvents.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const AppSectionTitle(
                    title: 'Not Completed',
                    subtitle:
                        'These reminders were skipped and need attention.',
                  ),
                  const SizedBox(height: 12),
                  ..._missedWaterEvents.take(10).map((event) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppGlassCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.notifications_off_outlined,
                            color: Color(0xFFCB3A31),
                          ),
                          title: Text(event.habitTitle),
                          subtitle: Text(
                            'Missed at ${_formatDateLabel(event.scheduledAt)} '
                            '${event.scheduledAt.hour.toString().padLeft(2, '0')}:${event.scheduledAt.minute.toString().padLeft(2, '0')}',
                          ),
                          trailing: const Text(
                            'Not done',
                            style: TextStyle(
                              color: Color(0xFFCB3A31),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key, required this.token});

  final String token;

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic> _myStats = {};
  List<dynamic> _leaderboard = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final leaderboardResult = await ApiService.getLeaderboard();
    final myStatsResult = await ApiService.getMyStats(widget.token);

    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = false;
      if (leaderboardResult['success'] != true) {
        _errorMessage = leaderboardResult['error'] as String;
        return;
      }
      if (myStatsResult['success'] != true) {
        _errorMessage = myStatsResult['error'] as String;
        return;
      }
      _leaderboard = List<dynamic>.from(leaderboardResult['data'] as List);
      _myStats = Map<String, dynamic>.from(myStatsResult['data'] as Map);
    });
  }

  @override
  Widget build(BuildContext context) {
    final rank = _myStats['rank']?.toString() ?? '-';
    final points = _myStats['points'] ?? 0;
    final totalCompleted = _myStats['total_completed'] ?? 0;
    final totalUsers = _myStats['total_users'] ?? 0;
    final bestStreak = _myStats['best_streak'] ?? _myStats['streak'] ?? 0;
    final weeklyPoints = _myStats['weekly_points'] ?? totalCompleted * 5;

    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: AppPageBackground(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const AppSectionTitle(
                title: 'See how you compare with others',
                subtitle: 'Your rank, streak, and leaderboard in one place.',
              ),
              const SizedBox(height: 16),
              if (_errorMessage != null) ...[
                ErrorBox(message: _errorMessage!),
                const SizedBox(height: 16),
              ],
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFA21CF7), Color(0xFF2563EB)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x261C3FAA),
                        blurRadius: 30,
                        offset: Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Icon(
                              Icons.emoji_events_outlined,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Your Rank',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 17,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '#$rank',
                                  style: const TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _ProfileHighlightStat(
                              icon: Icons.star_rounded,
                              value: '$points pts',
                              label: 'Total Score',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ProfileHighlightStat(
                              icon: Icons.group_outlined,
                              value: '$totalUsers',
                              label: 'Active Users',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _StatMiniCard(
                        icon: Icons.trending_up_rounded,
                        title: '+$weeklyPoints pts',
                        subtitle: 'This Week',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatMiniCard(
                        icon: Icons.workspace_premium_outlined,
                        title: '$bestStreak days',
                        subtitle: 'Best Streak',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                AppGlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppSectionTitle(
                        title: 'Leaderboard',
                        subtitle: 'See how everyone is progressing this week.',
                      ),
                      const SizedBox(height: 16),
                      ..._leaderboard.map((user) {
                        final userRank = user['rank'] as int? ?? 0;
                        final isCurrentUser =
                            user['username'] == _myStats['username'];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _LeaderboardRow(
                            rank: userRank,
                            username: user['username'] as String? ?? 'User',
                            points: user['points'] as int? ?? 0,
                            subtitle:
                                'Completed: ${user['total_completed'] ?? 0}',
                            isCurrentUser: isCurrentUser,
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.token, required this.userId});

  final String token;
  final int userId;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  static const String _waterPlansLegacyStorageKey = 'habitquest_water_plans';
  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _history = [];
  List<WaterReminderEvent> _waterHistoryEvents = [];
  List<WaterReminderEvent> _missedEvents = [];
  List<WaterHabitPlan> _completedWaterPlans = [];

  String get _waterPlansStorageKey =>
      'habitquest_water_plans_user_${widget.userId}';
  String get _waterEventsStorageKey =>
      'habitquest_water_events_user_${widget.userId}';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.getHistory(widget.token);
    final prefs = await SharedPreferences.getInstance();
    final rawEvents = prefs.getString(_waterEventsStorageKey);
    final rawPlans =
        prefs.getString(_waterPlansStorageKey) ??
        prefs.getString(_waterPlansLegacyStorageKey);
    final storedEvents = rawEvents == null || rawEvents.isEmpty
        ? <WaterReminderEvent>[]
        : (jsonDecode(rawEvents) as List)
              .map(
                (item) => WaterReminderEvent.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList();
    final storedPlans = rawPlans == null || rawPlans.isEmpty
        ? <WaterHabitPlan>[]
        : (jsonDecode(rawPlans) as List)
              .map(
                (item) => WaterHabitPlan.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList();

    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = false;
      if (result['success'] == true) {
        _history = List<dynamic>.from(result['data'] as List);
        _waterHistoryEvents = [...storedEvents]
          ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
        _missedEvents =
            storedEvents.where((event) => event.status == 'missed').toList()
              ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
        _completedWaterPlans =
            storedPlans
                .where(
                  (plan) => isWaterPlanFinishedFromData(plan, storedEvents),
                )
                .toList()
              ..sort((a, b) => b.startDate.compareTo(a.startDate));
      } else {
        _errorMessage = result['error'] as String;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalHistoryItems = _history.length;
    final completedPlans = _completedWaterPlans.length;
    final missedCount = _missedEvents.length;

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: AppPageBackground(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const AppSectionTitle(
                title: 'Your progress history',
                subtitle:
                    'Review completed habits, water plans, and missed reminders.',
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFA21CF7), Color(0xFF3B82F6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x261C3FAA),
                      blurRadius: 30,
                      offset: Offset(0, 16),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'History overview',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$totalHistoryItems completed actions',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _ProfileHighlightStat(
                            icon: Icons.water_drop_outlined,
                            value: '$completedPlans',
                            label: 'Water Plans',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ProfileHighlightStat(
                            icon: Icons.warning_amber_rounded,
                            value: '$missedCount',
                            label: 'Missed',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (_errorMessage != null) ...[
                ErrorBox(message: _errorMessage!),
                const SizedBox(height: 16),
              ],
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_history.isEmpty)
                const AppGlassCard(child: Text('No completed habits yet.'))
              else ...[
                const AppSectionTitle(
                  title: 'Completed Habits',
                  subtitle: 'A timeline of habits you already finished.',
                ),
                const SizedBox(height: 12),
                ..._history.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppGlassCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F8FC),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            item['habit_icon'] as String? ?? '[]',
                            style: const TextStyle(fontSize: 28),
                          ),
                        ),
                        title: Text(item['habit_title'] as String? ?? 'Habit'),
                        subtitle: Text(
                          _formatDate(item['completed_at'] as String?),
                        ),
                        trailing: Text(
                          '+${item['points_earned'] ?? 0} pts',
                          style: const TextStyle(
                            color: Color(0xFF8B5CF6),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
              if (_completedWaterPlans.isNotEmpty) ...[
                const SizedBox(height: 20),
                const AppSectionTitle(
                  title: 'Completed Water Plans',
                  subtitle: 'Finished water routines you can review anytime.',
                ),
                const SizedBox(height: 12),
                ..._completedWaterPlans.map((plan) {
                  final events = storedEventsForPlan(plan.habitId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppGlassCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3FAFF),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.water_drop_outlined,
                            color: Color(0xFF0EA5E9),
                          ),
                        ),
                        title: Text(plan.title),
                        subtitle: Text(
                          '${plan.liters.toStringAsFixed(plan.liters.truncateToDouble() == plan.liters ? 0 : 1)}L • '
                          '${plan.reminderCount} reminders • ${_formatDateLabel(plan.startDate)}',
                        ),
                        trailing: FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => WaterHabitDetailsPage(
                                  plan: plan,
                                  events: events,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.visibility_outlined),
                          label: const Text('View'),
                        ),
                      ),
                    ),
                  );
                }),
              ],
              if (_missedEvents.isNotEmpty) ...[
                const SizedBox(height: 20),
                const AppSectionTitle(
                  title: 'Missed Water Reminders',
                  subtitle: 'A quick view of reminders that were skipped.',
                ),
                const SizedBox(height: 12),
                ..._missedEvents.take(10).map((event) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppGlassCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFCB3A31),
                        ),
                        title: Text(event.habitTitle),
                        subtitle: Text(
                          'Missed ${_formatDateLabel(event.scheduledAt)} '
                          '${event.scheduledAt.hour.toString().padLeft(2, '0')}:'
                          '${event.scheduledAt.minute.toString().padLeft(2, '0')}',
                        ),
                        trailing: const Text(
                          'Not done',
                          style: TextStyle(
                            color: Color(0xFFCB3A31),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String? value) {
    if (value == null) {
      return 'Unknown date';
    }
    try {
      final date = DateTime.parse(value).toLocal();
      return '${date.day}.${date.month}.${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return value;
    }
  }

  List<WaterReminderEvent> storedEventsForPlan(int habitId) {
    return _waterHistoryEvents
        .where((event) => event.habitId == habitId)
        .toList();
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.token,
    required this.fallbackUser,
    required this.onLogout,
  });

  final String token;
  final Map<String, dynamic> fallbackUser;
  final VoidCallback onLogout;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic> _profile = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.getProfile(widget.token);

    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = false;
      if (result['success'] == true) {
        _profile = Map<String, dynamic>.from(result['data'] as Map);
      } else {
        _errorMessage = result['error'] as String;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile.isEmpty ? widget.fallbackUser : _profile;
    final username = profile['username'] as String? ?? 'User';
    final points = profile['points'] as int? ?? 0;
    final rank = profile['rank'] as int? ?? 0;
    final selectedHabitsCount = profile['selected_habits_count'] as int? ?? 0;
    final achievements = [
      (
        icon: '🎯',
        title: 'First Step',
        subtitle: 'Created your first habit',
        unlocked: selectedHabitsCount >= 1,
      ),
      (
        icon: '🔥',
        title: 'Week Warrior',
        subtitle: 'Maintained a 7-day streak',
        unlocked: points >= 35,
      ),
      (
        icon: '👑',
        title: 'Consistency King',
        subtitle: 'Maintained a 30-day streak',
        unlocked: points >= 150,
      ),
      (
        icon: '✨',
        title: 'Perfect Week',
        subtitle: 'Completed all habits for 7 days',
        unlocked: points >= 70,
      ),
      (
        icon: '🏆',
        title: 'Top 10',
        subtitle: 'Reached top 10 on leaderboard',
        unlocked: rank > 0 && rank <= 10,
      ),
      (
        icon: '💯',
        title: 'Century Club',
        subtitle: 'Earned 100 total points',
        unlocked: points >= 100,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: AppPageBackground(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (_errorMessage != null) ...[
                ErrorBox(message: _errorMessage!),
                const SizedBox(height: 16),
              ],
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                const AppSectionTitle(
                  title: 'Your account and achievements',
                  subtitle: 'Track your progress and unlocked milestones.',
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFA21CF7), Color(0xFF3B82F6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x261C3FAA),
                        blurRadius: 28,
                        offset: Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 36,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.18,
                            ),
                            child: Text(
                              username.isEmpty
                                  ? 'U'
                                  : username[0].toUpperCase(),
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  username,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.phone_iphone_outlined,
                                      size: 18,
                                      color: Colors.white70,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        profile['phone_number'] as String? ??
                                            '',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: _ProfileHighlightStat(
                              icon: Icons.star_rounded,
                              value: '$points',
                              label: 'Total Score',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ProfileHighlightStat(
                              icon: Icons.track_changes_outlined,
                              value: '$selectedHabitsCount',
                              label: 'Active Habits',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ProfileHighlightStat(
                              icon: Icons.workspace_premium_outlined,
                              value:
                                  '${achievements.where((item) => item.unlocked).length}',
                              label: 'Achievements',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                AppGlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppSectionTitle(
                        title: 'Achievements',
                        subtitle: 'Badges you unlock as you build consistency.',
                      ),
                      const SizedBox(height: 16),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: achievements.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.95,
                            ),
                        itemBuilder: (context, index) {
                          final item = achievements[index];
                          return _AchievementCard(
                            icon: item.icon,
                            title: item.title,
                            subtitle: item.subtitle,
                            unlocked: item.unlocked,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE24A4A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: widget.onLogout,
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.unlocked,
  });

  final String icon;
  final String title;
  final String subtitle;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: unlocked ? const Color(0xFFF9F5FF) : const Color(0xFFF9FBFD),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: unlocked ? const Color(0xFFE5C9FF) : const Color(0xFFE6EDF5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 28)),
          const SizedBox(height: 14),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: unlocked
                  ? const Color(0xFF12324B)
                  : const Color(0xFF7A8EA0),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              height: 1.35,
              color: unlocked
                  ? const Color(0xFF4C6477)
                  : const Color(0xFF97A9B7),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHighlightStat extends StatelessWidget {
  const _ProfileHighlightStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white70, size: 22),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatMiniCard extends StatelessWidget {
  const _StatMiniCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.light = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: light ? Colors.white.withValues(alpha: 0.14) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: light
            ? Border.all(color: Colors.white.withValues(alpha: 0.14))
            : Border.all(color: const Color(0xFFE5EDF6)),
        boxShadow: light
            ? null
            : const [
                BoxShadow(
                  color: Color(0x120B4F7A),
                  blurRadius: 18,
                  offset: Offset(0, 10),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: light ? Colors.white70 : const Color(0xFF8B5CF6),
            size: 22,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: light ? Colors.white : const Color(0xFF12324B),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: light ? Colors.white70 : const Color(0xFF6A8193),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SoftInfoChip extends StatelessWidget {
  const _SoftInfoChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8FC),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFE3ECF5)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF4C6477),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.rank,
    required this.username,
    required this.points,
    required this.subtitle,
    required this.isCurrentUser,
  });

  final int rank;
  final String username;
  final int points;
  final String subtitle;
  final bool isCurrentUser;

  Color get _rankColor {
    if (rank == 1) {
      return const Color(0xFFF4B400);
    }
    if (rank == 2) {
      return const Color(0xFF98A2B3);
    }
    if (rank == 3) {
      return const Color(0xFFF97316);
    }
    return const Color(0xFFE9EEF5);
  }

  Color get _rankTextColor {
    if (rank <= 3) {
      return Colors.white;
    }
    return const Color(0xFF5F7284);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? const Color(0xFFFDF4FF)
            : const Color(0xFFF9FBFD),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isCurrentUser
              ? const Color(0xFFD946EF)
              : const Color(0x00000000),
          width: isCurrentUser ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _rankColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$rank',
              style: TextStyle(
                color: _rankTextColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        username,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF12324B),
                        ),
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 8),
                      const Text(
                        '(You)',
                        style: TextStyle(
                          color: Color(0xFF8B5CF6),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: Color(0xFF6A8193)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$points pts',
            style: const TextStyle(
              color: Color(0xFF8B5CF6),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class WaterHabitConfigPage extends StatefulWidget {
  const WaterHabitConfigPage({super.key, required this.title});

  final String title;

  @override
  State<WaterHabitConfigPage> createState() => _WaterHabitConfigPageState();
}

class _WaterHabitConfigPageState extends State<WaterHabitConfigPage> {
  double _selectedLiters = 2;
  String _reminderMode = 'interval';
  int _everyHours = 3;
  TimeOfDay _fromTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _toTime = const TimeOfDay(hour: 23, minute: 0);
  final List<TimeOfDay> _specificTimes = [];
  DateTime? _selectedDate;

  int get _dailyReminderCount {
    if (_reminderMode == 'interval') {
      final startMinutes = (_fromTime.hour * 60) + _fromTime.minute;
      final endMinutes = (_toTime.hour * 60) + _toTime.minute;
      if (endMinutes <= startMinutes) {
        return 0;
      }
      final diffHours = (endMinutes - startMinutes) / 60;
      return (diffHours / _everyHours).floor() + 1;
    }
    return _specificTimes.length;
  }

  int get _amountPerReminderMl {
    if (_dailyReminderCount == 0) {
      return 0;
    }
    return ((_selectedLiters * 1000) / _dailyReminderCount).round();
  }

  Future<void> _pickDate() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _selectedDate ?? now,
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime({required bool isFrom, TimeOfDay? initial}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial ?? (isFrom ? _fromTime : _toTime),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      if (_reminderMode == 'interval') {
        if (isFrom) {
          _fromTime = picked;
        } else {
          _toTime = picked;
        }
      } else {
        _specificTimes.add(picked);
        _specificTimes.sort((a, b) {
          final aMinutes = (a.hour * 60) + a.minute;
          final bMinutes = (b.hour * 60) + b.minute;
          return aMinutes.compareTo(bMinutes);
        });
      }
    });
  }

  Future<void> _showValidationMessage(String message) async {
    await showPrettyDialog<void>(
      context: context,
      icon: Icons.info_outline,
      accentColor: const Color(0xFF0EA5E9),
      title: 'Check Required Fields',
      message: message,
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    );
  }

  Future<void> _savePlan() async {
    if (_selectedDate == null) {
      await _showValidationMessage('Выберите дату начала плана.');
      return;
    }
    if (_reminderMode == 'interval') {
      final startMinutes = (_fromTime.hour * 60) + _fromTime.minute;
      final endMinutes = (_toTime.hour * 60) + _toTime.minute;
      if (endMinutes <= startMinutes) {
        await _showValidationMessage('Выберите корректное время From и To.');
        return;
      }
    } else if (_specificTimes.isEmpty) {
      await _showValidationMessage('Выберите хотя бы одно конкретное время.');
      return;
    }
    if (_dailyReminderCount == 0) {
      await _showValidationMessage(
        'План напоминаний пустой. Выберите параметры.',
      );
      return;
    }

    final plan = WaterHabitPlan(
      habitId: 0,
      title: widget.title,
      liters: _selectedLiters,
      reminderMode: _reminderMode,
      everyHours: _everyHours,
      fromHour: _fromTime.hour,
      fromMinute: _fromTime.minute,
      toHour: _toTime.hour,
      toMinute: _toTime.minute,
      specificTimes: _specificTimes.map(_storeTime).toList(),
      startDateIso: DateUtils.dateOnly(_selectedDate!).toIso8601String(),
      createdAtIso: DateTime.now().toIso8601String(),
    );

    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(plan);
  }

  Widget _literOption(double liters) {
    final isSelected = _selectedLiters == liters;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedLiters = liters),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFE7F9EF) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF66BB6A)
                  : const Color(0xFFE3ECF3),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              const Icon(Icons.local_drink_outlined, color: Color(0xFF4C6477)),
              const SizedBox(height: 8),
              Text(
                '${liters.toStringAsFixed(liters.truncateToDouble() == liters ? 0 : 1)}L',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text('per day'),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(
        context,
      ).copyWith(scaffoldBackgroundColor: const Color(0xFFF7FBFF)),
      child: Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: AppPageBackground(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7BA8FF), Color(0xFF7B6CFF)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x220B4F7A),
                        blurRadius: 26,
                        offset: Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Water habit',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_selectedLiters.toStringAsFixed(_selectedLiters.truncateToDouble() == _selectedLiters ? 0 : 1)}L per day',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _reminderMode == 'interval'
                            ? 'Every $_everyHours h • ${_formatTime(_fromTime)}-${_formatTime(_toTime)}'
                            : _specificTimes.isEmpty
                            ? 'Specific times not chosen'
                            : _specificTimes.map(_formatTime).join(', '),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const AppSectionTitle(
                  title: 'Daily Amount',
                  subtitle: 'Choose how much water you want to drink today.',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _literOption(0.5),
                    const SizedBox(width: 10),
                    _literOption(1),
                    const SizedBox(width: 10),
                    _literOption(2),
                    const SizedBox(width: 10),
                    _literOption(3),
                  ],
                ),
                const SizedBox(height: 24),
                const AppSectionTitle(
                  title: 'Reminders',
                  subtitle: 'Pick an interval or choose exact reminder times.',
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RadioListTile<String>(
                          value: 'interval',
                          groupValue: _reminderMode,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Every N hours'),
                          onChanged: (value) =>
                              setState(() => _reminderMode = value!),
                        ),
                        if (_reminderMode == 'interval') ...[
                          Row(
                            children: [
                              const Text('Every'),
                              const SizedBox(width: 12),
                              DropdownButton<int>(
                                value: _everyHours,
                                items: const [1, 2, 3, 4, 6, 8]
                                    .map(
                                      (value) => DropdownMenuItem(
                                        value: value,
                                        child: Text('$value'),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _everyHours = value);
                                  }
                                },
                              ),
                              const SizedBox(width: 8),
                              const Text('hours'),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _pickTime(isFrom: true),
                                  icon: const Icon(Icons.schedule),
                                  label: Text('From ${_formatTime(_fromTime)}'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _pickTime(isFrom: false),
                                  icon: const Icon(Icons.schedule),
                                  label: Text('To ${_formatTime(_toTime)}'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RadioListTile<String>(
                          value: 'specific',
                          groupValue: _reminderMode,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Specific times'),
                          onChanged: (value) =>
                              setState(() => _reminderMode = value!),
                        ),
                        if (_reminderMode == 'specific') ...[
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _specificTimes
                                .map(
                                  (time) => Chip(
                                    label: Text(_formatTime(time)),
                                    onDeleted: () {
                                      setState(
                                        () => _specificTimes.remove(time),
                                      );
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => _pickTime(
                              isFrom: false,
                              initial: const TimeOfDay(hour: 9, minute: 0),
                            ),
                            icon: const Icon(Icons.add_alarm),
                            label: const Text('Add time'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F8E9),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFD7EDC2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Color(0xFF66BB6A)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Daily plan',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _dailyReminderCount == 0
                                  ? 'Complete reminder settings to see your plan.'
                                  : '$_dailyReminderCount times per day • ~$_amountPerReminderMl ml each',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const AppSectionTitle(
                  title: 'Select Date',
                  subtitle: 'This plan will be scheduled for the chosen day.',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          _selectedDate == null
                              ? 'Add date'
                              : _formatDateLabel(_selectedDate!),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    onPressed: _savePlan,
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WaterHabitDetailsPage extends StatelessWidget {
  const WaterHabitDetailsPage({
    super.key,
    required this.plan,
    required this.events,
  });

  final WaterHabitPlan plan;
  final List<WaterReminderEvent> events;

  @override
  Widget build(BuildContext context) {
    final sortedEvents = [...events]
      ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

    return Scaffold(
      appBar: AppBar(title: Text(plan.title)),
      body: AppPageBackground(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE0F2FE), Color(0xFFF3E8FF)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFD0E6F7)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x140B4F7A),
                    blurRadius: 24,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Saved water plan',
                    style: TextStyle(color: Color(0xFF4C6477)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${plan.liters.toStringAsFixed(plan.liters.truncateToDouble() == plan.liters ? 0 : 1)}L per day',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF12324B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    plan.usesIntervalMode
                        ? 'Every ${plan.everyHours} hours from ${_formatTime(plan.fromTime)} to ${_formatTime(plan.toTime)}'
                        : 'Specific times: ${plan.specificTimeValues.map(_formatTime).join(', ')}',
                  ),
                  const SizedBox(height: 8),
                  Text('Start date: ${_formatDateLabel(plan.startDate)}'),
                  Text(
                    'Daily plan: ${plan.reminderCount} times, ~${plan.amountPerReminderMl} ml each',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const AppSectionTitle(
              title: 'Reminder Log',
              subtitle:
                  'A full timeline of reminders and their completion state.',
            ),
            const SizedBox(height: 12),
            if (sortedEvents.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text('No reminder activity yet.'),
                ),
              )
            else
              ...sortedEvents.take(20).map((event) {
                final statusColor = event.status == 'done'
                    ? const Color(0xFF2E7D32)
                    : event.status == 'missed'
                    ? const Color(0xFFCB3A31)
                    : const Color(0xFF0B7CC1);
                final statusLabel = event.status == 'done'
                    ? 'Completed'
                    : event.status == 'missed'
                    ? 'Missed'
                    : 'Waiting';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.water_drop_outlined,
                        color: statusColor,
                      ),
                      title: Text(
                        '${_formatDateLabel(event.scheduledAt)} '
                        '${event.scheduledAt.hour.toString().padLeft(2, '0')}:'
                        '${event.scheduledAt.minute.toString().padLeft(2, '0')}',
                      ),
                      subtitle: Text(
                        '${event.amountMl} ml • ${event.liters}L plan',
                      ),
                      trailing: Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final authTheme = Theme.of(context).copyWith(
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0EA5E9),
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xFFF4F8FC),
      textTheme: Theme.of(context).textTheme.apply(
        bodyColor: const Color(0xFF111111),
        displayColor: const Color(0xFF12324B),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: Color(0xFFD8E7F3)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FBFE),
        labelStyle: const TextStyle(color: Color(0xFF4C6477)),
        hintStyle: const TextStyle(color: Color(0xFF8AA0B2)),
        floatingLabelStyle: const TextStyle(color: Color(0xFF0B7CC1)),
        prefixIconColor: const Color(0xFF4C6477),
        suffixIconColor: const Color(0xFF4C6477),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFD7E3EE)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF0EA5E9), width: 1.4),
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: Color(0xFF111111),
        selectionColor: Color(0x330EA5E9),
        selectionHandleColor: Color(0xFF0EA5E9),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF0EA5E9),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF12324B),
          side: const BorderSide(color: Color(0xFFC7D8E6)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: const Color(0xFF0B7CC1)),
      ),
    );

    return Theme(
      data: authTheme,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFF7FBFF), Color(0xFFEAF4FB), Color(0xFFFDFEFF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFEAF7FF), Color(0xFFDDF1FF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(color: const Color(0xFFCFE5F5)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x140B4F7A),
                              blurRadius: 24,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF12324B),
                                  ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              subtitle,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(color: const Color(0xFF4C6477)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: DefaultTextStyle.merge(
                            style: const TextStyle(color: Color(0xFF183B56)),
                            child: child,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ErrorBox extends StatelessWidget {
  const ErrorBox({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF4C7C7)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFCB3A31)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF8F2D26)),
            ),
          ),
        ],
      ),
    );
  }
}

class InfoBox extends StatelessWidget {
  const InfoBox({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F8FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFCDE4F8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF285A7A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: const TextStyle(
              fontSize: 18,
              letterSpacing: 2,
              fontWeight: FontWeight.w700,
              color: Color(0xFF12324B),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(label),
      ],
    );
  }
}

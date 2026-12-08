class AttendanceModel {
  final int id;
  final int? employeeId;
  final String? employee;
  final String? avatarUrl;
  final String? clockIn;
  final String? clockOut;
  final String? totalHours;
  final String status;
  final String date;

  /*
   * Everything below was already on the wire and thrown away.
   *
   * The API has always sent the coordinates, whether they were checked
   * against a work site, how far off the person was and what overtime was
   * recorded. The app parsed eight fields, drew six of them in a row that
   * could not be tapped, and dropped the rest — so the detail an HR officer
   * opens a record to see simply did not exist on the phone.
   */

  /// Whether the clock-in was checked against a site, and the verdict.
  /// Carried as a label from the server so the phone never has to invent the
  /// wording for "not verified — no GPS".
  final String? locationStatus;
  final String? locationLabel;
  final bool locationChecked;

  final double? clockInLat;
  final double? clockInLng;
  final double? clockOutLat;
  final double? clockOutLng;

  /// How far from the work site, in metres. Null for two different reasons —
  /// no fence set, or no fix — which is why locationChecked exists.
  final int? distanceMetres;

  final double? overtimeHours;
  final int? clientId;

  const AttendanceModel({
    required this.id,
    this.employeeId,
    this.employee,
    this.avatarUrl,
    this.clockIn,
    this.clockOut,
    this.totalHours,
    required this.status,
    required this.date,
    this.locationStatus,
    this.locationLabel,
    this.locationChecked = false,
    this.clockInLat,
    this.clockInLng,
    this.clockOutLat,
    this.clockOutLng,
    this.distanceMetres,
    this.overtimeHours,
    this.clientId,
  });

  bool get isClockedIn => clockIn != null && clockOut == null;
  bool get isClockedOut => clockIn != null && clockOut != null;

  bool get hasClockInFix => clockInLat != null && clockInLng != null;
  bool get hasClockOutFix => clockOutLat != null && clockOutLng != null;

  /// True only when the location was checked AND failed. "Not verified" is
  /// not the same as "away from site", and showing a red flag for a missing
  /// GPS fix would accuse somebody of something their phone did.
  bool get wasAwayFromSite => locationStatus == 'outside';

  bool get wasOnSite => locationStatus == 'verified';

  static double? _toDouble(dynamic v) =>
      v == null ? null : double.tryParse(v.toString());

  static int? _toInt(dynamic v) =>
      v == null ? null : int.tryParse(v.toString().split('.').first);

  factory AttendanceModel.fromJson(Map<String, dynamic> j) => AttendanceModel(
        id: j['id'],
        employeeId: _toInt(j['employee_id']),
        employee: j['employee_name'] ?? j['employee'],
        avatarUrl: j['avatar_url'],
        clockIn: j['clock_in'],
        clockOut: j['clock_out'],
        totalHours: (j['hours_worked'] ?? j['total_hours'])?.toString(),
        status: j['status'] ?? 'present',
        date: j['date'] ?? '',
        locationStatus: j['location_status'],
        locationLabel: j['location_label'],
        locationChecked: j['location_checked'] == true,
        clockInLat: _toDouble(j['clock_in_lat']),
        clockInLng: _toDouble(j['clock_in_lng']),
        clockOutLat: _toDouble(j['clock_out_lat']),
        clockOutLng: _toDouble(j['clock_out_lng']),
        distanceMetres: _toInt(j['distance_metres']),
        overtimeHours: _toDouble(j['overtime_hours']),
        clientId: _toInt(j['client_id']),
      );
}

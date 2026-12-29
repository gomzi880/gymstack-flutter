class GymDetails {
  final int id;
  final String name;
  final String? ownerName;
  final String? email;
  final String? address;
  final String? phone;
  final String? logo;
  final String? latitude;
  final String? longitude;
  final int? allowedRadius;

  GymDetails({
    this.id = 0,
    this.name = '',
    this.ownerName,
    this.email,
    this.address,
    this.phone,
    this.logo,
    this.latitude,
    this.longitude,
    this.allowedRadius,
  });

  factory GymDetails.fromJson(Map<String, dynamic> json) {
    return GymDetails(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      ownerName: json['owner_name']?.toString(),
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      phone: json['phone']?.toString(),
      logo: (json['logo'] ?? json['logo_url'])?.toString(),
      latitude: json['latitude']?.toString(),
      longitude: json['longitude']?.toString(),
      allowedRadius: _toIntOrNull(json['allowed_radius']),
    );
  }
}

class User {
  final int id;
  final String name;
  final String email;
  final String? role;
  final String? gymName;
  final String? status;
  final String? subscriptionExpiresAt;

  User({
    this.id = 0,
    this.name = '',
    this.email = '',
    this.role,
    this.gymName,
    this.status,
    this.subscriptionExpiresAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString(),
      gymName: json['gym_name']?.toString(),
      status: json['status']?.toString(),
      subscriptionExpiresAt: json['subscription_expires_at']?.toString(),
    );
  }
}

class LoginResponse {
  final String? accessToken;
  final String? token;
  final User? user;
  final GymDetails? gym;
  final Member? member;
  final String? role;

  LoginResponse({
    this.accessToken,
    this.token,
    this.user,
    this.gym,
    this.member,
    this.role,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      accessToken: json['access_token']?.toString(),
      token: json['token']?.toString(),
      user: json['user'] is Map<String, dynamic>
          ? User.fromJson(json['user'] as Map<String, dynamic>)
          : null,
      gym: json['gym'] is Map<String, dynamic>
          ? GymDetails.fromJson(json['gym'] as Map<String, dynamic>)
          : null,
      member: json['member'] is Map<String, dynamic>
          ? Member.fromJson(json['member'] as Map<String, dynamic>)
          : null,
      role: json['role']?.toString(),
    );
  }
}

class Invoice {
  final int id;
  final int? memberMembershipId;
  final String? feeCategory;
  final String? date;
  final double amount;
  final double paidAmount;
  final double balance;
  final String? status;
  final String? paymentMode;

  Invoice({
    this.id = 0,
    this.memberMembershipId,
    this.feeCategory,
    this.date,
    this.amount = 0.0,
    this.paidAmount = 0.0,
    this.balance = 0.0,
    this.status,
    this.paymentMode,
  });

  factory Invoice.fromJson(Map<String, dynamic> json) {
    return Invoice(
      id: _toIntOrNull(json['id']) ?? 0,
      memberMembershipId: _toIntOrNull(json['member_membership_id']),
      feeCategory: json['fee_category']?.toString(),
      date: json['date']?.toString(),
      amount: _toDouble(json['amount']),
      paidAmount: _toDouble(json['paid_amount']),
      balance: _toDouble(json['balance']),
      status: json['status']?.toString(),
      paymentMode: json['payment_mode']?.toString(),
    );
  }
}

class MemberMembershipRecord {
  final int id;
  final int? membershipId;
  final String planType;
  final int? trainerId;
  final String? trainerName;
  final int? totalSessions;
  final int? remainingSessions;
  final String? startDate;
  final String? endDate;
  final double totalAmount;
  final double paidAmount;
  final double balanceAmount;
  final String? status;
  final String? planName;
  final int durationMonths;

  MemberMembershipRecord({
    this.id = 0,
    this.membershipId,
    this.planType = 'GYM',
    this.trainerId,
    this.trainerName,
    this.totalSessions,
    this.remainingSessions,
    this.startDate,
    this.endDate,
    this.totalAmount = 0.0,
    this.paidAmount = 0.0,
    this.balanceAmount = 0.0,
    this.status,
    this.planName,
    this.durationMonths = 1,
  });

  bool get isPt => planType.toUpperCase() == 'PT';

  factory MemberMembershipRecord.fromJson(Map<String, dynamic> json) {
    final pkg = json['membership'];
    final trn = json['trainer'];
    final rawType = (json['plan_type'] ?? (pkg is Map ? pkg['plan_type'] : null))
            ?.toString()
            .toUpperCase() ??
        'GYM';
    return MemberMembershipRecord(
      id: (json['id'] as num?)?.toInt() ?? 0,
      membershipId: _toIntOrNull(json['membership_id']),
      planType: rawType == 'PT' ? 'PT' : 'GYM',
      trainerId: _toIntOrNull(json['trainer_id']),
      trainerName: trn is Map ? trn['name']?.toString() : null,
      totalSessions: _toIntOrNull(json['total_sessions']) ??
          (pkg is Map ? _toIntOrNull(pkg['total_sessions']) : null),
      remainingSessions: _toIntOrNull(json['remaining_sessions']),
      startDate: json['start_date']?.toString(),
      endDate: json['end_date']?.toString(),
      totalAmount: _toDouble(json['total_amount']),
      paidAmount: _toDouble(json['paid_amount']),
      balanceAmount: _toDouble(json['balance_amount']),
      status: json['status']?.toString(),
      planName: pkg is Map ? pkg['name']?.toString() : null,
      durationMonths:
          pkg is Map ? ((pkg['duration'] as num?)?.toInt() ?? 1) : 1,
    );
  }
}

class MemberCheckInRecord {
  final int id;
  final String? checkInTime;
  final String status;

  MemberCheckInRecord({
    this.id = 0,
    this.checkInTime,
    this.status = 'Allowed',
  });

  factory MemberCheckInRecord.fromJson(Map<String, dynamic> json) {
    return MemberCheckInRecord(
      id: (json['id'] as num?)?.toInt() ?? 0,
      checkInTime: json['check_in_time']?.toString(),
      status: json['status']?.toString() ?? 'Allowed',
    );
  }
}

class Member {
  final int id;
  final String? memberId;
  final String name;
  final String? email;
  final String? mobile;
  final String? phone;
  final String? gender;
  final String? group;
  final String? bloodGroup;
  final String? address;
  final String? dob;
  final String? createdAt;
  final String? status;
  final String? membershipName;
  final String? membershipEndDate;
  final double? dueAmount;
  final String? imagePath;
  final List<Invoice>? invoices;
  final List<MemberMembershipRecord>? memberMemberships;
  final List<PtSessionLog>? ptSessionLogs;
  final List<MemberCheckInRecord>? checkIns;
  final List<BodyMeasurement>? bodyMeasurements;
  final WorkoutPlan? workoutPlan;
  final DietPlan? dietPlan;
  final String? gymName;
  final String? gymLogo;

  Member({
    this.id = 0,
    this.memberId,
    this.name = '',
    this.email,
    this.mobile,
    this.phone,
    this.gender,
    this.group,
    this.bloodGroup,
    this.address,
    this.dob,
    this.createdAt,
    this.status = 'Active',
    this.membershipName,
    this.membershipEndDate,
    this.dueAmount = 0.0,
    this.imagePath,
    this.invoices,
    this.memberMemberships,
    this.ptSessionLogs,
    this.checkIns,
    this.bodyMeasurements,
    this.workoutPlan,
    this.dietPlan,
    this.gymName,
    this.gymLogo,
  });

  factory Member.fromJson(Map<String, dynamic> json) {
    final rawMemberships = (json['member_memberships'] as List?) ??
        (json['memberMemberships'] as List?);
    final rawPtLogs = (json['pt_session_logs'] as List?) ??
        (json['ptSessionLogs'] as List?);
    final rawCheckIns =
        (json['check_ins'] as List?) ?? (json['checkIns'] as List?);
    return Member(
      id: _toIntOrNull(json['id']) ?? 0,
      memberId: json['member_id']?.toString(),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString(),
      mobile: json['mobile']?.toString(),
      phone: json['phone']?.toString(),
      gender: json['gender']?.toString(),
      group: json['group']?.toString(),
      bloodGroup: json['blood_group']?.toString(),
      address: json['address']?.toString(),
      dob: json['dob']?.toString(),
      createdAt: json['created_at']?.toString(),
      status: json['status']?.toString() ?? 'Active',
      membershipName: json['MembershipName']?.toString(),
      membershipEndDate: json['date']?.toString(),
      dueAmount: json['balance_amount'] == null
          ? 0.0
          : _toDouble(json['balance_amount']),
      imagePath: json['image_path']?.toString(),
      invoices: (json['invoices'] as List?)
          ?.whereType<Map<String, dynamic>>()
          .map(Invoice.fromJson)
          .toList(),
      memberMemberships: rawMemberships
          ?.whereType<Map>()
          .map((e) => MemberMembershipRecord.fromJson(
              Map<String, dynamic>.from(e)))
          .toList(),
      ptSessionLogs: rawPtLogs
          ?.whereType<Map>()
          .map((e) => PtSessionLog.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      checkIns: rawCheckIns
          ?.whereType<Map>()
          .map((e) =>
              MemberCheckInRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      bodyMeasurements: (json['body_measurements'] as List?)
          ?.whereType<Map<String, dynamic>>()
          .map(BodyMeasurement.fromJson)
          .toList(),
      workoutPlan: json['workout_plan'] is Map<String, dynamic>
          ? WorkoutPlan.fromJson(json['workout_plan'] as Map<String, dynamic>)
          : null,
      dietPlan: json['diet_plan'] is Map<String, dynamic>
          ? DietPlan.fromJson(json['diet_plan'] as Map<String, dynamic>)
          : null,
      gymName: json['gym_name']?.toString(),
      gymLogo: json['gym_logo']?.toString(),
    );
  }
}

class StateResponse {
  final int id;
  final String name;

  StateResponse({required this.id, required this.name});

  factory StateResponse.fromJson(Map<String, dynamic> json) {
    return StateResponse(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
    );
  }
}

class CityResponse {
  final int id;
  final String name;

  CityResponse({required this.id, required this.name});

  factory CityResponse.fromJson(Map<String, dynamic> json) {
    return CityResponse(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
    );
  }
}

class StatsDetails {
  final int totalMembers;
  final int activeMembers;
  final double revenueCollected;
  final double gymRevenue;
  final double ptRevenue;
  final double monthlyRevenue;
  final double monthlyGymRevenue;
  final double monthlyPtRevenue;
  final double netProfit;
  final double totalInvoiced;
  final double totalExpenses;
  final int expiringMemberships;
  final double memberGrowthPct;
  final int todayCheckins;
  final int ptAlertsCount;

  StatsDetails({
    this.totalMembers = 0,
    this.activeMembers = 0,
    this.revenueCollected = 0.0,
    this.gymRevenue = 0.0,
    this.ptRevenue = 0.0,
    this.monthlyRevenue = 0.0,
    this.monthlyGymRevenue = 0.0,
    this.monthlyPtRevenue = 0.0,
    this.netProfit = 0.0,
    this.totalInvoiced = 0.0,
    this.totalExpenses = 0.0,
    this.expiringMemberships = 0,
    this.memberGrowthPct = 0.0,
    this.todayCheckins = 0,
    this.ptAlertsCount = 0,
  });

  factory StatsDetails.fromJson(Map<String, dynamic> json) {
    return StatsDetails(
      totalMembers: _toIntOrNull(json['total_members']) ?? 0,
      activeMembers: _toIntOrNull(json['active_members']) ?? 0,
      revenueCollected: _toDouble(json['revenue_collected']),
      gymRevenue: _toDouble(json['gym_revenue']),
      ptRevenue: _toDouble(json['pt_revenue']),
      monthlyRevenue: _toDouble(json['monthly_revenue']),
      monthlyGymRevenue: _toDouble(json['monthly_gym_revenue']),
      monthlyPtRevenue: _toDouble(json['monthly_pt_revenue']),
      netProfit: _toDouble(json['net_profit']),
      totalInvoiced: _toDouble(json['total_invoiced']),
      totalExpenses: _toDouble(json['total_expenses']),
      expiringMemberships: _toIntOrNull(json['expiring_memberships']) ?? 0,
      memberGrowthPct: _toDouble(json['member_growth_pct']),
      todayCheckins: _toIntOrNull(json['today_checkins']) ?? 0,
      ptAlertsCount: _toIntOrNull(json['pt_alerts_count']) ?? 0,
    );
  }
}

class DashboardStatsResponse {
  final StatsDetails? stats;
  final List<PtLowSessionAlert> ptLowSessionAlerts;

  DashboardStatsResponse({
    this.stats,
    this.ptLowSessionAlerts = const [],
  });

  factory DashboardStatsResponse.fromJson(Map<String, dynamic> json) {
    final rawPtAlerts = json['pt_low_session_alerts'] as List?;
    return DashboardStatsResponse(
      stats: json['stats'] is Map<String, dynamic>
          ? StatsDetails.fromJson(json['stats'] as Map<String, dynamic>)
          : null,
      ptLowSessionAlerts: rawPtAlerts
              ?.whereType<Map>()
              .map((e) =>
                  PtLowSessionAlert.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
    );
  }
}

class MembershipPlan {
  final int id;
  final int? gymId;
  final bool isMaster;
  final String name;
  final String planType;
  final int? trainerId;
  final String? trainerName;
  final int? totalSessions;
  final int? remainingSessions;
  final double price;
  final int durationMonths;
  final String? description;

  MembershipPlan({
    this.id = 0,
    this.gymId,
    this.isMaster = false,
    this.name = '',
    this.planType = 'GYM',
    this.trainerId,
    this.trainerName,
    this.totalSessions,
    this.remainingSessions,
    this.price = 0.0,
    this.durationMonths = 1,
    this.description,
  });

  bool get isMasterPlan => isMaster || gymId == null;
  bool get isPt => planType.toUpperCase() == 'PT';

  factory MembershipPlan.fromJson(Map<String, dynamic> json) {
    final parsedGymId = _toIntOrNull(json['gym_id']);
    final rawMaster = json['is_master'];
    final masterFlag = rawMaster == true ||
        rawMaster == 1 ||
        rawMaster == '1' ||
        parsedGymId == null;
    final trn = json['trainer'];
    final pType =
        json['plan_type']?.toString().toUpperCase() == 'PT' ? 'PT' : 'GYM';
    return MembershipPlan(
      id: _toIntOrNull(json['id']) ?? 0,
      gymId: parsedGymId,
      isMaster: masterFlag,
      name: json['name']?.toString() ?? '',
      planType: pType,
      trainerId: _toIntOrNull(json['trainer_id']),
      trainerName: trn is Map ? trn['name']?.toString() : null,
      totalSessions: _toIntOrNull(json['total_sessions']),
      remainingSessions: _toIntOrNull(json['remaining_sessions']),
      price: _toDouble(json['price']),
      durationMonths: _toIntOrNull(json['duration']) ?? 1,
      description: json['description']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (gymId != null) 'gym_id': gymId,
        'is_master': isMaster,
        'name': name,
        'plan_type': planType,
        if (trainerId != null) 'trainer_id': trainerId,
        if (totalSessions != null) 'total_sessions': totalSessions,
        'price': price,
        'duration': durationMonths,
        'description': description,
      };
}

class Product {
  final int id;
  final String name;
  final String? category;
  final double price;
  final int stock;
  final int minThreshold;
  final String? status;
  final String? description;
  final String? barcode;
  final String? imagePath;
  final dynamic isVisibleToMembers;

  Product({
    this.id = 0,
    this.name = '',
    this.category,
    this.price = 0.0,
    this.stock = 0,
    this.minThreshold = 5,
    this.status,
    this.description,
    this.barcode,
    this.imagePath,
    this.isVisibleToMembers,
  });

  bool get isVisible {
    final vis = isVisibleToMembers;
    if (vis is bool) return vis;
    if (vis is num) return vis.toInt() == 1;
    if (vis is String) return vis == '1' || vis.toLowerCase() == 'true';
    return vis == null;
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: _toIntOrNull(json['id']) ?? 0,
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString(),
      price: _toDouble(json['price']),
      stock: _toIntOrNull(json['stock']) ?? 0,
      minThreshold: _toIntOrNull(json['min_threshold']) ?? 5,
      status: json['status']?.toString(),
      description: json['description']?.toString(),
      barcode: json['barcode']?.toString(),
      imagePath: json['image_path']?.toString(),
      isVisibleToMembers: json['is_visible_to_members'],
    );
  }
}

class CartItem {
  final Product product;
  final int quantity;

  const CartItem({
    required this.product,
    this.quantity = 1,
  });

  double get lineTotal => product.price * quantity;

  CartItem copyWith({int? quantity}) {
    return CartItem(
      product: product,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toRequestMap() => {
        'id': product.id,
        'name': product.name,
        'qty': quantity,
        'price': product.price,
      };
}

class WorkoutPlan {
  final int id;
  final int? gymId;
  final bool isMaster;
  final String name;
  final String? level;
  final String? duration;
  final String? description;
  final String? exercises;

  WorkoutPlan({
    this.id = 0,
    this.gymId,
    this.isMaster = false,
    this.name = '',
    this.level = 'Beginner',
    this.duration,
    this.description,
    this.exercises,
  });

  factory WorkoutPlan.fromJson(Map<String, dynamic> json) {
    final masterRaw = json['is_master'];
    final masterBool = masterRaw is bool
        ? masterRaw
        : (masterRaw is num
            ? masterRaw.toInt() == 1
            : masterRaw?.toString() == 'true' || masterRaw?.toString() == '1');
    return WorkoutPlan(
      id: (json['id'] as num?)?.toInt() ?? 0,
      gymId: _toIntOrNull(json['gym_id']),
      isMaster: masterBool,
      name: json['name']?.toString() ?? '',
      level: json['level']?.toString() ?? 'Beginner',
      duration: json['duration']?.toString(),
      description: json['description']?.toString(),
      exercises: json['exercises']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (gymId != null) 'gym_id': gymId,
        'is_master': isMaster,
        'name': name,
        'level': level,
        'duration': duration,
        'description': description,
        'exercises': exercises,
      };
}

class DietPlan {
  final int id;
  final int? gymId;
  final bool isMaster;
  final String name;
  final String? calorieTarget;
  final String? description;

  DietPlan({
    this.id = 0,
    this.gymId,
    this.isMaster = false,
    this.name = '',
    this.calorieTarget,
    this.description,
  });

  factory DietPlan.fromJson(Map<String, dynamic> json) {
    final masterRaw = json['is_master'];
    final masterBool = masterRaw is bool
        ? masterRaw
        : (masterRaw is num
            ? masterRaw.toInt() == 1
            : masterRaw?.toString() == 'true' || masterRaw?.toString() == '1');
    return DietPlan(
      id: (json['id'] as num?)?.toInt() ?? 0,
      gymId: _toIntOrNull(json['gym_id']),
      isMaster: masterBool,
      name: json['name']?.toString() ?? '',
      calorieTarget: json['calorie_target']?.toString(),
      description: json['description']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (gymId != null) 'gym_id': gymId,
        'is_master': isMaster,
        'name': name,
        'calorie_target': calorieTarget,
        'description': description,
      };
}

class NotificationItem {
  final int id;
  final String rawId;
  final String title;
  final String message;
  final String? type;
  final bool isRead;
  final String? createdAt;
  final Member? member;

  NotificationItem({
    this.id = 0,
    this.rawId = '',
    this.title = '',
    this.message = '',
    this.type = 'product_request',
    this.isRead = false,
    this.createdAt,
    this.member,
  });

  String get actionId => id > 0 ? id.toString() : rawId;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    final readVal = json['is_read'];
    final readBool = readVal is bool
        ? readVal
        : (readVal is num ? readVal.toInt() == 1 : readVal == '1');
    return NotificationItem(
      id: _toIntOrNull(json['db_id']) ?? _toIntOrNull(json['id']) ?? 0,
      rawId: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      type: json['type']?.toString() ?? 'product_request',
      isRead: readBool,
      createdAt:
          json['created_at']?.toString() ?? json['time']?.toString(),
      member: json['member'] is Map<String, dynamic>
          ? Member.fromJson(json['member'] as Map<String, dynamic>)
          : null,
    );
  }
}

class BodyMeasurement {
  final int id;
  final int memberId;
  final String metric;
  final String value;
  final String unit;
  final String? date;

  BodyMeasurement({
    this.id = 0,
    this.memberId = 0,
    this.metric = 'Weight',
    this.value = '',
    this.unit = 'kg',
    this.date,
  });

  factory BodyMeasurement.fromJson(Map<String, dynamic> json) {
    return BodyMeasurement(
      id: (json['id'] as num?)?.toInt() ?? 0,
      memberId: (json['member_id'] as num?)?.toInt() ?? 0,
      metric: json['metric']?.toString() ?? 'Weight',
      value: json['value']?.toString() ?? '',
      unit: json['unit']?.toString() ?? 'kg',
      date: json['date']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'member_id': memberId,
        'metric': metric,
        'value': value,
        'unit': unit,
        'date': date,
      };
}

class MemberLoginResponse {
  final bool success;
  final String? message;
  final Member? member;
  final GymDetails? gym;

  MemberLoginResponse({
    required this.success,
    this.message,
    this.member,
    this.gym,
  });

  factory MemberLoginResponse.fromJson(Map<String, dynamic> json) {
    return MemberLoginResponse(
      success: json['success'] == true,
      message: json['message']?.toString(),
      member: json['member'] is Map<String, dynamic>
          ? Member.fromJson(json['member'] as Map<String, dynamic>)
          : null,
      gym: json['gym'] is Map<String, dynamic>
          ? GymDetails.fromJson(json['gym'] as Map<String, dynamic>)
          : null,
    );
  }
}

class MemberProfileResponse {
  final GymDetails? gym;
  final Member? member;
  final WorkoutPlan? workoutPlan;
  final DietPlan? dietPlan;
  final List<MemberMembershipRecord> memberships;
  final MemberMembershipRecord? activeGymMembership;
  final MemberMembershipRecord? activePtMembership;
  final List<PtSessionLog> ptSessionLogs;
  final List<Invoice> invoices;
  final List<MemberCheckInRecord> checkIns;
  final int occupancyPct;
  final int todayCheckinsCount;
  final int totalActiveMembers;

  MemberProfileResponse({
    this.gym,
    this.member,
    this.workoutPlan,
    this.dietPlan,
    this.memberships = const [],
    this.activeGymMembership,
    this.activePtMembership,
    this.ptSessionLogs = const [],
    this.invoices = const [],
    this.checkIns = const [],
    this.occupancyPct = 0,
    this.todayCheckinsCount = 0,
    this.totalActiveMembers = 0,
  });

  factory MemberProfileResponse.fromJson(Map<String, dynamic> json) {
    final parsedMember = json['member'] is Map<String, dynamic>
        ? Member.fromJson(json['member'] as Map<String, dynamic>)
        : null;
    final rawMemberships = json['memberships'] as List?;
    final topMemberships = rawMemberships
            ?.whereType<Map>()
            .map((e) =>
                MemberMembershipRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        [];
    final resolvedMemberships = topMemberships.isNotEmpty
        ? topMemberships
        : (parsedMember?.memberMemberships ?? const <MemberMembershipRecord>[]);

    final rawPtLogs =
        (json['pt_session_logs'] as List?) ?? (json['ptSessionLogs'] as List?);
    final topPtLogs = rawPtLogs
            ?.whereType<Map>()
            .map((e) => PtSessionLog.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        [];
    final resolvedPtLogs = topPtLogs.isNotEmpty
        ? topPtLogs
        : (parsedMember?.ptSessionLogs ?? const <PtSessionLog>[]);

    final rawInvoices = json['invoices'] as List?;
    final topInvoices = rawInvoices
            ?.whereType<Map>()
            .map((e) => Invoice.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        [];
    final resolvedInvoices = topInvoices.isNotEmpty
        ? topInvoices
        : (parsedMember?.invoices ?? const <Invoice>[]);

    final rawCheckIns =
        (json['check_ins'] as List?) ?? (json['checkIns'] as List?);
    final topCheckIns = rawCheckIns
            ?.whereType<Map>()
            .map((e) =>
                MemberCheckInRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        [];
    final resolvedCheckIns = topCheckIns.isNotEmpty
        ? topCheckIns
        : (parsedMember?.checkIns ?? const <MemberCheckInRecord>[]);

    return MemberProfileResponse(
      gym: json['gym'] is Map<String, dynamic>
          ? GymDetails.fromJson(json['gym'] as Map<String, dynamic>)
          : null,
      member: parsedMember,
      workoutPlan: json['workout_plan'] is Map<String, dynamic>
          ? WorkoutPlan.fromJson(json['workout_plan'] as Map<String, dynamic>)
          : null,
      dietPlan: json['diet_plan'] is Map<String, dynamic>
          ? DietPlan.fromJson(json['diet_plan'] as Map<String, dynamic>)
          : null,
      memberships: resolvedMemberships,
      activeGymMembership: json['active_gym_membership'] is Map
          ? MemberMembershipRecord.fromJson(
              Map<String, dynamic>.from(json['active_gym_membership'] as Map),
            )
          : null,
      activePtMembership: json['active_pt_membership'] is Map
          ? MemberMembershipRecord.fromJson(
              Map<String, dynamic>.from(json['active_pt_membership'] as Map),
            )
          : null,
      ptSessionLogs: resolvedPtLogs,
      invoices: resolvedInvoices,
      checkIns: resolvedCheckIns,
      occupancyPct: _toIntOrNull(json['occupancy_pct']) ?? 0,
      todayCheckinsCount: _toIntOrNull(json['today_checkins_count']) ?? 0,
      totalActiveMembers: _toIntOrNull(json['total_active_members']) ?? 0,
    );
  }
}

class MemberOrder {
  final int id;
  final String itemsSummary;
  final double totalAmount;
  final String status;
  final String? createdAt;
  final String? updatedAt;

  MemberOrder({
    this.id = 0,
    this.itemsSummary = '',
    this.totalAmount = 0.0,
    this.status = 'Pending',
    this.createdAt,
    this.updatedAt,
  });

  factory MemberOrder.fromJson(Map<String, dynamic> json) {
    return MemberOrder(
      id: _toIntOrNull(json['id']) ?? 0,
      itemsSummary: json['items_summary']?.toString() ?? '',
      totalAmount: _toDouble(json['total_amount']),
      status: json['status']?.toString() ?? 'Pending',
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }
}

class SimpleResponse {
  final bool success;
  final String? message;
  final int? distanceMeters;
  final int? allowedRadius;

  SimpleResponse({
    this.success = true,
    this.message,
    this.distanceMeters,
    this.allowedRadius,
  });

  factory SimpleResponse.fromJson(
    Map<String, dynamic> json, {
    bool defaultSuccess = true,
  }) {
    final rawSuccess = json['success'];
    final resolvedSuccess = rawSuccess is bool
        ? rawSuccess
        : (rawSuccess == null ? defaultSuccess : rawSuccess.toString() == 'true');
    return SimpleResponse(
      success: resolvedSuccess,
      message: json['message']?.toString(),
      distanceMeters: _toIntOrNull(json['distance_meters']),
      allowedRadius: _toIntOrNull(json['allowed_radius']),
    );
  }
}

class SubscriptionSummary {
  final String planName;
  final String status;
  final bool isActive;
  final String? expiresAt;
  final int remainingDays;

  const SubscriptionSummary({
    this.planName = 'Gym Owner License',
    this.status = 'active',
    this.isActive = true,
    this.expiresAt,
    this.remainingDays = 0,
  });

  factory SubscriptionSummary.fromTransactionsJson(Map<String, dynamic> json) {
    final statusMap = json['subscription_status'] is Map
        ? Map<String, dynamic>.from(json['subscription_status'] as Map)
        : <String, dynamic>{};

    String resolvedPlan = 'Gym Owner License';
    final rawTxs = json['transactions'];
    if (rawTxs is List) {
      for (final entry in rawTxs) {
        if (entry is Map) {
          final payStatus = entry['payment_status']?.toString().toLowerCase() ?? '';
          final pkg = entry['package'];
          if (pkg is Map && pkg['name'] != null && (payStatus == 'paid' || resolvedPlan == 'Gym Owner License')) {
            resolvedPlan = pkg['name'].toString();
            if (payStatus == 'paid') break;
          }
        }
      }
    }

    final expiresAt = statusMap['expires_at']?.toString();
    final isActiveRaw = statusMap['is_active'];
    final isActive = isActiveRaw is bool
        ? isActiveRaw
        : (isActiveRaw?.toString() == 'true' ||
            (statusMap['status']?.toString().toLowerCase() == 'active'));

    return SubscriptionSummary(
      planName: resolvedPlan,
      status: statusMap['status']?.toString() ?? (isActive ? 'active' : 'inactive'),
      isActive: isActive,
      expiresAt: expiresAt,
      remainingDays: _toIntOrNull(statusMap['remaining_days']) ??
          computeRemainingDays(expiresAt),
    );
  }

  static int computeRemainingDays(String? expiresAt) {
    if (expiresAt == null || expiresAt.trim().isEmpty) return 0;
    final parsed = DateTime.tryParse(expiresAt.trim());
    if (parsed == null) return 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final exp = DateTime(parsed.year, parsed.month, parsed.day);
    final diff = exp.difference(today).inDays;
    return diff < 0 ? 0 : diff;
  }
}

int? _toIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

double _toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0.0;
}

class TrainerProfile {
  final int id;
  final int? gymId;
  final String trainerCode;
  final String name;
  final int? age;
  final double? experienceYears;
  final String? photoUrl;
  final String mobile;
  final String? email;
  final String? shiftName;
  final String? shiftTiming;
  final double commissionPercent;
  final String status;
  final int assignedMembersCount;
  final int activeSessionsLeft;
  final int completedSessionsMonth;
  final double commissionEarnings;

  TrainerProfile({
    this.id = 0,
    this.gymId,
    this.trainerCode = '',
    this.name = '',
    this.age,
    this.experienceYears,
    this.photoUrl,
    this.mobile = '',
    this.email,
    this.shiftName,
    this.shiftTiming,
    this.commissionPercent = 0.0,
    this.status = 'ACTIVE',
    this.assignedMembersCount = 0,
    this.activeSessionsLeft = 0,
    this.completedSessionsMonth = 0,
    this.commissionEarnings = 0.0,
  });

  factory TrainerProfile.fromJson(Map<String, dynamic> json) {
    return TrainerProfile(
      id: _toIntOrNull(json['id']) ?? 0,
      gymId: _toIntOrNull(json['gym_id']),
      trainerCode: json['trainer_code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      age: _toIntOrNull(json['age']),
      experienceYears: json['experience_years'] != null
          ? _toDouble(json['experience_years'])
          : null,
      photoUrl: json['photo_url']?.toString(),
      mobile: json['mobile']?.toString() ?? '',
      email: json['email']?.toString(),
      shiftName: json['shift_name']?.toString(),
      shiftTiming: json['shift_timing']?.toString(),
      commissionPercent: _toDouble(json['commission_percent']),
      status: json['status']?.toString() ?? 'ACTIVE',
      assignedMembersCount: _toIntOrNull(json['assigned_members_count']) ?? 0,
      activeSessionsLeft: _toIntOrNull(json['active_sessions_left']) ?? 0,
      completedSessionsMonth:
          _toIntOrNull(json['completed_sessions_month']) ?? 0,
      commissionEarnings: _toDouble(json['commission_earnings']),
    );
  }
}

class TrainerAssignedSub {
  final int id;
  final int memberId;
  final String memberName;
  final String? memberMobile;
  final String? memberImage;
  final String planName;
  final String status;
  final String? startDate;
  final String? endDate;
  final int? totalSessions;
  final int? remainingSessions;

  TrainerAssignedSub({
    this.id = 0,
    this.memberId = 0,
    this.memberName = '',
    this.memberMobile,
    this.memberImage,
    this.planName = 'PT Plan',
    this.status = 'Active',
    this.startDate,
    this.endDate,
    this.totalSessions,
    this.remainingSessions,
  });

  factory TrainerAssignedSub.fromJson(Map<String, dynamic> json) {
    final m = json['member'];
    final pkg = json['membership'];
    return TrainerAssignedSub(
      id: _toIntOrNull(json['id']) ??
          _toIntOrNull(json['membership_record_id']) ??
          0,
      memberId: _toIntOrNull(json['member_id']) ??
          (m is Map ? (_toIntOrNull(m['id']) ?? 0) : 0),
      memberName: json['member_name']?.toString() ??
          (m is Map ? m['name']?.toString() : null) ??
          'Member',
      memberMobile: json['member_mobile']?.toString() ??
          (m is Map ? (m['mobile'] ?? m['phone'])?.toString() : null),
      memberImage: json['member_image']?.toString() ??
          (m is Map ? m['image_path']?.toString() : null),
      planName: json['plan_name']?.toString() ??
          (pkg is Map ? pkg['name']?.toString() : null) ??
          'PT Plan',
      status: (json['status'] ?? json['plan_status'])?.toString() ?? 'Active',
      startDate: json['start_date']?.toString(),
      endDate: json['end_date']?.toString(),
      totalSessions: _toIntOrNull(json['total_sessions']),
      remainingSessions: _toIntOrNull(json['remaining_sessions']),
    );
  }
}

class PtSessionLog {
  final int id;
  final int memberId;
  final int membershipId;
  final int trainerId;
  final String? trainerName;
  final String? memberName;
  final String? planName;
  final String? sessionDate;
  final String status;
  final String? notes;

  PtSessionLog({
    this.id = 0,
    this.memberId = 0,
    this.membershipId = 0,
    this.trainerId = 0,
    this.trainerName,
    this.memberName,
    this.planName,
    this.sessionDate,
    this.status = 'COMPLETED',
    this.notes,
  });

  factory PtSessionLog.fromJson(Map<String, dynamic> json) {
    final trn = json['trainer'];
    final mbr = json['member'];
    final mm = json['member_membership'];
    final pkg = mm is Map ? mm['membership'] : null;
    return PtSessionLog(
      id: _toIntOrNull(json['id']) ?? 0,
      memberId: _toIntOrNull(json['member_id']) ?? 0,
      membershipId: _toIntOrNull(json['membership_id']) ?? 0,
      trainerId: _toIntOrNull(json['trainer_id']) ?? 0,
      trainerName: json['trainer_name']?.toString() ??
          (trn is Map ? trn['name']?.toString() : null),
      memberName: json['member_name']?.toString() ??
          (mbr is Map ? mbr['name']?.toString() : null),
      planName: json['plan_name']?.toString() ??
          (pkg is Map ? pkg['name']?.toString() : null),
      sessionDate: json['session_date']?.toString(),
      status: json['status']?.toString().toUpperCase() ?? 'COMPLETED',
      notes: json['notes']?.toString(),
    );
  }
}

class PtLowSessionAlert {
  final int memberMembershipId;
  final int memberId;
  final String memberName;
  final String? memberMobile;
  final String planName;
  final int? trainerId;
  final String? trainerName;
  final int? remainingSessions;
  final int? totalSessions;
  final String? endDate;
  final int daysLeft;
  final String? alertReason;

  PtLowSessionAlert({
    this.memberMembershipId = 0,
    this.memberId = 0,
    this.memberName = '',
    this.memberMobile,
    this.planName = 'PT Plan',
    this.trainerId,
    this.trainerName,
    this.remainingSessions,
    this.totalSessions,
    this.endDate,
    this.daysLeft = 0,
    this.alertReason,
  });

  factory PtLowSessionAlert.fromJson(Map<String, dynamic> json) {
    return PtLowSessionAlert(
      memberMembershipId: _toIntOrNull(json['member_membership_id']) ?? 0,
      memberId: _toIntOrNull(json['member_id']) ?? 0,
      memberName: json['member_name']?.toString() ?? 'Member',
      memberMobile: json['member_mobile']?.toString(),
      planName: json['plan_name']?.toString() ?? 'PT Plan',
      trainerId: _toIntOrNull(json['trainer_id']),
      trainerName: json['trainer_name']?.toString(),
      remainingSessions: _toIntOrNull(json['remaining_sessions']),
      totalSessions: _toIntOrNull(json['total_sessions']),
      endDate: json['end_date']?.toString(),
      daysLeft: _toIntOrNull(json['days_left']) ?? 0,
      alertReason: json['alert_reason']?.toString(),
    );
  }
}

class TrainerDetailsResponse {
  final TrainerProfile trainer;
  final List<TrainerAssignedSub> ptSubscriptions;
  final List<PtSessionLog> sessionLogs;

  TrainerDetailsResponse({
    required this.trainer,
    this.ptSubscriptions = const [],
    this.sessionLogs = const [],
  });

  factory TrainerDetailsResponse.fromJson(Map<String, dynamic> json) {
    final rawSubs = json['pt_subscriptions'] as List?;
    final rawLogs = json['session_logs'] as List?;
    return TrainerDetailsResponse(
      trainer: TrainerProfile.fromJson(
        Map<String, dynamic>.from(json['trainer'] as Map),
      ),
      ptSubscriptions: rawSubs
              ?.whereType<Map>()
              .map((e) =>
                  TrainerAssignedSub.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
      sessionLogs: rawLogs
              ?.whereType<Map>()
              .map((e) => PtSessionLog.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
    );
  }
}

class TrainerLoginResponse {
  final bool success;
  final String? accessToken;
  final TrainerProfile? trainer;
  final GymDetails? gym;
  final String? message;

  TrainerLoginResponse({
    this.success = false,
    this.accessToken,
    this.trainer,
    this.gym,
    this.message,
  });

  factory TrainerLoginResponse.fromJson(Map<String, dynamic> json) {
    return TrainerLoginResponse(
      success: json['success'] == true || json['access_token'] != null,
      accessToken: json['access_token']?.toString(),
      trainer: json['trainer'] is Map
          ? TrainerProfile.fromJson(
              Map<String, dynamic>.from(json['trainer'] as Map),
            )
          : null,
      gym: json['gym'] is Map
          ? GymDetails.fromJson(Map<String, dynamic>.from(json['gym'] as Map))
          : null,
      message: json['message']?.toString(),
    );
  }
}

class TrainerDashboardResponse {
  final TrainerProfile trainer;
  final GymDetails? gym;
  final List<TrainerAssignedSub> assignedMembers;
  final List<PtSessionLog> recentSessions;

  TrainerDashboardResponse({
    required this.trainer,
    this.gym,
    this.assignedMembers = const [],
    this.recentSessions = const [],
  });

  factory TrainerDashboardResponse.fromJson(Map<String, dynamic> json) {
    final rawTrainer = json['trainer'] is Map
        ? Map<String, dynamic>.from(json['trainer'] as Map)
        : <String, dynamic>{};
    final shift = json['shift'] is Map
        ? Map<String, dynamic>.from(json['shift'] as Map)
        : <String, dynamic>{};
    final stats = json['stats'] is Map
        ? Map<String, dynamic>.from(json['stats'] as Map)
        : <String, dynamic>{};

    final mergedTrainer = <String, dynamic>{
      ...rawTrainer,
      if (rawTrainer['shift_name'] == null && shift['shift_name'] != null)
        'shift_name': shift['shift_name'],
      if (rawTrainer['shift_timing'] == null && shift['shift_timing'] != null)
        'shift_timing': shift['shift_timing'],
      if (rawTrainer['assigned_members_count'] == null &&
          stats['assigned_members_count'] != null)
        'assigned_members_count': stats['assigned_members_count'],
      if (rawTrainer['active_sessions_left'] == null &&
          stats['active_sessions_left'] != null)
        'active_sessions_left': stats['active_sessions_left'],
      if (rawTrainer['completed_sessions_month'] == null &&
          (stats['completed_this_month'] ?? stats['completed_sessions_month']) !=
              null)
        'completed_sessions_month':
            stats['completed_this_month'] ?? stats['completed_sessions_month'],
    };

    final rawMembers = json['assigned_members'] as List?;
    final rawLogs =
        (json['recent_sessions'] as List?) ?? (json['recent_logs'] as List?);
    return TrainerDashboardResponse(
      trainer: TrainerProfile.fromJson(mergedTrainer),
      gym: json['gym'] is Map
          ? GymDetails.fromJson(Map<String, dynamic>.from(json['gym'] as Map))
          : null,
      assignedMembers: rawMembers
              ?.whereType<Map>()
              .map((e) =>
                  TrainerAssignedSub.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
      recentSessions: rawLogs
              ?.whereType<Map>()
              .map((e) => PtSessionLog.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
    );
  }
}

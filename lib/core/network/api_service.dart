import 'package:dio/dio.dart';
import '../constants/app_constants.dart';
import '../../data/models/models.dart';
import 'api_client.dart';

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  Dio get _dio => ApiClient.instance.dio;

  // --- Auth & Accounts ---

  Future<LoginResponse> login(String email, String password) async {
    final res = await _dio.post('login', data: {
      'email': email,
      'password': password,
    });
    return LoginResponse.fromJson(res.data as Map<String, dynamic>);
  }

  Future<LoginResponse> register(Map<String, String> payload) async {
    final res = await _dio.post('register', data: payload);
    return LoginResponse.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> sendRegistrationOtp({
    required String email,
    required String name,
    String? phone,
  }) async {
    final res = await _dio.post(
      'send-otp',
      data: {
        'email': email,
        'name': name.isNotEmpty ? name : 'Gym Owner',
        'gym_phone': (phone != null && phone.length >= 10)
            ? phone
            : '9999999999',
      },
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<SimpleResponse> verifyEmailOtp({
    required String email,
    required String otp,
  }) async {
    final res = await _dio.post(
      'verify-email-otp',
      data: {'email': email, 'otp': otp},
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    // If live server has not deployed /verify-email-otp yet, let /verify-otp-register validate strictly.
    if (res.statusCode == 404 || res.statusCode == 405) {
      return SimpleResponse(
        success: true,
        message: 'Verification code recorded; will finalize on registration.',
      );
    }
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<LoginResponse> verifyOtpAndRegister(Map<String, String> payload) async {
    final res = await _dio.post(
      'verify-otp-register',
      data: payload,
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if ((res.statusCode ?? 200) >= 400) {
      final msg = data is Map ? data['message']?.toString() : null;
      throw Exception(msg ?? 'Registration failed.');
    }
    return LoginResponse.fromJson(data as Map<String, dynamic>);
  }

  Future<LoginResponse> completeGoogleSetup(Map<String, String> payload) async {
    final res = await _dio.post(
      'google-complete-setup',
      data: payload,
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if ((res.statusCode ?? 200) >= 400) {
      final msg = data is Map ? data['message']?.toString() : null;
      throw Exception(msg ?? 'Google setup failed.');
    }
    return LoginResponse.fromJson(data as Map<String, dynamic>);
  }

  Future<void> logout() async {
    await _dio.post('logout');
  }

  Future<SimpleResponse> changeOwnerPassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final res = await _dio.post(
      'change-password',
      data: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirmation': confirmPassword,
      },
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<SimpleResponse> changeMemberPassword({
    required int memberId,
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final res = await _dio.post(
      'member-portal/change-password',
      data: {
        'member_id': memberId,
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirmation': confirmPassword,
      },
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<Map<String, dynamic>> checkEmail(String email) async {
    final res = await _dio.post('check-email', data: {'email': email});
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<LoginResponse> getUserProfile() async {
    final res = await _dio.get('user');
    return LoginResponse.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> updateGym(Map<String, dynamic> payload) async {
    final res = await _dio.put(
      'user/gym',
      data: payload,
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<LoginResponse> updateGymProfile({
    required String gymName,
    required String ownerName,
    required String phone,
    required String address,
    String? logoFilePath,
  }) async {
    dynamic body;
    if (logoFilePath != null && logoFilePath.trim().isNotEmpty) {
      final cleanPath = logoFilePath.trim();
      final fileName = cleanPath.split(RegExp(r'[/\\]')).last;
      body = FormData.fromMap({
        'name': gymName,
        'gym_name': gymName,
        'owner_name': ownerName,
        'phone': phone,
        'contact_phone': phone,
        'address': address,
        'logo': await MultipartFile.fromFile(cleanPath, filename: fileName),
      });
    } else {
      body = {
        'name': gymName,
        'gym_name': gymName,
        'owner_name': ownerName,
        'phone': phone,
        'contact_phone': phone,
        'address': address,
      };
    }

    final res = await _dio.post(
      'user/gym',
      data: body,
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      if ((res.statusCode ?? 200) >= 400) {
        throw Exception(data['message']?.toString() ?? 'Failed to update gym profile.');
      }
      return LoginResponse.fromJson(data);
    }
    return LoginResponse();
  }

  Future<SubscriptionSummary> getOwnerSubscription() async {
    final res = await _dio.get('subscription/transactions');
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SubscriptionSummary.fromTransactionsJson(data);
    }
    return const SubscriptionSummary();
  }

  // --- Locations ---

  Future<List<StateResponse>> getStates() async {
    final res = await _dio.get('locations/states');
    final list = res.data as List;
    return list
        .whereType<Map<String, dynamic>>()
        .map(StateResponse.fromJson)
        .toList();
  }

  Future<List<CityResponse>> getCities(String state) async {
    final res = await _dio.get('locations/cities/${Uri.encodeComponent(state)}');
    final list = res.data as List;
    return list
        .whereType<Map<String, dynamic>>()
        .map(CityResponse.fromJson)
        .toList();
  }

  // --- Dashboard & Financial Stats ---

  Future<DashboardStatsResponse> getDashboardStats() async {
    final res = await _dio.get('dashboard/stats');
    return DashboardStatsResponse.fromJson(res.data as Map<String, dynamic>);
  }

  // --- Members Management ---

  Future<List<Member>> getAllMembers() async {
    final res = await _dio.get('members');
    final list = res.data as List;
    return list.whereType<Map<String, dynamic>>().map(Member.fromJson).toList();
  }

  Future<Member> getMemberDetails(int id) async {
    final res = await _dio.get('members/$id');
    return Member.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Member> updateMember(int id, Map<String, dynamic> data) async {
    final res = await _dio.put('members/$id', data: data);
    return Member.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Member> updateMemberPhoto(int id, String filePath, String fileName) async {
    final formData = FormData.fromMap({
      '_method': 'PUT',
      'image': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    final res = await _dio.post('members/$id', data: formData);
    return Member.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Member> createMember(Map<String, String> data) async {
    final res = await _dio.post('members', data: data);
    return Member.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> assignMembership(int id, Map<String, String> data) async {
    final res = await _dio.post('members/$id/assign-membership', data: data);
    return SimpleResponse.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> sendAlert(int id, Map<String, String> data) async {
    final res = await _dio.post('members/$id/send-alert', data: data);
    return SimpleResponse.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> collectBalance(
    int memberId, {
    required double amount,
    String paymentMode = 'Cash',
    int? memberMembershipId,
  }) async {
    final res = await _dio.post(
      'members/$memberId/collect-balance',
      data: {
        'amount': amount,
        'payment_mode': paymentMode,
        if (memberMembershipId != null)
          'member_membership_id': memberMembershipId,
      },
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<SimpleResponse> verifyQrCheckIn(String payload) async {
    final res = await _dio.post(
      'checkins/verify-qr',
      data: {'payload': payload},
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<SimpleResponse> markMemberAttendance(int memberId) async {
    final res = await _dio.post(
      'checkins',
      data: {
        'member_id': memberId,
        'status': 'Allowed',
      },
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<List<Map<String, dynamic>>> getTodayCheckIns() async {
    final res = await _dio.get('checkins');
    final list = res.data as List;
    return list.whereType<Map<String, dynamic>>().toList();
  }

  Future<List<MemberCheckInRecord>> getMemberCheckIns(int memberId) async {
    final res = await _dio.get(
      'checkins',
      queryParameters: {'member_id': memberId},
    );
    final list = res.data as List;
    return list
        .whereType<Map>()
        .map((e) => MemberCheckInRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<Member>> getUpcomingDues() async {
    final res = await _dio.get('members-expiring');
    final list = res.data as List;
    return list.whereType<Map<String, dynamic>>().map(Member.fromJson).toList();
  }

  Future<SimpleResponse> sendFeeReminder(int id) async {
    final res = await _dio.post('members-membership/$id/send-reminder');
    return SimpleResponse.fromJson(res.data as Map<String, dynamic>);
  }

  // --- Memberships Plans ---

  Future<List<MembershipPlan>> getMemberships() async {
    final res = await _dio.get('memberships');
    final list = res.data as List;
    return list
        .whereType<Map<String, dynamic>>()
        .map(MembershipPlan.fromJson)
        .toList();
  }

  Future<MembershipPlan> createMembership(MembershipPlan plan) async {
    final res = await _dio.post('memberships', data: {
      'name': plan.name,
      'price': plan.price,
      'duration': plan.durationMonths,
      'plan_type': plan.planType,
      if (plan.trainerId != null) 'trainer_id': plan.trainerId,
      if (plan.totalSessions != null) 'total_sessions': plan.totalSessions,
      if (plan.description != null && plan.description!.isNotEmpty)
        'description': plan.description,
    });
    return MembershipPlan.fromJson(res.data as Map<String, dynamic>);
  }

  Future<MembershipPlan> updateMembership(int id, MembershipPlan plan) async {
    final res = await _dio.put('memberships/$id', data: {
      'name': plan.name,
      'price': plan.price,
      'duration': plan.durationMonths,
      'plan_type': plan.planType,
      if (plan.trainerId != null) 'trainer_id': plan.trainerId,
      if (plan.totalSessions != null) 'total_sessions': plan.totalSessions,
      'description': plan.description ?? '',
    });
    return MembershipPlan.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> deleteMembership(int id, {bool confirm = false}) async {
    final res = await _dio.delete(
      confirm ? 'memberships/$id?confirm=true' : 'memberships/$id',
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(data, defaultSuccess: true);
    }
    return SimpleResponse(success: true);
  }

  // --- POS & Store Products ---

  Future<List<Product>> getProducts() async {
    final res = await _dio.get('products');
    final list = res.data as List;
    return list.whereType<Map<String, dynamic>>().map(Product.fromJson).toList();
  }

  Future<Product> createProduct({
    required String name,
    required String category,
    required int stock,
    required double price,
    int minThreshold = 5,
    bool isVisibleToMembers = true,
    String? imageFilePath,
  }) async {
    final map = <String, dynamic>{
      'name': name,
      'category': category,
      'stock': stock.toString(),
      'price': price.toString(),
      'min_threshold': minThreshold.toString(),
      'is_visible_to_members': isVisibleToMembers ? '1' : '0',
    };
    if (imageFilePath != null && imageFilePath.isNotEmpty) {
      final rawName = imageFilePath.split(RegExp(r'[/\\]')).last;
      final ext = rawName.contains('.') ? rawName.split('.').last.toLowerCase() : 'jpg';
      final safeName = ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)
          ? rawName
          : '$rawName.jpg';
      map['image'] = await MultipartFile.fromFile(
        imageFilePath,
        filename: safeName,
      );
    }
    final formData = FormData.fromMap(map);
    final res = await _dio.post(
      'products',
      data: formData,
      options: Options(validateStatus: (s) => s != null && s < 600),
    );
    final status = res.statusCode ?? 200;
    if (status >= 400) {
      throw Exception(_extractServerMessage(res.data, status));
    }
    if (res.data is Map<String, dynamic>) {
      final dataMap = res.data as Map<String, dynamic>;
      if (dataMap['product'] is Map<String, dynamic>) {
        return Product.fromJson(dataMap['product'] as Map<String, dynamic>);
      }
      return Product.fromJson(dataMap);
    }
    return Product(
      name: name,
      category: category,
      stock: stock,
      price: price,
      minThreshold: minThreshold,
      isVisibleToMembers: isVisibleToMembers,
    );
  }

  Future<Product> updateProduct({
    required int id,
    required String name,
    required String category,
    required int stock,
    required double price,
    int minThreshold = 5,
    bool isVisibleToMembers = true,
    String? imageFilePath,
  }) async {
    final map = <String, dynamic>{
      'name': name,
      'category': category,
      'stock': stock.toString(),
      'price': price.toString(),
      'min_threshold': minThreshold.toString(),
      'is_visible_to_members': isVisibleToMembers ? '1' : '0',
    };
    if (imageFilePath != null && imageFilePath.isNotEmpty) {
      final rawName = imageFilePath.split(RegExp(r'[/\\]')).last;
      final ext = rawName.contains('.') ? rawName.split('.').last.toLowerCase() : 'jpg';
      final safeName = ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)
          ? rawName
          : '$rawName.jpg';
      map['image'] = await MultipartFile.fromFile(
        imageFilePath,
        filename: safeName,
      );
    }
    final formData = FormData.fromMap(map);
    final res = await _dio.post(
      'products/$id/update',
      data: formData,
      options: Options(validateStatus: (s) => s != null && s < 600),
    );
    final status = res.statusCode ?? 200;
    if (status >= 400) {
      throw Exception(_extractServerMessage(res.data, status));
    }
    if (res.data is Map<String, dynamic>) {
      return Product.fromJson(res.data as Map<String, dynamic>);
    }
    return Product(
      id: id,
      name: name,
      category: category,
      stock: stock,
      price: price,
      minThreshold: minThreshold,
      isVisibleToMembers: isVisibleToMembers,
    );
  }

  Future<Product> updateProductStock(int id, int change) async {
    final res = await _dio.post('products/$id/update-stock', data: {'change': change});
    return Product.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> deleteProduct(int id) async {
    final res = await _dio.delete('products/$id');
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(data, defaultSuccess: true);
    }
    return SimpleResponse(success: true);
  }

  Future<SimpleResponse> toggleProductVisibility(int id) async {
    final res = await _dio.post('products/$id/toggle-visibility');
    return SimpleResponse.fromJson(res.data as Map<String, dynamic>);
  }

  // --- Workouts & Diets ---

  Future<List<WorkoutPlan>> getWorkouts() async {
    final res = await _dio.get('workouts');
    final list = res.data as List;
    return list
        .whereType<Map<String, dynamic>>()
        .map(WorkoutPlan.fromJson)
        .toList();
  }

  Future<WorkoutPlan> createWorkout(WorkoutPlan workout) async {
    final res = await _dio.post('workouts', data: {
      'name': workout.name,
      'level': workout.level ?? 'Beginner',
      'duration': workout.duration ?? '45 mins',
      'exercises': workout.exercises ?? '',
    });
    return WorkoutPlan.fromJson(res.data as Map<String, dynamic>);
  }

  Future<WorkoutPlan> updateWorkout(int id, WorkoutPlan workout) async {
    final res = await _dio.put('workouts/$id', data: {
      'name': workout.name,
      'level': workout.level ?? 'Beginner',
      'duration': workout.duration ?? '45 mins',
      'exercises': workout.exercises ?? '',
    });
    return WorkoutPlan.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> deleteWorkout(int id) async {
    final res = await _dio.delete('workouts/$id');
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(data, defaultSuccess: true);
    }
    return SimpleResponse(success: true);
  }

  Future<List<DietPlan>> getDiets() async {
    final res = await _dio.get('diets');
    final list = res.data as List;
    return list
        .whereType<Map<String, dynamic>>()
        .map(DietPlan.fromJson)
        .toList();
  }

  Future<DietPlan> createDiet(DietPlan diet) async {
    final res = await _dio.post('diets', data: {
      'name': diet.name,
      'calorie_target': diet.calorieTarget ?? '2000 kcal',
      'description': diet.description ?? '',
    });
    return DietPlan.fromJson(res.data as Map<String, dynamic>);
  }

  Future<DietPlan> updateDiet(int id, DietPlan diet) async {
    final res = await _dio.put('diets/$id', data: {
      'name': diet.name,
      'calorie_target': diet.calorieTarget ?? '2000 kcal',
      'description': diet.description ?? '',
    });
    return DietPlan.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> deleteDiet(int id) async {
    final res = await _dio.delete('diets/$id');
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(data, defaultSuccess: true);
    }
    return SimpleResponse(success: true);
  }

  // --- Measurements ---

  Future<BodyMeasurement> createBodyMeasurement(BodyMeasurement measurement) async {
    final res = await _dio.post('body-measurements', data: measurement.toJson());
    return BodyMeasurement.fromJson(res.data as Map<String, dynamic>);
  }

  // --- Member Portal Specific Routes ---

  Future<MemberLoginResponse> memberLogin(String mobile, String dob) async {
    final res = await _dio.post('member-portal/login', data: {
      'mobile': mobile,
      'dob': dob,
    });
    return MemberLoginResponse.fromJson(res.data as Map<String, dynamic>);
  }

  Future<MemberProfileResponse> getMemberProfile(int id) async {
    final res = await _dio.get('member-portal/profile/$id');
    return MemberProfileResponse.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> checkIn(Map<String, String> payload) async {
    final res = await _dio.post(
      'member/check-in',
      data: payload,
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<List<NotificationItem>> getNotifications(String memberId) async {
    final res = await _dio.get('member-portal/notifications/$memberId');
    final list = res.data as List;
    return list
        .whereType<Map<String, dynamic>>()
        .map(NotificationItem.fromJson)
        .toList();
  }

  Future<SimpleResponse> markNotificationAsRead(int notificationId) async {
    final res = await _dio.post('member-portal/notifications/$notificationId/read');
    return SimpleResponse.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<Product>> getStoreCatalog(String memberId) async {
    final res = await _dio.get('member-portal/store/$memberId');
    final list = res.data as List;
    return list.whereType<Map<String, dynamic>>().map(Product.fromJson).toList();
  }

  Future<List<MemberOrder>> getMemberOrders(int memberId) async {
    final res = await _dio.get('member-portal/orders/$memberId');
    final raw = res.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : const []);
    return list
        .whereType<Map>()
        .map((e) => MemberOrder.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<NotificationItem>> getOwnerNotifications({bool includeRead = false}) async {
    final res = await _dio.get(
      includeRead ? 'notifications?all=1' : 'notifications',
    );
    final raw = res.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : const []);
    final items = <NotificationItem>[];
    for (final entry in list) {
      if (entry is Map) {
        try {
          items.add(
            NotificationItem.fromJson(Map<String, dynamic>.from(entry)),
          );
        } catch (_) {
          // Skip malformed item instead of dropping all alerts.
        }
      }
    }
    return items;
  }

  Future<SimpleResponse> markOwnerNotificationRead(String id) async {
    final res = await _dio.post('notifications/$id/read');
    return SimpleResponse.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> dismissAllOwnerNotifications() async {
    final res = await _dio.post('notifications/dismiss-all');
    return SimpleResponse.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SimpleResponse> requestProduct(Map<String, dynamic> payload) async {
    final res = await _dio.post(
      'member-portal/request-product',
      data: payload,
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<Map<String, String>> getSupportConfig() async {
    try {
      final res = await _dio.get(
        'support-config',
        options: Options(validateStatus: (s) => s != null && s < 500),
      );
      if (res.statusCode == 200 && res.data is Map) {
        final map = res.data as Map;
        final email = map['email']?.toString().trim();
        final whatsapp = map['whatsapp']?.toString().trim();
        return {
          'email': (email != null && email.isNotEmpty)
              ? email
              : AppConstants.supportEmail,
          'whatsapp': (whatsapp != null && whatsapp.isNotEmpty)
              ? whatsapp
              : AppConstants.supportWhatsAppNumber,
        };
      }
    } catch (_) {
      // Fallback safely to compiled defaults when offline.
    }
    return const {
      'email': AppConstants.supportEmail,
      'whatsapp': AppConstants.supportWhatsAppNumber,
    };
  }

  Future<SimpleResponse> submitSupportFeedback(
    Map<String, dynamic> payload,
  ) async {
    final res = await _dio.post(
      'support-feedback',
      data: payload,
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<void> registerOwnerDeviceToken({
    required String token,
    String platform = 'android',
  }) async {
    await _dio.post(
      'device-tokens',
      data: {'token': token, 'platform': platform},
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
  }

  Future<void> registerMemberDeviceToken({
    required int memberId,
    required String token,
    String platform = 'android',
  }) async {
    await _dio.post(
      'member-portal/device-token',
      data: {'member_id': memberId, 'token': token, 'platform': platform},
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
  }

  Future<void> removeDeviceToken({
    required String token,
    required bool isMember,
  }) async {
    final endpoint =
        isMember ? 'member-portal/device-token/remove' : 'device-tokens/remove';
    await _dio.post(
      endpoint,
      data: {'token': token},
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
  }

  // --- Trainers & Personal Training (PT) ---

  Future<List<TrainerProfile>> getTrainers() async {
    final res = await _dio.get('trainers');
    final list = res.data as List;
    return list
        .whereType<Map>()
        .map((e) => TrainerProfile.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<TrainerDetailsResponse> getTrainerDetails(int id) async {
    final res = await _dio.get('trainers/$id');
    return TrainerDetailsResponse.fromJson(
      Map<String, dynamic>.from(res.data as Map),
    );
  }

  Future<TrainerProfile> createTrainer({
    required String name,
    int? age,
    double? experienceYears,
    required String mobile,
    String? email,
    required String password,
    required String shiftName,
    required String shiftTiming,
    required double commissionPercent,
    String status = 'ACTIVE',
    String? photoFilePath,
  }) async {
    final map = <String, dynamic>{
      'name': name,
      if (age != null) 'age': age.toString(),
      if (experienceYears != null)
        'experience_years': experienceYears.toString(),
      'mobile': mobile,
      if (email != null && email.isNotEmpty) 'email': email,
      'password': password,
      'shift_name': shiftName,
      'shift_timing': shiftTiming,
      'commission_percent': commissionPercent.toString(),
      'status': status,
    };
    if (photoFilePath != null && photoFilePath.isNotEmpty) {
      map['photo'] = await MultipartFile.fromFile(
        photoFilePath,
        filename: photoFilePath.split(RegExp(r'[/\\]')).last,
      );
    }
    final res = await _dio.post(
      'trainers',
      data: FormData.fromMap(map),
      options: Options(validateStatus: (s) => s != null && s < 600),
    );
    final statusCode = res.statusCode ?? 200;
    if (statusCode >= 400) {
      throw Exception(_extractServerMessage(res.data, statusCode));
    }
    final dataMap = Map<String, dynamic>.from(res.data as Map);
    if (dataMap['trainer'] is Map) {
      return TrainerProfile.fromJson(
        Map<String, dynamic>.from(dataMap['trainer'] as Map),
      );
    }
    return TrainerProfile.fromJson(dataMap);
  }

  Future<TrainerProfile> updateTrainer(
    int id, {
    required String name,
    int? age,
    double? experienceYears,
    required String mobile,
    String? email,
    String? password,
    required String shiftName,
    required String shiftTiming,
    required double commissionPercent,
    required String status,
    String? photoFilePath,
  }) async {
    final map = <String, dynamic>{
      '_method': 'PUT',
      'name': name,
      if (age != null) 'age': age.toString(),
      if (experienceYears != null)
        'experience_years': experienceYears.toString(),
      'mobile': mobile,
      if (email != null) 'email': email,
      if (password != null && password.isNotEmpty) 'password': password,
      'shift_name': shiftName,
      'shift_timing': shiftTiming,
      'commission_percent': commissionPercent.toString(),
      'status': status,
    };
    if (photoFilePath != null && photoFilePath.isNotEmpty) {
      map['photo'] = await MultipartFile.fromFile(
        photoFilePath,
        filename: photoFilePath.split(RegExp(r'[/\\]')).last,
      );
    }
    final res = await _dio.post(
      'trainers/$id',
      data: FormData.fromMap(map),
      options: Options(validateStatus: (s) => s != null && s < 600),
    );
    final statusCode = res.statusCode ?? 200;
    if (statusCode >= 400) {
      throw Exception(_extractServerMessage(res.data, statusCode));
    }
    final dataMap = Map<String, dynamic>.from(res.data as Map);
    if (dataMap['trainer'] is Map) {
      return TrainerProfile.fromJson(
        Map<String, dynamic>.from(dataMap['trainer'] as Map),
      );
    }
    return TrainerProfile.fromJson(dataMap);
  }

  Future<SimpleResponse> resetTrainerCredentials(
    int id, {
    required String mobile,
    String? email,
    required String password,
  }) async {
    final res = await _dio.post(
      'trainers/$id/reset-credentials',
      data: {
        'mobile': mobile,
        if (email != null && email.isNotEmpty) 'email': email,
        'password': password,
      },
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  Future<SimpleResponse> deleteTrainer(int id) async {
    final res = await _dio.delete('trainers/$id');
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(data, defaultSuccess: true);
    }
    return SimpleResponse(success: true);
  }

  Future<SimpleResponse> logPtSession({
    required int memberId,
    required int memberMembershipId,
    int? trainerId,
    required String sessionDate,
    required String status,
    String? notes,
  }) async {
    final res = await _dio.post(
      'pt/sessions',
      data: {
        'member_id': memberId,
        'member_membership_id': memberMembershipId,
        'membership_id': memberMembershipId,
        if (trainerId != null) 'trainer_id': trainerId,
        'session_date': sessionDate,
        'status': status,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  // --- Trainer Portal APIs ---

  Future<TrainerLoginResponse> trainerLogin(
    String identifier,
    String password,
  ) async {
    final res = await _dio.post(
      'trainer-portal/login',
      data: {
        'identifier': identifier,
        'password': password,
      },
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if ((res.statusCode ?? 200) >= 400) {
      throw Exception(_extractServerMessage(data, res.statusCode ?? 401));
    }
    return TrainerLoginResponse.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<TrainerDashboardResponse> getTrainerDashboard() async {
    final res = await _dio.get('trainer-portal/dashboard');
    return TrainerDashboardResponse.fromJson(
      Map<String, dynamic>.from(res.data as Map),
    );
  }

  Future<SimpleResponse> trainerRecordSession({
    int? memberId,
    required int memberMembershipId,
    required String sessionDate,
    required String status,
    String? notes,
  }) async {
    final res = await _dio.post(
      'trainer-portal/sessions',
      data: {
        if (memberId != null && memberId > 0) 'member_id': memberId,
        'member_membership_id': memberMembershipId,
        'membership_id': memberMembershipId,
        'session_date': sessionDate,
        'status': status,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
      options: Options(validateStatus: (s) => s != null && s < 500),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return SimpleResponse.fromJson(
        data,
        defaultSuccess: (res.statusCode ?? 200) < 400,
      );
    }
    return SimpleResponse(success: (res.statusCode ?? 200) < 400);
  }

  static String _extractServerMessage(dynamic data, int statusCode) {
    if (data is Map) {
      if (data['errors'] is Map && (data['errors'] as Map).isNotEmpty) {
        final firstErr = (data['errors'] as Map).values.first;
        if (firstErr is List && firstErr.isNotEmpty) {
          return firstErr.first.toString();
        }
        return firstErr.toString();
      }
      if (data['message'] != null && data['message'].toString().trim().isNotEmpty) {
        return data['message'].toString().trim();
      }
    }
    if (data is String && data.trim().isNotEmpty && !data.trimLeft().startsWith('<')) {
      return data.trim();
    }
    return 'Server error ($statusCode). Please try again.';
  }

  static String extractError(Object e, {String fallback = 'Request failed.'}) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map) {
        if (data['errors'] is Map && (data['errors'] as Map).isNotEmpty) {
          final firstErr = (data['errors'] as Map).values.first;
          if (firstErr is List && firstErr.isNotEmpty) {
            return firstErr.first.toString();
          }
          return firstErr.toString();
        }
        if (data['message'] != null) {
          return data['message'].toString();
        }
      }
      if (data is String && data.isNotEmpty && !data.trimLeft().startsWith('<')) {
        return data;
      }
      if (e.message != null && e.message!.isNotEmpty) return e.message!;
    }
    final raw = e.toString();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length).trim();
    }
    if (raw.isNotEmpty && !raw.contains('Instance of')) {
      return raw;
    }
    return fallback;
  }
}

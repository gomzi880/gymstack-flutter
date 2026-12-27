class ImageUrlHelper {
  ImageUrlHelper._();

  static const String origin = 'https://manage.gymstack.in';

  static String? resolve(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed.replaceFirst('http://localhost:8000', origin);
    }
    final clean = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    if (clean.startsWith('storage/') ||
        clean.startsWith('uploads/') ||
        clean.startsWith('assets/')) {
      return '$origin/$clean';
    }
    return '$origin/storage/$clean';
  }

  static String? resolveLogoUrl(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed.replaceFirst('http://localhost:8000', origin);
    }
    final clean = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    if (clean.startsWith('storage/') || clean.startsWith('uploads/')) {
      return '$origin/$clean';
    }
    return '$origin/storage/$clean';
  }

  static String workoutBannerUrl(String? level, {String? name}) {
    if (name != null && name.toLowerCase().contains('test dite')) {
      return 'https://lh3.googleusercontent.com/aida-public/AB6AXuDQVzF7WuqNJzzbgKvPmCEm0sQzxfVwyO8-cY4ykXPERfuWp4DGLeQjc7BAxw-ok5kgF0U2PImMflCpkQhBiMa7XLgi4L8tLj5ALNmehCArx7Ms1niJGSTGqW8SU5v8PZpBrThtu4rxbpiF6hUkfQBBqo7UaWFXEvn6av_3zp65d0hEbiflyrKMpCH2dc2vfEDhQrYpAgsPreb0H95ax_9apEwoGdfqx7jSIXKjbjNQocM8XjODomjmFg_CH3ZreJenk6I';
    }
    if (level == 'Beginner') {
      return 'https://lh3.googleusercontent.com/aida-public/AB6AXuCosWd7EkNBSraQrLYLBxxJ-nCNMPzWWxs0vZWxLzDSxThqByxid9hcR3wIzMBqju8Nl_AdfXL-83YGbvYisZv-7mab05NHblMr_kq9dbHQEy0Bi1JMeRONhw5OFLm3DdFmKzBMNstOQ-g_CdX2mTKL58ols4G0cEy9PWQEcSIGXXTgAVuTeS3z8MwFPZmGQGlkpCuz6QnjbVTnM9lqAoVAgLCDLDZhWrlrq2ibh6YOETsCp1cVQGyjcQ';
    }
    if (level == 'Advanced') {
      return 'https://lh3.googleusercontent.com/aida-public/AB6AXuBS9bfdcNNHcZljvx58qctJyhdQ-fdsUWmEsTpZpzCBN52TFY0oWol0osiGJKQPZSjdd1AIU-kPj4QaiTRZr1TqWqGkmjOof5D3RcjfAAbM_7SyMyXjHgEZ97V09VbdEU9UF4bndkaG3DDnWjbZd0fdtcGA7-hbSKVjViHltKdKR51fhns71z_QLvVkJYsVky4Gv0EPOofHKygaGx3WPYgJFgfC64ZvLXLJootOL5CB12lsb2OEB8OEpA';
    }
    return 'https://lh3.googleusercontent.com/aida-public/AB6AXuA8-2AkP8Ivlb3vcEm1HysTw_3Tj7EYLGxS8_nCG4exdl6_vkzovgZl7uGGIx6sEM25TJ0fSIjr1D7Lx7wJ-1naDKh4rLGNRUUbVPJKb1azNUari6a4Ytu5dU_tUDJeRJ13r8LMqrx8aDLGQorFiQw_tYJWnD_PccvNxSNf0ewzSR4zNgM-PDy9SL07nksPNiR_fWOrJdzsnXRv_dAT-mPYNU0ju7KcziYiHCLId96Co-B7qa1t4UBYxQ';
  }

  static int parseCalories(String? calorieTarget) {
    final calText = calorieTarget ?? '2000';
    final digits = calText.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 2000;
  }

  static String dietCategory(int calories) {
    if (calories < 2000) return 'Weight Loss';
    if (calories <= 2500) return 'Maintenance';
    return 'Bulking';
  }

  static String dietBannerUrl(int calories) {
    if (calories < 2000) {
      return 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?q=80&w=600&auto=format&fit=crop';
    }
    if (calories <= 2500) {
      return 'https://images.unsplash.com/photo-1467003909585-2f8a72700288?q=80&w=600&auto=format&fit=crop';
    }
    return 'https://images.unsplash.com/photo-1544025162-d76694265947?q=80&w=600&auto=format&fit=crop';
  }
}

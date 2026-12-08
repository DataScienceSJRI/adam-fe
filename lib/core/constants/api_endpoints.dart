class ApiEndpoints {
  ApiEndpoints._();

  static const String domain = 'https://datatools.sjri.res.in';
  static const String baseUrl = 'https://datatools.sjri.res.in/ADAM/api/';

  static const String login = 'v1/auth/login';
  static const String logout = 'v1/auth/logout';
  static const String refreshToken = '${baseUrl}v1/auth/refresh';
  static const String getDashboardDetails = 'v1/kpi';
  static const String getRecipes = 'v1/recipes';
  static const String searchRecipes = 'v1/recipes/search';
  static const String registerNotificationToken =
      '${baseUrl}v1/notifications/register-token';
  static const String unregisterNotificationToken =
      '${baseUrl}v1/notifications/device-token';
  static const String getProfile = 'v1/user/profile';
  static const String getPlanDaily = 'v1/plan/daily';
  static const String postDietRecall = 'v1/recall/log';
  static const String postImageRecall = 'v1/recall/image';
  static const String logActivity = 'v1/activity/log';
  static const String getActivities = 'v1/activity';
  static const String getActivityList = 'v1/activity/options';
  static const String getRecall = 'v1/recall';
  static const String getReplacement = 'v1/plan/replacements';
  static const String postReplacement = 'v1/plan/replacements/request';
  static const String reaction = 'v1/plan/reaction';
  static const String reactionRecipe = 'v1/plan/reaction/recipe';
  static const String editRecall = "v1/recall";
  static const String preferenceOnboardingImage =
      "$domain/static/VD/subcategories_sd/Subcategories/";
  static const String preferencesApi = "v1/preferences";
  static const String getWeightLogsApi = "v1/weight/logs";
  static const String postWeightLogsApi = "v1/weight/log";
  static const String getCuisineApi = "v1/outside-foods";
  static const String swapOutsideFood = "v1/outside-foods/swap";
  static const String preferences = "v1/preferences";
  static const String preferencesBulk = 'v1/preferences/bulk';
  static const String preferenceOptions = "v1/preferences/options";
  static const String lowCalOptions = 'v1/low-cal-options';
}

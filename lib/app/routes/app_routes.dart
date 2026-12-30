abstract final class AppRoutes {
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const verification = '/verify-email';
  static const farmSetup = '/farms/setup';
  static const dashboard = '/dashboard';
  static const herd = '/herd';
  static const addAnimal = '/herd/add';
  static const animalProfile = '/herd/animal/:animalId';
  static const editAnimal = '/herd/animal/:animalId/edit';
  static const animalHistory = '/herd/animal/:animalId/history';
  static const animalMilkHistory = '/herd/animal/:animalId/milk';
  static const milk = '/milk';
  static const addMilk = '/milk/add';
  static const milkRecords = '/milk/records';
  static const milkAnalytics = '/milk/analytics';
  static const feed = '/feed';
  static const feedInventory = '/feed/inventory';
  static const addFeedItem = '/feed/inventory/add';
  static const feedPurchase = '/feed/purchase';
  static const feedConsume = '/feed/consume';
  static const feedAdjust = '/feed/adjust';
  static const feedAnalytics = '/feed/analytics';
  static const finance = '/finance';
  static const more = '/more';
  static const foundation = '/home';

  static String animalProfilePath(String animalId) => '/herd/animal/$animalId';
  static String editAnimalPath(String animalId) =>
      '/herd/animal/$animalId/edit';
  static String animalHistoryPath(String animalId) =>
      '/herd/animal/$animalId/history';
  static String animalMilkHistoryPath(String animalId) =>
      '/herd/animal/$animalId/milk';
}

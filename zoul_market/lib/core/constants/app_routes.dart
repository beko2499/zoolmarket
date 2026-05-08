/// مسارات التطبيق
class AppRoutes {
  AppRoutes._();

  // Auth
  static const String splash = '/';
  static const String auth = '/auth';
  static const String roleSelection = '/auth/role-selection';
  static const String userOnboarding = '/auth/onboarding';
  static const String pendingApproval = '/auth/pending-approval';
  
  // User
  static const String userHome = '/user/home';
  static const String userSearch = '/user/search';
  static const String userWallet = '/user/wallet';
  static const String userCart = '/user/cart';
  static const String userOrders = '/user/orders';
  static const String userInvoices = '/user/invoices';
  static const String userProfile = '/user/profile';
  static const String userFavorites = '/user/favorites';
  static const String userNotifications = '/user/notifications';
  static const String productDetails = '/user/product/:id';
  static const String checkout = '/user/checkout';
  static const String invoice = '/user/invoice/:id';
  static const String deliveryLocation = '/user/delivery-location/:orderId';
  static const String orderTracking = '/user/order-tracking/:id';
  static const String userChats = '/user/chats';
  static const String negotiationChat = '/user/chat/:orderId';
  static const String courierNegotiation = '/user/courier-chat/:orderId';
  static const String userScanner = '/user/scanner';
  static const String store = '/store/:merchantId';
  static const String directChat = '/user/direct-chat/:merchantId';
  
  // Merchant
  static const String merchantRegistration = '/merchant/registration';
  static const String merchantDashboard = '/merchant/dashboard';
  static const String merchantChats = '/merchant/chats';
  static const String merchantChat = '/merchant/chat/:orderId';
  static const String merchantProducts = '/merchant/products';
  static const String addProduct = '/merchant/products/add';
  static const String editProduct = '/merchant/products/edit/:id';
  static const String merchantOrders = '/merchant/orders';
  static const String merchantOrderDetail = '/merchant/orders/:id';
  static const String merchantWallet = '/merchant/wallet';
  static const String merchantProfile = '/merchant/profile';
  static const String editMerchant = '/merchant/edit';
  static const String merchantScanBarcode = '/merchant/scan/:orderId';
  static const String merchantScanner = '/merchant/scanner';
  static const String merchantNotifications = '/merchant/notifications';


  // Helper to build dynamic routes
  static String productDetailsPath(String id) => '/user/product/$id';
  static String invoicePath(String id) => '/user/invoice/$id';
  static String orderTrackingPath(String id) => '/user/order-tracking/$id';
  static String negotiationChatPath(String orderId) => '/user/chat/$orderId';
  static String courierNegotiationPath(String orderId) => '/user/courier-chat/$orderId';
  static String deliveryLocationPath(String orderId) => '/user/delivery-location/$orderId';
  static String merchantOrderDetailPath(String id) => '/merchant/orders/$id';
  static String editProductPath(String id) => '/merchant/products/edit/$id';
  static String merchantScanBarcodePath(String orderId) => '/merchant/scan/$orderId';
  static String merchantChatPath(String orderId) => '/merchant/chat/$orderId';

  static String storePath(String merchantId) => '/store/$merchantId';
  static String directChatPath(String merchantId) => '/user/direct-chat/$merchantId';
}

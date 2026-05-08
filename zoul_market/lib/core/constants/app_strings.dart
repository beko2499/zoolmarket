/// نصوص التطبيق العربية
class AppStrings {
  AppStrings._();

  // App
  static const String appName = 'زول ماركت';
  static const String appTagline = 'سوقك في جيبك';

  // Auth
  static const String login = 'تسجيل الدخول';
  static const String register = 'إنشاء حساب';
  static const String email = 'البريد الإلكتروني';
  static const String password = 'كلمة المرور';
  static const String confirmPassword = 'تأكيد كلمة المرور';
  static const String forgotPassword = 'نسيت كلمة المرور؟';
  static const String orLoginWith = 'أو الدخول عبر';
  static const String google = 'جوجل';
  static const String logout = 'تسجيل الخروج';
  static const String noAccount = 'ليس لديك حساب؟';
  static const String hasAccount = 'لديك حساب بالفعل؟';

  // Roles
  static const String user = 'مستخدم';
  static const String merchant = 'تاجر';
  static const String courier = 'مندوب';

  // Navigation
  static const String home = 'الرئيسية';
  static const String search = 'البحث';
  static const String cart = 'السلة';
  static const String wallet = 'المحفظة';
  static const String orders = 'الطلبات';
  static const String profile = 'الحساب';
  static const String dashboard = 'لوحة التحكم';
  static const String products = 'المنتجات';
  static const String earnings = 'الأرباح';
  static const String availableOrders = 'الطلبات المتاحة';
  static const String myOrders = 'طلباتي';

  // Products
  static const String addProduct = 'إضافة منتج';
  static const String editProduct = 'تعديل المنتج';
  static const String productName = 'اسم المنتج';
  static const String productPrice = 'السعر';
  static const String productDescription = 'الوصف';
  static const String productCategory = 'التصنيف';
  static const String category = 'التصنيف';
  static const String price = 'السعر';
  static const String stock = 'المخزون';
  static const String addToCart = 'أضف للسلة';
  static const String negotiate = 'تفاوض';
  static const String buy = 'شراء';

  // Cart
  static const String emptyCart = 'السلة فارغة';
  static const String subtotal = 'المجموع الفرعي';
  static const String total = 'الإجمالي';
  static const String checkout = 'إتمام الشراء';
  static const String addMoreProducts = 'إضافة منتجات أخرى';
  static const String cannotMixStores = 'لا يمكن إضافة منتجات من متاجر مختلفة';

  // Wallet
  static const String balance = 'الرصيد';
  static const String recharge = 'شحن';
  static const String withdraw = 'سحب';
  static const String transactions = 'المعاملات';
  static const String rechargeOptions = 'خيارات الشحن';
  static const String whatsapp = 'واتساب';
  static const String telegram = 'تيليجرام';

  // Order
  static const String orderNumber = 'رقم الطلب';
  static const String orderStatus = 'حالة الطلب';
  static const String pending = 'قيد الانتظار';
  static const String paid = 'مدفوع';
  static const String pickup = 'قيد الاستلام';
  static const String delivering = 'في الطريق';
  static const String delivered = 'تم التسليم';
  static const String cancelled = 'ملغي';
  static const String requestCourier = 'طلب مندوب توصيل';
  static const String selfPickup = 'الاستلام بنفسي';
  static const String confirmPayment = 'تأكيد الدفع';

  // Chat
  static const String sendMessage = 'إرسال';
  static const String typeMessage = 'اكتب رسالتك...';
  static const String proposedPrice = 'السعر المقترح';
  static const String proposePrice = 'اقتراح سعر';
  static const String accept = 'قبول';
  static const String reject = 'رفض';
  static const String proposalSent = 'تم إرسال الاقتراح';
  static const String waitingResponse = 'في انتظار الرد';

  // Delivery
  static const String deliveryLocation = 'موقع التوصيل';
  static const String city = 'المدينة';
  static const String locationDescription = 'وصف المكان';
  static const String proposedDeliveryPrice = 'سعر التوصيل المقترح';
  static const String publishToDrivers = 'نشر للمناديب';
  static const String proposeDeliveryPrice = 'اقتراح سعر التوصيل';
  static const String amountWillBeLocked = 'سيتم حجز المبلغ حتى التسليم';

  // Merchant
  static const String storeName = 'اسم المتجر';
  static const String storeInfo = 'معلومات المتجر';
  static const String idCard = 'بطاقة الهوية';
  static const String uploadIdCard = 'رفع بطاقة الهوية';
  static const String newOrders = 'طلبات جديدة';
  static const String totalSales = 'إجمالي المبيعات';
  static const String scanBarcode = 'مسح الباركود';
  static const String scanFromCourier = 'امسح الكود من المندوب';

  // Courier
  static const String vehicleInfo = 'معلومات المركبة';
  static const String residenceProof = 'إثبات السكن';
  static const String fromArea = 'من منطقة';
  static const String toArea = 'إلى منطقة';
  static const String selectOrder = 'اختيار الطلب';
  static const String openMapsToMerchant = 'فتح الخريطة للتاجر';
  static const String openMapsToCustomer = 'فتح الخريطة للعميل';
  static const String deliveryBarcode = 'باركود التسليم';

  // Common
  static const String save = 'حفظ';
  static const String cancel = 'إلغاء';
  static const String confirm = 'تأكيد';
  static const String delete = 'حذف';
  static const String edit = 'تعديل';
  static const String loading = 'جارٍ التحميل...';
  static const String error = 'خطأ';
  static const String success = 'تم بنجاح';
  static const String noData = 'لا توجد بيانات';
  static const String retry = 'إعادة المحاولة';
  static const String sdp = 'ج.س'; // جنيه سوداني

  // Errors
  static const String invalidEmail = 'بريد إلكتروني غير صالح';
  static const String weakPassword = 'كلمة المرور ضعيفة';
  static const String emailInUse = 'البريد مستخدم مسبقاً';
  static const String wrongPassword = 'كلمة المرور غير صحيحة';
  static const String userNotFound = 'المستخدم غير موجود';
  static const String networkError = 'خطأ في الاتصال';
  static const String insufficientBalance = 'رصيد غير كافٍ';
}

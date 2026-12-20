import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../providers/locale_provider.dart';

class AppStrings {
  const AppStrings._(this.isEnglish);

  static const AppStrings vi = AppStrings._(false);
  static const AppStrings en = AppStrings._(true);

  final bool isEnglish;

  String get languageCode => isEnglish ? 'en' : 'vi';

  /// Reads the active [LocaleProvider] when present, falling back to Vietnamese
  /// so standalone widget tests that do not register [LocaleProvider] keep the
  /// default locale without crashing.
  static AppStrings of(BuildContext context, {bool listen = true}) {
    try {
      final provider = Provider.of<LocaleProvider>(context, listen: listen);
      return provider.isEnglish ? en : vi;
    } on ProviderNotFoundException {
      return vi;
    }
  }

  /// Safe variant for event handlers and async callbacks outside `build`.
  static AppStrings read(BuildContext context) => of(context, listen: false);

  String _t(String viText, String enText) => isEnglish ? enText : viText;

  // Brand & common
  String get appName => _t('Kho Thông Minh', 'Smart Inventory');
  String get appSubtitle => _t('Quản lý kho hàng', 'Warehouse management');
  String get navSectionLabel => _t('ĐIỀU HƯỚNG', 'NAVIGATION');
  String get refresh => _t('Làm mới', 'Refresh');
  String get refreshTooltip => _t('Làm mới dữ liệu', 'Refresh data');
  String get retry => _t('Thử lại', 'Retry');
  String get cancel => _t('Hủy', 'Cancel');
  String get confirm => _t('Xác nhận', 'Confirm');
  String get close => _t('Đóng', 'Close');
  String get edit => _t('Chỉnh sửa', 'Edit');
  String get back => _t('Quay lại', 'Back');
  String get viewAll => _t('Xem tất cả', 'View all');
  String get clearFilters => _t('Xóa bộ lọc', 'Clear filters');
  String get actions => _t('Thao tác', 'Actions');
  String get liveData => _t('Dữ liệu trực tiếp', 'Live data');
  String get loadingData => _t('Đang tải dữ liệu...', 'Loading data...');
  String get loadErrorTitle =>
      _t('Không thể tải dữ liệu', 'Unable to load data');
  String get notFoundTitle => _t('Không tìm thấy trang', 'Page not found');
  String get notFoundMessage => _t(
    'Đường dẫn bạn truy cập không tồn tại hoặc đã được thay đổi.',
    'The page you requested does not exist or has been moved.',
  );
  String get goDashboard => _t('Về trang tổng quan', 'Back to dashboard');

  // Roles & auth
  String get roleAdminFull => _t('Quản trị viên', 'Administrator');
  String get roleAdminShort => 'Admin';
  String get roleStaffFull => _t('Nhân viên kho', 'Warehouse Staff');
  String get roleStaffShort => _t('Nhân viên', 'Staff');
  String get roleStaffShortDesktop => _t('Nhân viên', 'Warehouse Staff');
  String get roleFooterAdmin =>
      _t('Quyền: Admin (Toàn quyền)', 'Role: Admin (Full access)');
  String get roleFooterStaff =>
      _t('Quyền: Nhân viên kho', 'Role: Warehouse Staff');
  String get logout => _t('Đăng xuất', 'Sign out');
  String get logoutCompact => _t('Đăng xuất', 'Logout');
  String logoutTooltip(String username) => _t(
    'Đăng xuất tài khoản ($username)',
    'Sign out ($username)',
  );

  // Language toggle
  String get switchLanguageTooltip => _t(
    'Chuyển sang tiếng Anh (EN)',
    'Switch to Vietnamese (VI)',
  );

  // Navigation
  String get navDashboard => _t('Tổng quan', 'Dashboard');
  String get navDashboardSubtitle => _t(
    'Tình hình tồn kho và hoạt động gần đây',
    'Inventory overview and recent activity',
  );
  String get navProducts => _t('Sản phẩm', 'Products');
  String get navProductsSubtitle => _t(
    'Danh mục sản phẩm và thông tin tồn kho',
    'Product catalog and stock levels',
  );
  String get navProductDetail => _t('Chi tiết sản phẩm', 'Product details');
  String get navProductDetailSubtitle => _t(
    'Thông tin sản phẩm và lịch sử giao dịch kho',
    'Product information and stock history',
  );
  String get navInventory => _t('Kho hàng', 'Inventory');
  String get navInventorySubtitle => _t(
    'Nhập xuất kho và lịch sử giao dịch',
    'Stock in/out and transaction history',
  );
  String get navCategories => _t('Danh mục', 'Categories');
  String get navCategoriesSubtitle => _t(
    'Nhóm sản phẩm đang hoạt động',
    'Active product categories',
  );

  // API health chip
  String get apiChecking => _t('Đang kiểm tra', 'Checking');
  String get apiOnline => _t('API trực tuyến', 'API online');
  String get apiOffline => _t('Mất kết nối', 'Offline');
  String get apiNotChecked => _t('Chưa kiểm tra', 'Not checked');
  String get apiShortOnline => 'API';
  String get apiShortOffline => _t('Lỗi', 'Err');
  String get apiCheckTooltip => _t(
    'Nhấn để kiểm tra lại kết nối API',
    'Click to recheck API connection',
  );

  // Login screen
  String get loginSubtitle => _t(
    'Đăng nhập hệ thống quản lý kho',
    'Sign in to the inventory system',
  );
  String get loginCheckingSession => _t(
    'Đang kiểm tra phiên đăng nhập...',
    'Checking session...',
  );
  String get loginUsernameLabel => _t('Tên đăng nhập', 'Username');
  String get loginUsernameHint => _t(
    'VD: admin hoặc nhanvien',
    'e.g. admin or staff',
  );
  String get loginUsernameRequired => _t(
    'Vui lòng nhập tên đăng nhập.',
    'Please enter your username.',
  );
  String get loginPasswordLabel => _t('Mật khẩu', 'Password');
  String get loginPasswordRequired => _t(
    'Vui lòng nhập mật khẩu.',
    'Please enter your password.',
  );
  String get loginShowPassword => _t('Hiện mật khẩu', 'Show password');
  String get loginHidePassword => _t('Ẩn mật khẩu', 'Hide password');
  String get loginButton => _t('Đăng nhập', 'Sign in');
  String get loginGenericError => _t(
    'Không thể đăng nhập lúc này. Vui lòng thử lại.',
    'Unable to sign in right now. Please try again.',
  );
  String get loginRolesTitle =>
      _t('Phân quyền trong hệ thống', 'System role permissions');
  String get loginAdminDesc => _t(
    '• Quản trị viên (Admin): toàn quyền sản phẩm, ảnh, danh mục, nhập/xuất và thống kê.',
    '• Admin: full access to products, images, categories, stock movements, and analytics.',
  );
  String get loginStaffDesc => _t(
    '• Nhân viên kho: xem hàng hóa và thực hiện phiếu nhập / xuất kho.',
    '• Warehouse Staff: browse inventory and record stock-in / stock-out transactions.',
  );

  // Dashboard
  String get dashboardSubtitle => _t(
    'Theo dõi nhanh tình hình tồn kho và hoạt động nhập xuất.',
    'Monitor stock levels and recent warehouse activity.',
  );
  String get dashboardStockAction => _t('Nhập / xuất kho', 'Stock in / out');
  String get statActiveProducts =>
      _t('Sản phẩm đang hoạt động', 'Active products');
  String get statActiveProductsSub =>
      _t('Sản phẩm có thể giao dịch', 'Tradable items');
  String get statTotalUnits => _t('Tổng tồn kho', 'Total units');
  String get statTotalUnitsSub =>
      _t('Tổng số lượng trên toàn kho', 'Total quantity in stock');
  String get statInventoryValue => _t('Giá trị tồn kho', 'Inventory value');
  String get statInventoryValueSub =>
      _t('Theo đơn giá hiện tại', 'Based on current unit prices');
  String get statLowStock => _t('Sắp hết hàng', 'Low stock');
  String get statLowStockSub => _t('Cần bổ sung hàng', 'Needs restocking');
  String get statOutOfStock => _t('Hết hàng', 'Out of stock');
  String get statOutOfStockSub => _t('Cần xử lý ngay', 'Needs immediate action');
  String stockAlertMessage(int low, int out) => _t(
    'Có $low sản phẩm sắp hết hàng và $out sản phẩm đã hết hàng. Hãy kiểm tra và bổ sung hàng kịp thời.',
    'There are $low low-stock products and $out out-of-stock products. Please review and restock promptly.',
  );
  String get viewProducts => _t('Xem sản phẩm', 'View products');
  String get recentTransactions => _t('Giao dịch gần đây', 'Recent transactions');
  String get recentTransactionsSub => _t(
    'Các thao tác nhập xuất kho mới nhất trong hệ thống.',
    'Latest stock-in and stock-out entries.',
  );
  String get noTransactionsTitle =>
      _t('Chưa có giao dịch kho', 'No transactions yet');
  String get noTransactionsMessage => _t(
    'Các giao dịch nhập kho và xuất kho sẽ xuất hiện tại đây.',
    'Stock-in and stock-out transactions will appear here.',
  );

  // Admin monthly charts
  String get chartsTitle =>
      _t('Thống kê theo tháng (Admin)', 'Monthly analytics (Admin)');
  String get chartsSubtitle => _t(
    'Biểu đồ số lượt nhập/xuất kho và doanh số ước tính từ giao dịch xuất kho.',
    'Monthly stock-in/out order counts and estimated sales value from stock-out orders.',
  );
  String monthsOption(int count) => _t('$count tháng', '$count mo');
  String get chartMovementsTitle =>
      _t('Đơn nhập – xuất kho theo tháng', 'Monthly stock-in vs stock-out orders');
  String get chartMovementsSubtitle => _t(
    'So sánh số phiếu nhập kho và xuất kho mỗi tháng.',
    'Comparison of stock-in and stock-out orders per month.',
  );
  String get chartRevenueTitle =>
      _t('Doanh số xuất kho theo tháng', 'Monthly stock-out sales value');
  String get chartRevenueSubtitle => _t(
    'Tổng giá trị xuất kho (số lượng xuất × đơn giá).',
    'Total outbound value (quantity out × unit price).',
  );
  String get legendStockIn => _t('Nhập kho', 'Stock in');
  String get legendStockOut => _t('Xuất kho', 'Stock out');
  String get legendRevenue => _t('Doanh số (VNĐ)', 'Sales (VND)');
  String get chartNoData =>
      _t('Chưa có dữ liệu theo tháng.', 'No monthly data yet.');
  String get chartNoRevenueData =>
      _t('Chưa có dữ liệu doanh số.', 'No sales data yet.');
  String movementsTooltip(
    String label,
    int inOrders,
    String inUnits,
    int outOrders,
    String outUnits,
  ) => _t(
    '$label\nNhập: $inOrders phiếu ($inUnits SP)\nXuất: $outOrders phiếu ($outUnits SP)',
    '$label\nIn: $inOrders orders ($inUnits units)\nOut: $outOrders orders ($outUnits units)',
  );
  String revenueTooltip(String label, String outValue, String inValue) => _t(
    '$label\nDoanh số xuất: $outValue\nGiá trị nhập: $inValue',
    '$label\nSales (out): $outValue\nStock-in value: $inValue',
  );
  String compactVnd(double value) {
    if (value <= 0) return '0';
    if (value >= 1000000000) {
      return isEnglish
          ? '${(value / 1000000000).toStringAsFixed(1)}B'
          : '${(value / 1000000000).toStringAsFixed(1)} tỷ';
    }
    if (value >= 1000000) {
      return isEnglish
          ? '${(value / 1000000).toStringAsFixed(1)}M'
          : '${(value / 1000000).toStringAsFixed(1)} tr';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}k';
    }
    return value.toStringAsFixed(0);
  }

  // Stock status & transaction type
  String stockStatusLabel(String apiValue) {
    return switch (apiValue) {
      'LOW_STOCK' => _t('Sắp hết', 'Low stock'),
      'OUT_OF_STOCK' => _t('Hết hàng', 'Out of stock'),
      _ => _t('Còn hàng', 'In stock'),
    };
  }

  String transactionTypeLabel(bool isStockIn) =>
      isStockIn ? _t('Nhập kho', 'Stock in') : _t('Xuất kho', 'Stock out');
  String transactionTypeShort(bool isStockIn) =>
      isStockIn ? _t('Nhập', 'In') : _t('Xuất', 'Out');

  // Products list
  String get productsSubtitleAdmin => _t(
    'Tìm kiếm, lọc và quản lý thông tin sản phẩm trong kho.',
    'Search, filter, and manage product information.',
  );
  String get productsSubtitleStaff => _t(
    'Tra cứu thông tin và tồn kho sản phẩm (chế độ nhân viên kho).',
    'Look up product details and stock levels (staff view).',
  );
  String get addProduct => _t('Thêm sản phẩm', 'Add product');
  String get productListTitle => _t('Danh sách sản phẩm', 'Product list');
  String get loadingProducts =>
      _t('Đang tải dữ liệu sản phẩm...', 'Loading products...');
  String productsFound(int total) => _t(
    'Tìm thấy $total sản phẩm phù hợp.',
    'Found $total matching products.',
  );
  String get searchProductHint =>
      _t('Tìm theo tên hoặc SKU...', 'Search by name or SKU...');
  String get clearSearch => _t('Xóa tìm kiếm', 'Clear search');
  String get categoryLabel => _t('Danh mục', 'Category');
  String get allCategories => _t('Tất cả danh mục', 'All categories');
  String get sortLabel => _t('Sắp xếp', 'Sort by');
  String sortOption(String key) {
    return switch (key) {
      'name' => _t('Tên sản phẩm', 'Product name'),
      'unitPrice' => _t('Đơn giá', 'Unit price'),
      'quantity' => _t('Tồn kho', 'Stock'),
      _ => _t('Mới nhất', 'Newest'),
    };
  }

  String get sortAscTooltip =>
      _t('Đang sắp xếp tăng dần', 'Sorted ascending');
  String get sortDescTooltip =>
      _t('Đang sắp xếp giảm dần', 'Sorted descending');
  String get emptyProductsTitle =>
      _t('Chưa có sản phẩm phù hợp', 'No matching products');
  String get emptyProductsAdmin => _t(
    'Thử thay đổi từ khóa hoặc bộ lọc, hoặc tạo sản phẩm mới để bắt đầu quản lý kho.',
    'Try changing your search or filters, or create a new product to get started.',
  );
  String get emptyProductsStaff => _t(
    'Thử thay đổi từ khóa hoặc bộ lọc để tìm sản phẩm.',
    'Try changing your search or filters to find products.',
  );
  String get deleteProduct => _t('Xóa sản phẩm', 'Delete product');
  String get deleteProductTitle => _t('Xóa sản phẩm?', 'Delete product?');
  String deleteProductMessage(String name) => _t(
    'Sản phẩm "$name" sẽ được chuyển sang trạng thái ngừng hoạt động. Lịch sử giao dịch vẫn được giữ lại.',
    'Product "$name" will be marked inactive. Its transaction history will be preserved.',
  );
  String deletedProductSuccess(String name) =>
      _t('Đã xóa sản phẩm "$name".', 'Deleted product "$name".');
  String get deleteProductError => _t(
    'Không thể xóa sản phẩm. Vui lòng thử lại.',
    'Unable to delete product. Please try again.',
  );

  // Table headers
  String get colSku => 'SKU';
  String get colProduct => _t('Sản phẩm', 'Product');
  String get colCategory => _t('Danh mục', 'Category');
  String get colUnitPrice => _t('Đơn giá', 'Unit price');
  String get colStock => _t('Tồn kho', 'Stock');
  String get colStatus => _t('Trạng thái', 'Status');
  String get colActions => _t('Thao tác', 'Actions');
  String get colTime => _t('Thời gian', 'Time');
  String get colType => _t('Loại', 'Type');
  String get colQuantity => _t('Số lượng', 'Quantity');
  String get colNote => _t('Ghi chú', 'Note');

  // Product detail
  String get loadingProductDetail =>
      _t('Đang tải chi tiết sản phẩm...', 'Loading product details...');
  String get productNotFoundTitle =>
      _t('Không tìm thấy sản phẩm', 'Product not found');
  String get productNotFoundMessage => _t(
    'Sản phẩm không tồn tại hoặc đã ngừng hoạt động. Vui lòng quay lại danh sách sản phẩm.',
    'This product does not exist or is inactive. Please return to the product list.',
  );
  String get backToList => _t('Quay lại danh sách', 'Back to list');
  String get productImageTitle => _t('Ảnh sản phẩm', 'Product image');
  String get productImagePresent =>
      _t('Ảnh đại diện của sản phẩm.', 'Main product photo.');
  String get productImageMissing =>
      _t('Sản phẩm chưa có ảnh đại diện.', 'No image uploaded yet.');
  String get productInfoTitle => _t('Thông tin sản phẩm', 'Product information');
  String get productInfoSubtitle => _t(
    'Dữ liệu nhận trực tiếp từ hệ thống quản lý kho.',
    'Data loaded directly from the inventory system.',
  );
  String get skuCodeLabel => _t('Mã SKU', 'SKU');
  String get productNameLabel => _t('Tên sản phẩm', 'Product name');
  String get reorderLevelLabel => _t('Mức tồn tối thiểu', 'Reorder level');
  String get createdAtLabel => _t('Ngày tạo', 'Created at');
  String unitsCount(String formatted) =>
      _t('$formatted sản phẩm', '$formatted units');
  String get stockStatusTitle => _t('Tình trạng tồn kho', 'Stock status');
  String get stockStatusSubtitle => _t(
    'Tồn kho hiện tại và thao tác nhanh.',
    'Current stock and quick actions.',
  );
  String get currentAvailable => _t('Số lượng hiện có', 'Available quantity');
  String get unitsLabel => _t('sản phẩm', 'units');
  String get stockIn => _t('Nhập kho', 'Stock in');
  String get stockOut => _t('Xuất kho', 'Stock out');
  String get productDescriptionTitle => _t('Mô tả sản phẩm', 'Description');
  String get productHistoryTitle => _t('Lịch sử giao dịch', 'Transaction history');
  String get productHistorySubtitle => _t(
    '10 giao dịch kho gần nhất của sản phẩm này.',
    'Latest 10 stock transactions for this product.',
  );
  String get noProductTransactionsTitle =>
      _t('Chưa có giao dịch', 'No transactions');
  String get noProductTransactionsMessage => _t(
    'Sản phẩm này chưa có lịch sử nhập kho hoặc xuất kho.',
    'This product has no stock-in or stock-out history yet.',
  );
  String stockMovedSuccess(bool isIn, String qty, String productName) => _t(
    'Đã ${isIn ? 'nhập' : 'xuất'} $qty sản phẩm "$productName".',
    '${isIn ? 'Stocked in' : 'Stocked out'} $qty units of "$productName".',
  );

  // Product form dialog
  String get editProductTitle => _t('Chỉnh sửa sản phẩm', 'Edit product');
  String get editProductSubtitle => _t(
    'Cập nhật thông tin sản phẩm. Tồn kho chỉ thay đổi qua giao dịch kho.',
    'Update product info. Stock only changes via inventory transactions.',
  );
  String get addProductSubtitle => _t(
    'Tạo sản phẩm mới. Tồn kho ban đầu luôn là 0.',
    'Create a new product. Initial stock is always 0.',
  );
  String get noCategoriesWarning => _t(
    'Chưa có danh mục. Vui lòng tạo danh mục trước khi thêm sản phẩm.',
    'No categories yet. Please create a category before adding a product.',
  );
  String get createCategory => _t('Tạo danh mục', 'Create category');
  String get skuRequiredLabel => _t('Mã SKU *', 'SKU *');
  String get skuHint => _t('VD: SP-001', 'e.g. SP-001');
  String get productNameRequiredLabel => _t('Tên sản phẩm *', 'Product name *');
  String get productNameHint => _t('VD: Áo thun cotton', 'e.g. Cotton T-shirt');
  String get categoryRequiredLabel => _t('Danh mục *', 'Category *');
  String get categoryRequiredError =>
      _t('Vui lòng chọn danh mục.', 'Please select a category.');
  String get reorderRequiredLabel =>
      _t('Mức tồn kho tối thiểu *', 'Reorder level *');
  String get reorderHint => _t('VD: 10', 'e.g. 10');
  String get priceRequiredLabel => _t('Đơn giá (VND) *', 'Unit price (VND) *');
  String get priceHint => _t('VD: 250000', 'e.g. 250000');
  String get descriptionLabel => _t('Mô tả', 'Description');
  String get descriptionHint => _t(
    'Thông tin thêm về sản phẩm (không bắt buộc)',
    'Additional product details (optional)',
  );
  String get saveChanges => _t('Lưu thay đổi', 'Save changes');
  String get createProduct => _t('Tạo sản phẩm', 'Create product');
  String get retrySaveImage => _t('Thử lưu ảnh lại', 'Retry image upload');
  String get saveProductError => _t(
    'Không thể lưu sản phẩm. Vui lòng thử lại.',
    'Unable to save product. Please try again.',
  );
  String get readImageError => _t(
    'Không thể đọc tệp ảnh đã chọn. Vui lòng thử lại.',
    'Unable to read the selected image file. Please try again.',
  );
  String get updateImageError => _t(
    'Không thể cập nhật ảnh sản phẩm. Vui lòng thử lại.',
    'Unable to update product image. Please try again.',
  );
  String partialSaveError(String imageError) => _t(
    'Sản phẩm đã được lưu, nhưng ảnh chưa được lưu: $imageError. Bấm “Thử lưu ảnh lại” để thử lại mà không tạo sản phẩm mới.',
    'Product saved, but the image could not be saved: $imageError. Click “Retry image upload” to try again without creating a duplicate product.',
  );
  String productSavedMessage({
    required bool created,
    required String outcome,
    String? imageError,
  }) {
    final base = created
        ? _t('Đã tạo sản phẩm mới.', 'Product created.')
        : _t('Đã cập nhật sản phẩm.', 'Product updated.');
    return switch (outcome) {
      'uploaded' =>
        '$base ${_t('Ảnh sản phẩm đã được tải lên.', 'Product image uploaded.')}',
      'removed' =>
        '$base ${_t('Ảnh sản phẩm đã được xóa.', 'Product image removed.')}',
      'previewOnly' =>
        '$base ${_t('Ảnh chỉ được xem trước và chưa được tải lên vì tính năng quản lý ảnh đang tắt.', 'Image was previewed only and not uploaded because image management is disabled.')}',
      'failed' =>
        '$base ${_t('Tuy nhiên ảnh chưa được cập nhật: ${imageError ?? 'lỗi không xác định'}', 'However the image was not updated: ${imageError ?? 'unknown error'}')}',
      _ => base,
    };
  }

  // Product image widgets
  String get noImageTooltip => _t('Chưa có ảnh', 'No image');
  String get imageBrokenTooltip =>
      _t('Không tải được ảnh', 'Failed to load image');
  String get imageSemanticLabel => _t('Ảnh sản phẩm', 'Product image');
  String get imageSelectedTitle => _t('Ảnh mới đã chọn', 'New image selected');
  String get imageWillRemoveTitle => _t('Ảnh sẽ bị xóa', 'Image will be removed');
  String get imageCurrentTitle => _t('Ảnh hiện tại', 'Current image');
  String get imageFormatsHint =>
      _t('JPEG, PNG hoặc WebP • tối đa 5 MB.', 'JPEG, PNG, or WebP • max 5 MB.');
  String get changeImage => _t('Đổi ảnh', 'Change image');
  String get pickImage => _t('Chọn ảnh', 'Choose image');
  String get clearSelectedImage => _t('Bỏ ảnh đã chọn', 'Clear selection');
  String get removeImage => _t('Xóa ảnh', 'Remove image');
  String get removeImageTooltipEnabled =>
      _t('Xóa ảnh khỏi sản phẩm', 'Remove product image');
  String get removeImageTooltipDisabled => _t(
    'Chức năng xóa ảnh đang tắt cho đến khi có xác thực quản trị an toàn.',
    'Image removal is disabled until admin authentication is enabled.',
  );
  String get undoRemoveImage => _t('Hoàn tác xóa', 'Undo remove');
  String get uploadingImage => _t(
    'Đang tải ảnh lên và lưu vào cơ sở dữ liệu...',
    'Uploading image and saving to database...',
  );
  String get uploadPendingHint => _t(
    'Ảnh mới sẽ được tải lên khi bạn lưu sản phẩm.',
    'The new image will be uploaded when you save the product.',
  );
  String get previewOnlyBadge => _t('Chỉ xem trước', 'Preview only');
  String get previewOnlyHint => _t(
    'Ảnh chưa được tải lên và sẽ không được lưu.',
    'The image has not been uploaded and will not be saved.',
  );
  String get imageDisabledNote => _t(
    'Tính năng quản lý ảnh đang tắt trên máy chủ. Bạn vẫn có thể chọn ảnh để xem trước, nhưng ảnh sẽ không được lưu.',
    'Image management is disabled on the server. You can preview an image, but it will not be saved.',
  );
  String get imageUnreadable => _t('Không đọc được ảnh', 'Unreadable image');

  // Inventory screen & stock movement dialog
  String get inventorySubtitle => _t(
    'Thực hiện nhập kho, xuất kho và tra cứu lịch sử giao dịch.',
    'Record stock-in/out movements and browse transaction history.',
  );
  String get createTransactionTitle =>
      _t('Tạo giao dịch kho', 'Create stock transaction');
  String get createTransactionSubtitle => _t(
    'Tồn kho chỉ thay đổi thông qua giao dịch nhập hoặc xuất.',
    'Stock levels only change through stock-in or stock-out entries.',
  );
  String get noProductsForInventory => _t(
    'Cần có sản phẩm đang hoạt động trước khi thực hiện nhập/xuất kho.',
    'Active products are required before recording stock movements.',
  );
  String get noProductsTitle => _t('Chưa có sản phẩm', 'No products yet');
  String get currentStockLabel => _t('Tồn kho hiện tại', 'Current stock');
  String get quantityRequiredLabel => _t('Số lượng *', 'Quantity *');
  String get quantityHint => _t('Nhập số lượng', 'Enter quantity');
  String get noteLabel => _t('Ghi chú', 'Note');
  String get noteHint => _t(
    'Ví dụ: Nhập hàng từ nhà cung cấp',
    'e.g. Restock from supplier',
  );
  String get confirmStockIn => _t('Xác nhận nhập kho', 'Confirm stock in');
  String get confirmStockOut => _t('Xác nhận xuất kho', 'Confirm stock out');
  String get selectProductRequired =>
      _t('Vui lòng chọn sản phẩm.', 'Please select a product.');
  String get selectedProductInactive => _t(
    'Sản phẩm đã chọn không còn hoạt động.',
    'The selected product is no longer active.',
  );
  String stockOutExceeds(String qty, String current) => _t(
    'Số lượng xuất ($qty) vượt quá tồn kho hiện tại ($current).',
    'Stock-out quantity ($qty) exceeds current stock ($current).',
  );
  String get transactionError => _t(
    'Không thể thực hiện giao dịch. Vui lòng thử lại.',
    'Unable to record transaction. Please try again.',
  );
  String get historyTitle => _t('Lịch sử giao dịch', 'Transaction history');
  String get historySubtitle => _t(
    'Theo dõi toàn bộ hoạt động nhập xuất kho.',
    'Track all stock-in and stock-out activity.',
  );
  String get filterByProduct => _t('Lọc theo sản phẩm', 'Filter by product');
  String get allProducts => _t('Tất cả sản phẩm', 'All products');
  String get transactionTypeFilter => _t('Loại giao dịch', 'Transaction type');
  String get allTypes => _t('Tất cả loại', 'All types');
  String get loadingHistory =>
      _t('Đang tải lịch sử giao dịch...', 'Loading transaction history...');
  String get noMatchingTransactionsTitle =>
      _t('Chưa có giao dịch phù hợp', 'No matching transactions');
  String get noMatchingTransactionsMessage => _t(
    'Thử thay đổi bộ lọc hoặc thực hiện giao dịch nhập/xuất kho đầu tiên.',
    'Try adjusting filters or record your first stock transaction.',
  );

  // Product picker
  String get pickerNoProducts =>
      _t('Chưa có sản phẩm để lựa chọn', 'No products available');
  String get pickerPlaceholder => _t('Chọn sản phẩm...', 'Select a product...');
  String get pickerTitle => _t('Chọn sản phẩm', 'Select product');
  String get pickerNoMatch => _t(
    'Không tìm thấy sản phẩm phù hợp.',
    'No matching products found.',
  );
  String stockShort(String qty) => _t('Tồn: $qty', 'Stock: $qty');

  // Pagination
  String paginationSummary(String first, String last, String total) => _t(
    'Hiển thị $first–$last trong $total kết quả',
    'Showing $first–$last of $total results',
  );
  String pageLabel(int page, int totalPages) =>
      _t('Trang $page/$totalPages', 'Page $page/$totalPages');
  String get previousPage => _t('Trang trước', 'Previous page');
  String get nextPage => _t('Trang sau', 'Next page');

  // Categories screen
  String get categoriesSubtitleAdmin => _t(
    'Quản lý nhóm sản phẩm và xem số lượng sản phẩm đang hoạt động.',
    'Manage product groups and view active product counts.',
  );
  String get categoriesSubtitleStaff => _t(
    'Xem danh sách nhóm sản phẩm đang hoạt động.',
    'Browse active product categories.',
  );
  String get addCategory => _t('Thêm danh mục', 'Add category');
  String get addCategorySubtitle => _t(
    'Tạo nhóm sản phẩm mới trong kho.',
    'Create a new product category.',
  );
  String get addCategorySuccess =>
      _t('Đã thêm danh mục mới.', 'New category added.');
  String get loadingCategories =>
      _t('Đang tải danh mục...', 'Loading categories...');
  String get emptyCategoriesTitle => _t('Chưa có danh mục', 'No categories yet');
  String get emptyCategoriesAdmin => _t(
    'Tạo danh mục đầu tiên để nhóm các sản phẩm trong kho.',
    'Create your first category to organize products.',
  );
  String get emptyCategoriesStaff => _t(
    'Hiện chưa có danh mục nào trong hệ thống.',
    'There are no categories in the system yet.',
  );
  String categoryProductCount(String count) =>
      _t('$count sản phẩm đang hoạt động', '$count active products');
  String createdOn(String date) => _t('Tạo ngày $date', 'Created $date');
  String get categoryNameRequiredLabel => _t('Tên danh mục *', 'Category name *');
  String get categoryNameHint =>
      _t('Ví dụ: Đồ gia dụng', 'e.g. Home Appliances');
  String get createCategoryError => _t(
    'Không thể tạo danh mục. Vui lòng thử lại.',
    'Unable to create category. Please try again.',
  );

  // Image validation errors
  String imageValidationError(String code) {
    return switch (code) {
      'empty' => _t(
        'Tệp ảnh rỗng hoặc không hợp lệ.',
        'The image file is empty or invalid.',
      ),
      'too_large' => _t(
        'Ảnh vượt quá 5 MB. Vui lòng chọn ảnh nhỏ hơn.',
        'Image exceeds 5 MB. Please choose a smaller file.',
      ),
      _ => _t(
        'Chỉ hỗ trợ ảnh JPEG, PNG hoặc WebP.',
        'Only JPEG, PNG, or WebP images are supported.',
      ),
    };
  }

  /// Translates known default seed category names for English presentation
  /// without modifying database values. Custom categories keep their input name.
  String categoryDisplayName(String name) {
    if (!isEnglish) return name;
    return switch (name.trim()) {
      'Lưu trữ' => 'Storage',
      'Nội thất' => 'Furniture',
      'Phụ kiện' => 'Accessories',
      'Thiết bị điện tử' => 'Electronics',
      'Văn phòng phẩm' => 'Office Supplies',
      _ => name,
    };
  }

  /// Translates known default seed account names for English presentation.
  String userDisplayName(String fullName) {
    if (!isEnglish) return fullName;
    return switch (fullName.trim()) {
      'Quản trị viên kho' => 'Warehouse Admin',
      'Quản trị viên' => 'Administrator',
      'Nhân viên kho xưởng' => 'Warehouse Staff',
      'Nhân viên kho' => 'Warehouse Staff',
      _ => fullName,
    };
  }
}

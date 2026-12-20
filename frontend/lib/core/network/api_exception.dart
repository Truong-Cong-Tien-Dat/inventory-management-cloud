class ApiFieldError {
  const ApiFieldError({required this.field, required this.message});

  final String field;
  final String message;
}

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.details = const [],
  });

  final String code;
  final String message;
  final int? statusCode;
  final List<ApiFieldError> details;

  factory ApiException.fromResponse(
    int statusCode,
    Map<String, dynamic>? body,
  ) {
    final rawError = body?['error'];
    final error = rawError is Map
        ? Map<String, dynamic>.from(rawError)
        : const <String, dynamic>{};
    final rawDetails = error['details'];
    final details = rawDetails is List
        ? rawDetails
              .whereType<Map>()
              .map(
                (item) => ApiFieldError(
                  field: item['field']?.toString() ?? 'body',
                  message: item['message']?.toString() ?? '',
                ),
              )
              .toList()
        : const <ApiFieldError>[];

    return ApiException(
      code: error['code']?.toString() ?? 'HTTP_$statusCode',
      message: error['message']?.toString() ?? 'Yêu cầu không thành công.',
      statusCode: statusCode,
      details: details,
    );
  }

  factory ApiException.network() {
    return const ApiException(
      code: 'NETWORK_ERROR',
      message: 'Không thể kết nối đến máy chủ.',
    );
  }

  factory ApiException.timeout() {
    return const ApiException(
      code: 'TIMEOUT',
      message: 'Máy chủ phản hồi quá chậm.',
    );
  }

  factory ApiException.invalidResponse() {
    return const ApiException(
      code: 'INVALID_RESPONSE',
      message: 'Phản hồi từ máy chủ không hợp lệ.',
    );
  }

  String get userMessage => localizedMessage(isEnglish: false);

  String localizedMessage({bool isEnglish = false}) {
    if (isEnglish) return _englishMessage();
    return _vietnameseMessage();
  }

  String _vietnameseMessage() {
    return switch (code) {
      'NETWORK_ERROR' => 'Không thể kết nối đến máy chủ. Vui lòng kiểm tra kết nối mạng và thử lại.',
      'TIMEOUT' => 'Máy chủ phản hồi quá chậm. Vui lòng thử lại sau.',
      'INVALID_RESPONSE' =>
        'Dữ liệu máy chủ trả về không hợp lệ. Vui lòng thử lại.',
      'VALIDATION_ERROR' =>
        'Dữ liệu không hợp lệ. Vui lòng kiểm tra lại các trường đã nhập.',
      'CATEGORY_NOT_FOUND' => 'Danh mục không tồn tại hoặc đã bị xóa.',
      'FIELD_NOT_EDITABLE' => 'Không thể thay đổi tồn kho trực tiếp tại màn hình sản phẩm. Vui lòng dùng chức năng nhập/xuất kho.',
      'PRODUCT_NOT_FOUND' =>
        'Không tìm thấy sản phẩm hoặc sản phẩm đã ngừng hoạt động.',
      'ROUTE_NOT_FOUND' => 'Không tìm thấy chức năng trên máy chủ.',
      'DUPLICATE_SKU' => 'Mã SKU đã tồn tại. Vui lòng nhập mã khác.',
      'CATEGORY_EXISTS' => 'Tên danh mục đã tồn tại. Vui lòng nhập tên khác.',
      'INSUFFICIENT_STOCK' =>
        'Số lượng tồn kho không đủ để thực hiện giao dịch này.',
      'PRODUCT_INACTIVE' =>
        'Sản phẩm đã ngừng hoạt động nên không thể nhập/xuất kho.',
      'PAYLOAD_TOO_LARGE' =>
        'Dữ liệu gửi lên quá lớn. Vui lòng nhập nội dung ngắn hơn.',
      'CORS_ORIGIN_DENIED' =>
        'Nguồn truy cập hiện tại chưa được máy chủ cho phép.',
      'DB_UNAVAILABLE' =>
        'Cơ sở dữ liệu tạm thời không khả dụng. Vui lòng thử lại sau.',
      'IMAGE_REQUIRED' => 'Vui lòng chọn một tệp ảnh để tải lên.',
      'IMAGE_TOO_LARGE' =>
        'Ảnh vượt quá 5 MB. Vui lòng chọn ảnh nhỏ hơn.',
      'IMAGE_TYPE_NOT_ALLOWED' =>
        'Chỉ hỗ trợ ảnh JPEG, PNG hoặc WebP. Ảnh SVG không được phép.',
      'IMAGE_DIMENSIONS_EXCEEDED' =>
        'Kích thước ảnh quá lớn. Vui lòng chọn ảnh nhỏ hơn.',
      'IMAGE_NOT_FOUND' => 'Sản phẩm này chưa có ảnh để xóa.',
      'IMAGE_PROCESSING_FAILED' =>
        'Không thể xử lý ảnh lúc này. Vui lòng thử lại sau.',
      'IMAGE_UPLOAD_DISABLED' =>
        'Tính năng quản lý ảnh đang tắt. Ảnh chỉ có thể xem trước.',
      'IMAGE_NOT_CONFIGURED' =>
        'Máy chủ chưa cấu hình lưu trữ ảnh. Vui lòng liên hệ quản trị viên.',
      'IMAGE_UNAUTHORIZED' =>
        'Cần quyền quản trị để thay đổi ảnh sản phẩm.',
      'IMAGE_RATE_LIMITED' =>
        'Bạn thao tác quá nhanh. Vui lòng chờ một lát rồi thử lại.',
      'AUTH_REQUIRED' => 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
      'AUTH_NOT_CONFIGURED' =>
        'Máy chủ chưa cấu hình xác thực đăng nhập.',
      'AUTH_INVALID_CREDENTIALS' =>
        'Tên đăng nhập hoặc mật khẩu không đúng.',
      'FORBIDDEN' =>
        'Bạn không có quyền thực hiện chức năng này.',
      'ADMIN_INVALID_CREDENTIALS' => 'Mật khẩu quản trị không đúng.',
      'ADMIN_LOGIN_RATE_LIMITED' =>
        'Bạn thử đăng nhập quá nhiều lần. Vui lòng chờ một lát rồi thử lại.',
      'ADMIN_AUTH_NOT_CONFIGURED' =>
        'Máy chủ chưa cấu hình xác thực quản trị ảnh.',
      'IMAGE_CSRF_INVALID' =>
        'Phiên quản trị không hợp lệ hoặc đã hết hạn. Vui lòng đăng nhập lại.',
      'INTERNAL_ERROR' =>
        'Máy chủ gặp lỗi không mong muốn. Vui lòng thử lại sau.',
      _ =>
        message.isNotEmpty ? message : 'Đã xảy ra lỗi. Vui lòng thử lại sau.',
    };
  }

  String _englishMessage() {
    return switch (code) {
      'NETWORK_ERROR' =>
        'Unable to connect to the server. Please check your network and try again.',
      'TIMEOUT' => 'The server took too long to respond. Please try again later.',
      'INVALID_RESPONSE' =>
        'Received an invalid response from the server. Please try again.',
      'VALIDATION_ERROR' =>
        'Invalid input. Please review the highlighted fields.',
      'CATEGORY_NOT_FOUND' => 'The selected category does not exist or was deleted.',
      'FIELD_NOT_EDITABLE' =>
        'Stock cannot be edited directly here. Please use Stock In / Stock Out.',
      'PRODUCT_NOT_FOUND' => 'Product not found or is no longer active.',
      'ROUTE_NOT_FOUND' => 'The requested endpoint was not found on the server.',
      'DUPLICATE_SKU' => 'SKU already exists. Please use a different SKU.',
      'CATEGORY_EXISTS' =>
        'Category name already exists. Please choose another name.',
      'INSUFFICIENT_STOCK' =>
        'Insufficient stock available to complete this transaction.',
      'PRODUCT_INACTIVE' =>
        'This product is inactive and cannot be stocked in or out.',
      'PAYLOAD_TOO_LARGE' =>
        'The request payload is too large. Please shorten your input.',
      'CORS_ORIGIN_DENIED' => 'This origin is not allowed by the server.',
      'DB_UNAVAILABLE' =>
        'The database is temporarily unavailable. Please try again later.',
      'IMAGE_REQUIRED' => 'Please select an image file to upload.',
      'IMAGE_TOO_LARGE' => 'Image exceeds 5 MB. Please choose a smaller file.',
      'IMAGE_TYPE_NOT_ALLOWED' =>
        'Only JPEG, PNG, or WebP images are supported. SVG is not allowed.',
      'IMAGE_DIMENSIONS_EXCEEDED' =>
        'Image dimensions are too large. Please choose a smaller image.',
      'IMAGE_NOT_FOUND' => 'This product does not have an image to remove.',
      'IMAGE_PROCESSING_FAILED' =>
        'Unable to process the image right now. Please try again later.',
      'IMAGE_UPLOAD_DISABLED' =>
        'Image management is disabled. Images can only be previewed.',
      'IMAGE_NOT_CONFIGURED' =>
        'Image storage is not configured on the server. Please contact an administrator.',
      'IMAGE_UNAUTHORIZED' =>
        'Administrator privileges are required to modify product images.',
      'IMAGE_RATE_LIMITED' =>
        'Too many requests. Please wait a moment and try again.',
      'AUTH_REQUIRED' => 'Your session has expired. Please sign in again.',
      'AUTH_NOT_CONFIGURED' =>
        'Authentication is not configured on the server.',
      'AUTH_INVALID_CREDENTIALS' => 'Invalid username or password.',
      'FORBIDDEN' => 'You do not have permission to perform this action.',
      'ADMIN_INVALID_CREDENTIALS' => 'Invalid administrator password.',
      'ADMIN_LOGIN_RATE_LIMITED' =>
        'Too many login attempts. Please wait a moment and try again.',
      'ADMIN_AUTH_NOT_CONFIGURED' =>
        'Image admin authentication is not configured on the server.',
      'IMAGE_CSRF_INVALID' =>
        'Invalid or expired admin session. Please sign in again.',
      'INTERNAL_ERROR' =>
        'An unexpected server error occurred. Please try again later.',
      _ =>
        message.isNotEmpty
            ? message
            : 'An error occurred. Please try again later.',
    };
  }

  String? fieldError(String field, {bool isEnglish = false}) {
    for (final detail in details) {
      if (detail.field == field || detail.field.endsWith('.$field')) {
        return _localizedFieldMessage(field, isEnglish: isEnglish);
      }
    }
    return null;
  }

  String _localizedFieldMessage(String field, {bool isEnglish = false}) {
    if (isEnglish) {
      return switch (field) {
        'sku' => 'SKU is invalid or already exists.',
        'name' => 'Invalid product name.',
        'categoryId' => 'Invalid category.',
        'unitPrice' => 'Invalid unit price.',
        'reorderLevel' => 'Invalid reorder level.',
        'description' => 'Invalid description.',
        'quantity' => 'Invalid quantity.',
        'type' => 'Invalid transaction type.',
        'note' => 'Invalid note.',
        _ => 'Invalid value.',
      };
    }

    return switch (field) {
      'sku' => 'Mã SKU không hợp lệ hoặc đã tồn tại.',
      'name' => 'Tên sản phẩm không hợp lệ.',
      'categoryId' => 'Danh mục không hợp lệ.',
      'unitPrice' => 'Đơn giá không hợp lệ.',
      'reorderLevel' => 'Mức tồn kho tối thiểu không hợp lệ.',
      'description' => 'Mô tả không hợp lệ.',
      'quantity' => 'Số lượng không hợp lệ.',
      'type' => 'Loại giao dịch không hợp lệ.',
      'note' => 'Ghi chú không hợp lệ.',
      _ => 'Dữ liệu không hợp lệ.',
    };
  }
}

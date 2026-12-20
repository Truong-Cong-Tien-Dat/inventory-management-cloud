class AppValidators {
  AppValidators._();

  static String? requiredText(
    String? value, {
    required String label,
    int maxLength = 200,
    bool isEnglish = false,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return isEnglish
          ? '$label is required.'
          : '$label không được để trống.';
    }
    if (text.length > maxLength) {
      return isEnglish
          ? '$label must not exceed $maxLength characters.'
          : '$label không được vượt quá $maxLength ký tự.';
    }
    return null;
  }

  static String? sku(String? value, {bool isEnglish = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return isEnglish
          ? 'SKU is required.'
          : 'Mã SKU không được để trống.';
    }
    if (text.length > 50) {
      return isEnglish
          ? 'SKU must not exceed 50 characters.'
          : 'Mã SKU không được vượt quá 50 ký tự.';
    }
    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$').hasMatch(text)) {
      return isEnglish
          ? 'SKU may only contain letters, numbers, dots, underscores, and hyphens.'
          : 'Mã SKU chỉ gồm chữ, số, dấu chấm, gạch dưới và gạch ngang.';
    }
    return null;
  }

  static String? name(String? value, {bool isEnglish = false}) {
    return requiredText(
      value,
      label: isEnglish ? 'Product name' : 'Tên sản phẩm',
      maxLength: 200,
      isEnglish: isEnglish,
    );
  }

  static String? category(int? value, {bool isEnglish = false}) {
    if (value == null || value <= 0) {
      return isEnglish
          ? 'Please select a category.'
          : 'Vui lòng chọn danh mục.';
    }
    return null;
  }

  static String? description(String? value, {bool isEnglish = false}) {
    final text = value?.trim() ?? '';
    if (text.length > 2000) {
      return isEnglish
          ? 'Description must not exceed 2,000 characters.'
          : 'Mô tả không được vượt quá 2.000 ký tự.';
    }
    return null;
  }

  static String? unitPrice(String? value, {bool isEnglish = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return isEnglish
          ? 'Unit price is required.'
          : 'Đơn giá không được để trống.';
    }
    final parsed = int.tryParse(text);
    if (parsed == null) {
      return isEnglish
          ? 'Unit price must be a valid integer.'
          : 'Đơn giá phải là số nguyên hợp lệ.';
    }
    if (parsed < 0) {
      return isEnglish
          ? 'Unit price must be 0 or greater.'
          : 'Đơn giá phải lớn hơn hoặc bằng 0.';
    }
    if (parsed > 9999999999) {
      return isEnglish ? 'Unit price is too large.' : 'Đơn giá quá lớn.';
    }
    return null;
  }

  static String? reorderLevel(String? value, {bool isEnglish = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return isEnglish
          ? 'Reorder level is required.'
          : 'Mức tồn kho tối thiểu không được để trống.';
    }
    final parsed = int.tryParse(text);
    if (parsed == null) {
      return isEnglish
          ? 'Reorder level must be an integer.'
          : 'Mức tồn kho tối thiểu phải là số nguyên.';
    }
    if (parsed < 0) {
      return isEnglish
          ? 'Reorder level must be 0 or greater.'
          : 'Mức tồn kho tối thiểu phải lớn hơn hoặc bằng 0.';
    }
    if (parsed > 1000000) {
      return isEnglish
          ? 'Reorder level is too large.'
          : 'Mức tồn kho tối thiểu quá lớn.';
    }
    return null;
  }

  static String? quantity(String? value, {bool isEnglish = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return isEnglish
          ? 'Quantity is required.'
          : 'Số lượng không được để trống.';
    }
    final parsed = int.tryParse(text);
    if (parsed == null) {
      return isEnglish
          ? 'Quantity must be an integer.'
          : 'Số lượng phải là số nguyên.';
    }
    if (parsed < 1) {
      return isEnglish
          ? 'Quantity must be greater than 0.'
          : 'Số lượng phải lớn hơn 0.';
    }
    if (parsed > 1000000) {
      return isEnglish ? 'Quantity is too large.' : 'Số lượng quá lớn.';
    }
    return null;
  }

  static String? note(String? value, {bool isEnglish = false}) {
    final text = value?.trim() ?? '';
    if (text.length > 500) {
      return isEnglish
          ? 'Note must not exceed 500 characters.'
          : 'Ghi chú không được vượt quá 500 ký tự.';
    }
    return null;
  }

  static String? categoryName(String? value, {bool isEnglish = false}) {
    return requiredText(
      value,
      label: isEnglish ? 'Category name' : 'Tên danh mục',
      maxLength: 100,
      isEnglish: isEnglish,
    );
  }
}

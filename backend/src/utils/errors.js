export class AppError extends Error {
  constructor(statusCode, code, message, details) {
    super(message);
    this.name = 'AppError';
    this.statusCode = statusCode;
    this.code = code;
    if (details !== undefined) this.details = details;
    if (Error.captureStackTrace) {
      Error.captureStackTrace(this, this.constructor);
    }
  }
}

export function validationError(details, message = 'Request validation failed') {
  return new AppError(400, 'VALIDATION_ERROR', message, details);
}

export function routeNotFound(method, path) {
  return new AppError(404, 'ROUTE_NOT_FOUND', `Route ${method} ${path} was not found`);
}

export function productNotFound() {
  return new AppError(404, 'PRODUCT_NOT_FOUND', 'Product was not found');
}

export function categoryNotFound() {
  return new AppError(400, 'CATEGORY_NOT_FOUND', 'Category was not found');
}

export function duplicateSku() {
  return new AppError(409, 'DUPLICATE_SKU', 'SKU already exists');
}

export function categoryExists() {
  return new AppError(409, 'CATEGORY_EXISTS', 'Category name already exists');
}

export function insufficientStock(available, requested) {
  return new AppError(
    409,
    'INSUFFICIENT_STOCK',
    'Insufficient stock for this transaction',
    [
      {
        field: 'quantity',
        message: `Requested ${requested}, but only ${available} unit(s) are available`,
      },
    ],
  );
}

export function productInactive() {
  return new AppError(
    409,
    'PRODUCT_INACTIVE',
    'Inventory transactions are not allowed for inactive products',
  );
}

export function fieldNotEditable(fields) {
  return new AppError(
    400,
    'FIELD_NOT_EDITABLE',
    `Fields cannot be modified through this endpoint: ${fields.join(', ')}`,
    fields.map((field) => ({
      field,
      message:
        field === 'quantity'
          ? 'Use POST /api/inventory/transactions to change stock'
          : 'Use DELETE /api/products/:id to soft-delete a product',
    })),
  );
}

export function payloadTooLarge() {
  return new AppError(413, 'PAYLOAD_TOO_LARGE', 'Request body is too large');
}

export function dbUnavailable() {
  return new AppError(503, 'DB_UNAVAILABLE', 'Database is unavailable');
}

export function internalError() {
  return new AppError(500, 'INTERNAL_ERROR', 'An unexpected error occurred');
}

// --- Phase 7: product image errors ---

export function imageRequired() {
  return new AppError(400, 'IMAGE_REQUIRED', 'An image file is required', [
    { field: 'image', message: 'Attach a multipart file in the "image" field' },
  ]);
}

export function imageTooLarge(maxBytes) {
  const megabytes = Math.round((maxBytes / (1024 * 1024)) * 10) / 10;
  return new AppError(
    413,
    'IMAGE_TOO_LARGE',
    `Image exceeds the maximum allowed size of ${megabytes} MB`,
    [{ field: 'image', message: `Maximum size is ${megabytes} MB` }],
  );
}

export function imageTypeNotAllowed() {
  return new AppError(
    415,
    'IMAGE_TYPE_NOT_ALLOWED',
    'Only JPEG, PNG, or WebP images are allowed',
  );
}

export function imageDimensionsExceeded(maxPixels) {
  return new AppError(
    415,
    'IMAGE_DIMENSIONS_EXCEEDED',
    `Image dimensions exceed the maximum of ${maxPixels}x${maxPixels} pixels`,
  );
}

export function imageProcessingFailed() {
  return new AppError(
    502,
    'IMAGE_PROCESSING_FAILED',
    'Image storage service failed to process the upload',
  );
}

export function imageNotFound() {
  return new AppError(404, 'IMAGE_NOT_FOUND', 'Product does not have an image');
}

export function imageUploadDisabled() {
  return new AppError(
    503,
    'IMAGE_UPLOAD_DISABLED',
    'Image management is disabled on this server',
  );
}

export function imageUnauthorized() {
  return new AppError(
    403,
    'IMAGE_UNAUTHORIZED',
    'A valid X-Admin-Key header is required for image management',
  );
}

export function imageRateLimited(limitPerMinute) {
  return new AppError(
    429,
    'IMAGE_RATE_LIMITED',
    `Too many image requests. Limit is ${limitPerMinute} per minute`,
  );
}

export function imageNotConfigured() {
  return new AppError(
    503,
    'IMAGE_NOT_CONFIGURED',
    'Image storage is not configured on this server',
  );
}

export function adminAuthNotConfigured() {
  return new AppError(
    503,
    'ADMIN_AUTH_NOT_CONFIGURED',
    'Admin authentication is not configured on this server',
  );
}

export function adminInvalidCredentials() {
  return new AppError(
    401,
    'ADMIN_INVALID_CREDENTIALS',
    'Invalid admin password',
  );
}

export function adminLoginRateLimited(limitPerMinute) {
  return new AppError(
    429,
    'ADMIN_LOGIN_RATE_LIMITED',
    `Too many login attempts. Limit is ${limitPerMinute} per minute`,
  );
}

export function csrfInvalid() {
  return new AppError(
    403,
    'IMAGE_CSRF_INVALID',
    'Missing or invalid CSRF token',
  );
}

export function authRequired() {
  return new AppError(401, 'AUTH_REQUIRED', 'Authentication is required');
}

export function authNotConfigured() {
  return new AppError(
    503,
    'AUTH_NOT_CONFIGURED',
    'Authentication is not configured on this server',
  );
}

export function invalidCredentials() {
  return new AppError(
    401,
    'AUTH_INVALID_CREDENTIALS',
    'Invalid username or password',
  );
}

export function forbidden(
  message = 'You do not have permission to perform this action',
) {
  return new AppError(403, 'FORBIDDEN', message);
}

/// Result of `GET /api/health` and `GET /api/capabilities`.
///
/// `imageUploadEnabled` mirrors whether the current client session is allowed
/// to mutate product images right now. It is always false when unreachable or
/// unauthenticated in production, and never carries backend secrets.
class HealthStatus {
  const HealthStatus({
    required this.online,
    this.imageUploadEnabled = false,
    this.imageUploadAvailable = false,
    this.authRequired = false,
    this.authenticated = false,
    this.csrfToken,
  });

  final bool online;
  final bool imageUploadEnabled;
  final bool imageUploadAvailable;
  final bool authRequired;
  final bool authenticated;
  final String? csrfToken;
}

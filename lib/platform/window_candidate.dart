/// A platform window that can be shown in the selector or focused.
///
/// The identifier is intentionally opaque to the shared UI. Platform-specific
/// implementations know how to interpret it.
final class WindowCandidate {
  const WindowCandidate({required this.id});

  final Object id;
}

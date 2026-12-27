/// Offline, a Firestore write is saved on the device at once, but its Future
/// completes only when the server answers. So we wait briefly: quick errors
/// (for example, denied by rules) are reported, and offline use does not freeze.
Future<void> finishWrite(Future<void> write) =>
    write.timeout(const Duration(seconds: 3), onTimeout: () {});

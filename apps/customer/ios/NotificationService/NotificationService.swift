import UserNotifications

/// Adds the campaign image to an iOS push before it is shown (rich push).
///
/// The admin campaign sender puts the image in `fcm_options.image` (with `mutable-content: 1`) and also in the data
/// field `imageUrl`. This extension downloads it and attaches it. It has no Firebase dependency on purpose: the app gets
/// Firebase through Swift Package Manager, and a second copy in the extension is not needed for this.
///
/// Not yet in the Xcode project: the owner adds the target first (docs/deep-links.md → Rich push), then this file
/// replaces the template's NotificationService.swift.
final class NotificationService: UNNotificationServiceExtension {
  private var contentHandler: ((UNNotificationContent) -> Void)?
  private var bestAttemptContent: UNMutableNotificationContent?
  private var task: URLSessionDownloadTask?

  override func didReceive(
    _ request: UNNotificationRequest,
    withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
  ) {
    self.contentHandler = contentHandler
    let content = request.content.mutableCopy() as? UNMutableNotificationContent
    bestAttemptContent = content

    guard let content, let url = Self.imageURL(in: content.userInfo) else {
      contentHandler(request.content)
      return
    }

    task = URLSession.shared.downloadTask(with: url) { [weak self] location, response, _ in
      guard let self else { return }
      if let location, let attachment = Self.attachment(from: location, url: url, mimeType: response?.mimeType) {
        content.attachments = [attachment]
      }
      self.finish()
    }
    task?.resume()
  }

  /// Called just before iOS gives up on the extension (about 30 seconds): show the text without the image.
  override func serviceExtensionTimeWillExpire() {
    task?.cancel()
    finish()
  }

  private func finish() {
    guard let handler = contentHandler, let content = bestAttemptContent else { return }
    contentHandler = nil
    handler(content)
  }

  /// `fcm_options.image` first, then the data field `imageUrl`. Only https images are loaded.
  static func imageURL(in userInfo: [AnyHashable: Any]) -> URL? {
    let fcmImage = (userInfo["fcm_options"] as? [String: Any])?["image"] as? String
    let dataImage = userInfo["imageUrl"] as? String
    guard let raw = fcmImage ?? dataImage, let url = URL(string: raw), url.scheme == "https" else { return nil }
    return url
  }

  /// iOS picks the attachment type from the file extension, so the downloaded file is renamed to one it knows.
  static func attachment(from location: URL, url: URL, mimeType: String?) -> UNNotificationAttachment? {
    let ext: String
    switch mimeType {
    case "image/png": ext = "png"
    case "image/gif": ext = "gif"
    case "image/webp": ext = "webp"
    case "image/jpeg", "image/jpg": ext = "jpg"
    default: ext = url.pathExtension.isEmpty ? "jpg" : url.pathExtension.lowercased()
    }
    let file = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString)
      .appendingPathExtension(ext)
    do {
      try FileManager.default.moveItem(at: location, to: file)
      return try UNNotificationAttachment(identifier: "image", url: file, options: nil)
    } catch {
      return nil
    }
  }
}

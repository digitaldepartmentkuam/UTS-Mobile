
import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  private var profilePrivacy = false
  private var previewCover: UIView?
  private var waitingForSafeFrame = false

  override init() {
    super.init()

    let notifications = NotificationCenter.default

    for name in [
      UIScene.willDeactivateNotification,
      UIScene.didEnterBackgroundNotification
    ] {
      notifications.addObserver(
        self,
        selector: #selector(sceneLeavesForeground(_:)),
        name: name,
        object: nil
      )
    }

    notifications.addObserver(
      self,
      selector: #selector(sceneBecameActive(_:)),
      name: UIScene.didActivateNotification,
      object: nil
    )

    notifications.addObserver(
      self,
      selector: #selector(screenCaptureChanged(_:)),
      name: UIScreen.capturedDidChangeNotification,
      object: nil
    )
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }

  private var isScreenCaptured: Bool {
    window?.windowScene?.screen.isCaptured ?? false
  }

  private var isForegroundActive: Bool {
    window?.windowScene?.activationState == .foregroundActive
  }

  func setProfilePrivacy(_ enabled: Bool) {
    profilePrivacy = enabled

    if !enabled {
      waitingForSafeFrame = false
    }

    updatePrivacyCover()
  }

  func profilePrivacyFrameReady() {
    if isForegroundActive {
      waitingForSafeFrame = false
    }

    updatePrivacyCover()
  }

  @objc private func sceneLeavesForeground(
    _ notification: Notification
  ) {
    guard let scene = notification.object as? UIWindowScene,
          scene === window?.windowScene,
          profilePrivacy else { return }

    waitingForSafeFrame = true
    coverProfile()
  }

  @objc private func sceneBecameActive(
    _ notification: Notification
  ) {
    guard let scene = notification.object as? UIWindowScene,
          scene === window?.windowScene else { return }

    updatePrivacyCover()
  }

  @objc private func screenCaptureChanged(
    _ notification: Notification
  ) {
    updatePrivacyCover()
  }

  private func updatePrivacyCover() {
    guard profilePrivacy else {
      uncoverProfile()
      return
    }

    if !isForegroundActive ||
       isScreenCaptured ||
       waitingForSafeFrame {
      coverProfile()
    } else {
      uncoverProfile()
    }
  }

  private func coverProfile() {
    guard let window, previewCover == nil else { return }

    let cover = UIView(frame: window.bounds)
    cover.backgroundColor = .black
    cover.autoresizingMask = [
      .flexibleWidth,
      .flexibleHeight
    ]
    cover.accessibilityElementsHidden = true

    UIView.performWithoutAnimation {
      window.addSubview(cover)
    }

    previewCover = cover
  }

  private func uncoverProfile() {
    previewCover?.removeFromSuperview()
    previewCover = nil
  }
}

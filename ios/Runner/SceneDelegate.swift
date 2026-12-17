import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  private var profilePrivacy = false
  private var previewCover: UIView?

  override init() {
    super.init()
    let notifications = NotificationCenter.default
    for name in [UIScene.willDeactivateNotification, UIScene.didEnterBackgroundNotification] {
      notifications.addObserver(self, selector: #selector(sceneLeavesForeground(_:)), name: name, object: nil)
    }
    notifications.addObserver(self, selector: #selector(sceneBecameActive(_:)), name: UIScene.didActivateNotification, object: nil)
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }

  func setProfilePrivacy(_ enabled: Bool) {
    profilePrivacy = enabled
    if window?.windowScene?.activationState == .foregroundActive {
      if !enabled { uncoverProfile() }
    } else if enabled {
      coverProfile()
    }
  }

  func profilePrivacyFrameReady() {
    if window?.windowScene?.activationState == .foregroundActive {
      uncoverProfile()
    }
  }

  @objc private func sceneLeavesForeground(_ notification: Notification) {
    guard let scene = notification.object as? UIWindowScene,
          scene === window?.windowScene,
          profilePrivacy else { return }
    coverProfile()
  }

  @objc private func sceneBecameActive(_ notification: Notification) {
    guard let scene = notification.object as? UIWindowScene,
          scene === window?.windowScene,
          !profilePrivacy else { return }
    uncoverProfile()
  }

  private func coverProfile() {
    guard let window, previewCover == nil else { return }
    let cover = UIView(frame: window.bounds)
    cover.backgroundColor = .black
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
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

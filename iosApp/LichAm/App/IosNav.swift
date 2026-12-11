import SwiftUI
import UIKit

// Điều hướng theo thói quen iPhone: vuốt mép trái để quay lại ở mọi màn (cả màn tự vẽ đầu trang, ẩn thanh điều hướng),
// một kiểu nút quay lại (mũi tên "‹" màu chủ đạo, không chữ), trang con bên trong một màn (Lá số, Đặt tên) trượt sang như màn đẩy vào.

/// Màn đang có trang con bên trong (Lá số, Đặt tên): vuốt mép trái lùi trang con, không đóng cả màn.
enum NavSwipe { static var blocked = false }

/// SwiftUI ẩn thanh điều hướng thì iOS tắt luôn cử chỉ vuốt mép trái; gắn lại bộ nhận cử chỉ cho mọi ngăn điều hướng.
extension UINavigationController: UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard g === interactivePopGestureRecognizer else { return true }
        return viewControllers.count > 1 && !NavSwipe.blocked
    }
}

enum IosNav {
    /// Thanh điều hướng hệ thống: nút quay lại chỉ còn mũi tên, giống nút ở các màn tự vẽ đầu trang.
    static func install() {
        let a = UINavigationBarAppearance()
        a.configureWithDefaultBackground()
        let back = UIBarButtonItemAppearance(style: .plain)
        for s in [back.normal, back.highlighted, back.focused, back.disabled] { s.titleTextAttributes = [.foregroundColor: UIColor.clear] }
        a.backButtonAppearance = back
        UINavigationBar.appearance().standardAppearance = a
    }
}

/// Trang con bên trong một màn: [depth] số trang đang chồng, [back] lùi một trang.
/// Khi có trang con, cử chỉ vuốt mép trái của hệ thống nhường cho việc lùi trang con.
private struct InnerStackNav: ViewModifier {
    let depth: Int
    let back: () -> Void
    func body(content: Content) -> some View {
        content
            .simultaneousGesture(DragGesture(minimumDistance: 16, coordinateSpace: .global).onEnded { v in
                guard depth > 1, v.startLocation.x < 28, v.translation.width > 70, abs(v.translation.height) < abs(v.translation.width) else { return }
                back()
            })
            .onAppear { NavSwipe.blocked = depth > 1 }
            .onChange(of: depth) { NavSwipe.blocked = $0 > 1 }
            .onDisappear { NavSwipe.blocked = false }
    }
}

extension View {
    func innerStackNav(depth: Int, back: @escaping () -> Void) -> some View { modifier(InnerStackNav(depth: depth, back: back)) }

    /// Trang con trượt vào từ phải khi đi tới, từ trái khi lùi ([forward]); [key] đổi là trang mới.
    func slidePage(_ key: String, forward: Bool) -> some View {
        id(key).transition(.asymmetric(insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
                                       removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)))
    }
}

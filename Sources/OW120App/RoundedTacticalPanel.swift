import SwiftUI

/// Soft corners and a slight forward rake, rather than a circular timeline badge.
struct RoundedTacticalPanel: Shape {
    func path(in rect: CGRect) -> Path {
        let rake = min(7, rect.width * 0.07)
        let body = CGRect(x: rect.minX, y: rect.minY, width: max(0, rect.width - rake), height: rect.height)
        let radius = min(14, rect.height * 0.25)
        return RoundedRectangle(cornerRadius: radius).path(in: body).applying(
            CGAffineTransform(a: 1, b: 0, c: -rake / max(1, rect.height), d: 1,
                              tx: rake + rect.minY * rake / max(1, rect.height), ty: 0))
    }
}

import SwiftUI
import UIKit

/// 開場全螢幕覆蓋：圓形 Logo + 向量漸層擴張。不依賴 GeometryReader，避免首幀 0 尺寸導致動畫不播放。
struct LaunchSplashView: View {
    var onFinished: () -> Void

    private let logoBase: CGFloat = 160

    @State private var logoScale: CGFloat = 0.42
    @State private var logoZoomCap: CGFloat = 2.4
    @State private var logoOpacity: Double = 1
    @State private var portalProgress: CGFloat = 0
    @State private var containerOpacity: Double = 1
    @State private var didRunSplashTask = false

    private var maxScreenSide: CGFloat {
        let b = UIScreen.main.bounds
        return max(b.width, b.height, 1)
    }

    var body: some View {
        let maxSide = maxScreenSide
        let portalDiameter = maxSide * 2.4

        ZStack {
            GFTheme.background
                .ignoresSafeArea()

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            GFTheme.sageGreen.opacity(0.45),
                            GFTheme.forestGreen.opacity(0.2),
                            GFTheme.background,
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: maxSide * 0.95,
                    )
                )
                .frame(width: portalDiameter, height: portalDiameter)
                .scaleEffect(max(0.001, portalProgress))
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Image("LaunchLogo")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: logoBase, height: logoBase)
                .clipShape(Circle())
                .shadow(color: Color.black.opacity(0.08), radius: 12, y: 4)
                .scaleEffect(logoScale)
                .opacity(logoOpacity)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(GFTheme.background)
        .clipped()
        .opacity(containerOpacity)
        .allowsHitTesting(containerOpacity > 0.5)
        .task {
            guard !didRunSplashTask else { return }
            didRunSplashTask = true
            let side = maxScreenSide
            logoZoomCap = min(2.6, max(2.0, (side / logoBase) * 0.52))
            // 等 TabView / 視窗完成第一階段佈局後再跑動畫，否則 withAnimation 常被吃掉
            try? await Task.sleep(nanoseconds: 250_000_000)
            await runSplashSequence()
        }
    }

    @MainActor
    private func runSplashSequence() async {
        let reduceMotion = UIAccessibility.isReduceMotionEnabled

        if reduceMotion {
            logoScale = 1.0
            portalProgress = 1.0
            try? await Task.sleep(nanoseconds: 400_000_000)
            withAnimation(.easeOut(duration: 0.35)) {
                logoOpacity = 0
                containerOpacity = 0
            }
            try? await Task.sleep(nanoseconds: 400_000_000)
            onFinished()
            return
        }

        withAnimation(.spring(response: 0.48, dampingFraction: 0.82, blendDuration: 0)) {
            logoScale = 1.0
        }
        try? await Task.sleep(nanoseconds: 400_000_000)

        await MainActor.run {
            withAnimation(.easeIn(duration: 0.88)) {
                logoScale = logoZoomCap
                portalProgress = 1.0
            }
        }
        try? await Task.sleep(nanoseconds: 550_000_000)

        await MainActor.run {
            withAnimation(.easeOut(duration: 0.25)) {
                logoOpacity = 0
            }
        }
        try? await Task.sleep(nanoseconds: 330_000_000)

        await MainActor.run {
            withAnimation(.easeOut(duration: 0.28)) {
                containerOpacity = 0
            }
        }
        try? await Task.sleep(nanoseconds: 320_000_000)
        onFinished()
    }
}

#Preview {
    LaunchSplashView(onFinished: {})
}

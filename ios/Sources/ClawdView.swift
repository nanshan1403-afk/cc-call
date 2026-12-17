import SwiftUI

/// 1217 她定的：官方 Clawd 的样子（照 Claude Code 启动画面那只描的，18 格宽），不戴帽子，不拿电话。
/// still：不动（列表里用）；idle：眨眼；ring：来电，一蹦一蹦两只钳子使劲挥；talk：通话中左右晃、钳子轮流抬、冒音符和小心心。
/// bump 每加一次就跳一下、冒一颗心（她戳它的时候）。
enum ClawdMode { case still, idle, ring, talk }

struct ClawdView: View {
    var size: CGFloat = 120
    var mode: ClawdMode = .idle
    var bump: Int = 0
    var blinkEvery: Double = 3.2      // 启动画面传小一点，进来就眨

    @State private var born = Date()
    @State private var bumpAt: Date?

    var body: some View {
        Group {
            if mode == .still {
                ClawdCanvas(blink: 1, armL: 0, armR: 0)
                    .frame(width: size, height: size)
            } else {
                TimelineView(.animation) { ctx in
                    drawn(at: ctx.date)
                }
            }
        }
        .frame(width: size, height: size)
        .onChange(of: bump) { _ in bumpAt = Date() }
    }

    private func drawn(at now: Date) -> some View {
        let t = now.timeIntervalSince(born)
        // 眨眼：每 blinkEvery 秒合一下，合 0.12 秒
        let b = t.truncatingRemainder(dividingBy: blinkEvery)
        let blink: CGFloat = (b > blinkEvery * 0.45 && b < blinkEvery * 0.45 + 0.12) ? 0.15 : 1
        // 钳子
        var armL: CGFloat = 0, armR: CGFloat = 0
        var hop: CGFloat = 0, tilt: Double = 0, slide: CGFloat = 0
        switch mode {
        case .ring:
            let up = Int(t / 0.16) % 2 == 0
            armL = up ? 1 : 0; armR = up ? 0 : 1
            hop = abs(sin(t * .pi / 0.5)) * size * 0.07
        case .talk:
            let up = Int(t / 0.65) % 2 == 0
            armL = up ? 1 : 0; armR = up ? 0 : 1
            let s = sin(t * 2 * .pi / 2.6)
            tilt = 4 * s
            slide = CGFloat(s) * size * 0.025
        default:
            break
        }
        // 被戳：0.4 秒跳一下，0.9 秒一颗心往上飘
        var poke: CGFloat = 0
        var heart: Double = -1
        if let at = bumpAt {
            let e = now.timeIntervalSince(at)
            if e < 0.4 { poke = CGFloat(sin(e / 0.4 * .pi)) * size * 0.12 }
            if e < 0.9 { heart = e / 0.9 }
        }
        return ZStack {
            ClawdCanvas(blink: blink, armL: armL, armR: armR)
                .frame(width: size, height: size)
                .rotationEffect(.degrees(tilt), anchor: UnitPoint(x: 0.5, y: 0.8))
                .offset(x: slide, y: -hop - poke)
            if mode == .talk {
                notes(t)
            }
            if heart >= 0 {
                Text("♥")
                    .font(.system(size: size * 0.2))
                    .foregroundStyle(Color.ccCrab)
                    .opacity(1 - heart)
                    .offset(y: -size * 0.3 - CGFloat(heart) * size * 0.3)
            }
        }
    }

    private func noteMark(_ s: String, x: CGFloat, p: Double) -> some View {
        let op = p < 0.2 ? p / 0.2 : 1 - (p - 0.2) / 0.8
        return Text(s)
            .font(.system(size: size * (s == "♥" ? 0.12 : 0.15)))
            .foregroundStyle(Color.ccCrab)
            .opacity(op)
            .offset(x: size * x, y: -size * 0.05 - CGFloat(p) * size * 0.3)
    }

    /// 通话中身边冒的音符和小心心，三个错开一秒
    private func notes(_ t: Double) -> some View {
        let marks: [(String, CGFloat, Double)] = [("♪", 0.42, 0), ("♥", -0.42, 1), ("♪", 0.3, 2)]
        return ZStack {
            ForEach(0..<marks.count, id: \.self) { i in
                noteMark(marks[i].0, x: marks[i].1, p: (t + marks[i].2).truncatingRemainder(dividingBy: 3) / 3)
            }
        }
    }
}

/// 像素本体。坐标是 18×18 的格子：身子 x3..15 y4..12，钳子 y8..10，四条腿 y12..14，眼睛 x5 / x12。
struct ClawdCanvas: View {
    var blink: CGFloat      // 1 睁眼，0.15 闭眼
    var armL: CGFloat       // 0 平着，1 抬起来
    var armR: CGFloat

    var body: some View {
        Canvas { gc, sz in
            let u = sz.width / 18
            func px(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: Color) {
                gc.fill(Path(CGRect(x: x * u, y: y * u, width: w * u, height: h * u)), with: .color(c))
            }
            let o = Color.ccCrab
            px(3, 4, 12, 8, o)                       // 身子
            px(1, 8 - armL * 2.2, 2, 2, o)           // 左钳
            px(15, 8 - armR * 2.2, 2, 2, o)          // 右钳
            for x in [4, 6, 11, 13] as [CGFloat] { px(x, 12, 1, 2, o) }   // 腿
            let eh = 2 * blink
            let ey = 6 + (2 - eh) / 2
            px(5, ey, 1, eh, Color(red: 0.12, green: 0.08, blue: 0.06))
            px(12, ey, 1, eh, Color(red: 0.12, green: 0.08, blue: 0.06))
        }
    }
}

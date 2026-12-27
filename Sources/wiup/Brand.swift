import SwiftUI
import WiupCore

struct LiveMark: View {
  @Environment(\.colorScheme) private var theme
  @ObservedObject var motion: IndicatorMotion
  var inset: CGFloat = 5
  var body: some View {
    Image(
      nsImage: WiupSymbol.image(
        motion.state, y: motion.y, ink: theme == .dark ? .white : .black, size: 80)
    )
    .resizable().scaledToFit().padding(inset)
    .accessibilityHidden(true)
  }
}

/// The lowercase wordmark follows the geometry of the supplied drawing.
struct Wordmark: View {
  var body: some View {
    Canvas { ctx, size in
      ctx.scaleBy(x: size.width / 856, y: size.height / 380)
      var path = Path()
      let w: [(Double, Double)] = [
        (0, 95), (55, 95), (96, 217), (138, 95), (177, 95), (219, 217), (260, 95), (315, 95),
        (240, 296), (201, 296), (157.5, 178), (114, 296), (75, 296),
      ]
      path.move(to: .init(x: 0, y: 95))
      for (x, y) in w.dropFirst() { path.addLine(to: CGPoint(x: x, y: y)) }
      path.closeSubpath()
      path.addEllipse(in: CGRect(x: 332.5, y: 0, width: 62, height: 62))
      path.addRect(CGRect(x: 336, y: 95, width: 55, height: 201))
      path.move(to: CGPoint(x: 428, y: 95))
      path.addLine(to: CGPoint(x: 483, y: 95))
      path.addLine(to: CGPoint(x: 483, y: 208))
      path.addCurve(
        to: CGPoint(x: 555, y: 208), control1: CGPoint(x: 483, y: 263),
        control2: CGPoint(x: 555, y: 263))
      path.addLine(to: CGPoint(x: 555, y: 95))
      path.addLine(to: CGPoint(x: 610, y: 95))
      path.addLine(to: CGPoint(x: 610, y: 208))
      path.addCurve(
        to: CGPoint(x: 428, y: 208), control1: CGPoint(x: 610, y: 331),
        control2: CGPoint(x: 428, y: 331))
      path.closeSubpath()
      path.addRect(CGRect(x: 647, y: 95, width: 55, height: 285))
      ctx.fill(path, with: .color(.primary))
      var bowl = Path(ellipseIn: CGRect(x: 662, y: 91, width: 194, height: 209))
      bowl.addEllipse(in: CGRect(x: 698, y: 141, width: 102, height: 109))
      ctx.fill(bowl, with: .color(.primary), style: FillStyle(eoFill: true))
    }.accessibilityLabel("wiup")
  }
}

/// This view owns only a motion clock. It cannot access the network adapter.
struct MotionDemo: View {
  @StateObject private var demo = IndicatorMotion()
  @State private var playing = false

  var body: some View {
    HStack(spacing: 10) {
      LiveMark(motion: demo).frame(width: 40, height: 40)
      VStack(alignment: .leading, spacing: 3) {
        Text("떠오르는 점").font(.headline)
        Text(playing ? "예시 · " + demo.state.rawValue : "나빠지면 내려가고, 좋아지면 떠올라요.")
          .font(.caption).foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
      Button(playing ? "중지" : "재생") { playing.toggle() }
        .buttonStyle(.bordered)
        .accessibilityLabel(playing ? "미리보기 중지" : "상태 변화 미리보기")
    }
    .task(id: playing) {
      guard playing else {
        demo.update(.normal, animated: false)
        return
      }
      do {
        demo.update(.degraded)
        try await Task.sleep(for: .seconds(1.2))
        demo.update(.repairing)
        try await Task.sleep(for: .seconds(2.9))
        demo.update(.normal)
        try await Task.sleep(for: .seconds(1.2))
        playing = false
      } catch { return }
    }
    .onDisappear { demo.update(.inactive, animated: false) }
  }
}

/// The dot reports overall health. The arcs show only the Wi-Fi radio reading.
/// Pressing the mark explains the arcs, which often differ from the macOS icon.
struct SignalMark: View {
  let motion: IndicatorMotion
  let level: Int
  let glow: Bool
  let reading: String
  @State private var info = false
  @Environment(\.accessibilityReduceMotion) private var reduced
  var body: some View {
    Button {
      info.toggle()
    } label: {
      ZStack {
        LiveMark(motion: motion).frame(width: 81, height: 81).offset(y: 28)
        SignalArcs(level: Double(level), glow: glow)
      }
      .frame(width: 130, height: 138)
      .animation(reduced ? nil : .easeOut(duration: 0.18), value: level)
      .overlay(alignment: .bottomTrailing) {
        Image(systemName: "info.circle").font(.system(size: 14)).foregroundStyle(Color.radio)
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .help("신호 칸 기준 보기")
    .popover(isPresented: $info) { SignalDetails(reading: reading) }
    .accessibilityLabel("무선 신호")
    .accessibilityValue(reading)
    .accessibilityHint("신호 칸 기준 보기")
  }
}

struct SignalDetails: View {
  let reading: String

  private func row(_ arcs: Int, _ range: String) -> some View {
    HStack {
      Text("\(arcs)칸").foregroundStyle(.secondary)
      Spacer()
      Text(range).monospacedDigit().fontWeight(.medium)
    }.accessibilityElement(children: .combine)
  }
  var body: some View {
    let three = "−\(abs(Monitor.threeArcs)) dBm"
    let two = "−\(abs(Monitor.twoArcs)) dBm"
    VStack(alignment: .leading, spacing: 8) {
      Text("신호 세기").font(.title3.bold()).accessibilityAddTraits(.isHeader)
      Text(reading).font(.headline).monospacedDigit()
      Text("맥의 Wi-Fi 아이콘과 칸 기준이 달라요. 맥에서 꽉 차 보여도 여기서는 비어 있을 수 있어요.")
      Divider().padding(.vertical, 8)
      row(3, three + " 이상")
      row(2, two + " 이상 " + three + " 미만")
      row(1, two + " 미만")
      Text("0에 가까울수록 신호가 강해요.").font(.callout).foregroundStyle(.secondary)
    }
    .fixedSize(horizontal: false, vertical: true)
    .frame(width: 288, alignment: .leading).padding(16)
  }
}

/// All arcs share one canvas. As separate shape layers, a single arc could appear upside down.
private struct SignalArcs: View, Animatable {
  var level: Double
  let glow: Bool
  @Environment(\.colorSchemeContrast) private var contrast
  // Room for the glow, which a canvas would otherwise clip at its edge.
  private static let bleed: CGFloat = 40

  var animatableData: Double {
    get { level }
    set { level = newValue }
  }

  var body: some View {
    Canvas { ctx, size in
      let center = CGPoint(x: size.width / 2, y: size.height / 2)
      for i in 1...3 {
        let radius = CGFloat(7 + i * 18)
        let lit = min(1, max(0, level - Double(i - 1)))
        var arc = Path()
        arc.addArc(
          center: center, radius: radius, startAngle: .degrees(225), endAngle: .degrees(315),
          clockwise: false)
        let style = StrokeStyle(lineWidth: 7, lineCap: .round)
        if lit < 1 {
          let rest = Color.primary.opacity(contrast == .increased ? 0.30 : 0.17)
          var unlit = ctx
          unlit.opacity = 1 - lit
          unlit.stroke(arc, with: .color(rest), style: style)
        }
        guard lit > 0 else { continue }
        var bright = ctx
        bright.opacity = lit
        guard glow else {
          bright.stroke(arc, with: .color(.radio), style: style)
          continue
        }
        bright.addFilter(.shadow(color: .signalBlue.opacity(0.48), radius: 12))
        bright.addFilter(.shadow(color: .signalBlue.opacity(0.85), radius: 4))
        bright.stroke(
          arc,
          with: .linearGradient(
            Gradient(colors: [.signalBlue, .signalCore, .signalBlue]),
            startPoint: CGPoint(x: center.x - radius, y: center.y),
            endPoint: CGPoint(x: center.x + radius, y: center.y)),
          style: style)
      }
    }
    .padding(-Self.bleed)
    .allowsHitTesting(false)
  }
}

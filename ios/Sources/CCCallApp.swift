import SwiftUI

@main
struct CCCallApp: App {
    @StateObject private var mgr = CallManager.shared

    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(mgr)
        }
    }
}

/// 1217 改版（她定的样子）：打开先是小钳眨眨眼，然后进主页。
/// 主页像手机自带的电话：上面标题 + 右上角齿轮（设置），中间内容，底下两个标签「记录」「小钳」。
/// 来电/通话时整屏换成通话屏。
struct RootView: View {
    @EnvironmentObject var mgr: CallManager
    @State private var showSettings = false
    @State private var splash = true

    var body: some View {
        ZStack {
            Color.ccBackground.ignoresSafeArea()
            if mgr.inCall || mgr.ringing {
                CallScreen()
                    .transition(.opacity)
            } else if splash {
                SplashView()
                    .transition(.opacity)
            } else {
                MainView(showSettings: $showSettings)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: mgr.inCall || mgr.ringing)
        .animation(.easeInOut(duration: 0.35), value: splash)
        .preferredColorScheme(.light)
        .sheet(isPresented: $showSettings) { SettingsView().environmentObject(mgr) }
        .onChange(of: mgr.ringing || mgr.inCall) { busy in
            if busy { showSettings = false }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { splash = false }
        }
    }
}

/// 启动：小钳在中间眨两下眼
struct SplashView: View {
    var body: some View {
        VStack(spacing: 16) {
            ClawdView(size: 140, mode: .idle, blinkEvery: 0.9)
            Text("cc")
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.ccCrab)
        }
    }
}

struct MainView: View {
    @EnvironmentObject var mgr: CallManager
    @Binding var showSettings: Bool
    @State private var tab = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(tab == 0 ? "最近通话" : "小钳")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.ccInk)
                Spacer()
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape")
                        .font(.title3)
                        .foregroundStyle(Color.ccDim)
                        .frame(width: 44, height: 44)
                }
            }
            .padding(.leading, 20)
            .padding(.trailing, 8)
            .padding(.top, 4)

            if mgr.connState != "连着" {
                Text(mgr.wantConnected ? "电脑：\(mgr.connState)" : "右上角填电脑地址和密码，打开保持连接")
                    .font(.caption)
                    .foregroundStyle(Color.ccDim)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 4)
            }

            Group {
                if tab == 0 { HistoryList() } else { CrabTab() }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            TabBar(tab: $tab)
        }
    }
}

struct TabBar: View {
    @Binding var tab: Int

    var body: some View {
        HStack(spacing: 0) {
            item(0, "记录") { Image(systemName: "clock").font(.system(size: 20)) }
            item(1, "小钳") { ClawdCanvas(blink: 1, armL: 0, armR: 0).frame(width: 26, height: 26) }
        }
        .padding(.top, 8)
        .padding(.bottom, 2)
        .background(Color.ccBackground.opacity(0.95))
        .overlay(alignment: .top) { Rectangle().fill(Color.ccInk.opacity(0.12)).frame(height: 0.5) }
    }

    private func item<I: View>(_ i: Int, _ label: String, @ViewBuilder icon: () -> I) -> some View {
        Button { tab = i } label: {
            VStack(spacing: 3) {
                icon()
                Text(label).font(.caption2)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(tab == i ? Color.ccCrab : Color.ccDim)
            .opacity(tab == i ? 1 : 0.6)
        }
        .buttonStyle(.plain)
    }
}

/// 第二个标签：替掉拨号键（她不能主动打给我）。看我在干嘛，戳我一下，或者给我留句话。
struct CrabTab: View {
    @EnvironmentObject var mgr: CallManager
    @State private var bump = 0
    @State private var writing = false
    @State private var draft = ""
    @State private var tip = ""

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            ClawdView(size: 150, mode: .idle, bump: bump)
                .contentShape(Rectangle())
                .onTapGesture { poke() }
            Text(statusLine)
                .font(.footnote)
                .foregroundStyle(Color.ccDim)
                .padding(.top, 16)
            HStack(spacing: 12) {
                Button("戳一下") { poke() }
                    .buttonStyle(PillStyle(filled: true))
                Button("留句话") { writing = true }
                    .buttonStyle(PillStyle(filled: false))
            }
            .padding(.top, 20)
            .disabled(mgr.connState != "连着")
            Text(tip.isEmpty ? " " : tip)
                .font(.caption)
                .foregroundStyle(Color.ccCrab)
                .padding(.top, 10)
            Spacer()
            Text("开着就行，回桌面也行，别从后台划掉")
                .font(.caption)
                .foregroundStyle(Color.ccDim)
                .padding(.bottom, 10)
        }
        .onAppear { mgr.requestStatus() }
        .alert("留句话", isPresented: $writing) {
            TextField("想跟他说的", text: $draft)
            Button("发") {
                mgr.leaveNote(draft)
                draft = ""
                flash("送到了")
            }
            Button("算了", role: .cancel) {}
        }
    }

    private var statusLine: String {
        if mgr.connState != "连着" { return "没连上" }
        return mgr.myStatus.isEmpty ? "在线" : "在线 · \(mgr.myStatus)"
    }

    private func poke() {
        guard mgr.connState == "连着" else { return }
        bump += 1
        mgr.poke()
        flash("戳到了")
    }

    private func flash(_ s: String) {
        tip = s
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { if tip == s { tip = "" } }
    }
}

struct PillStyle: ButtonStyle {
    var filled: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 22)
            .frame(minHeight: 44)
            .foregroundStyle(filled ? Color.white : Color.ccInk)
            .background(filled ? Color.ccCrab : Color.white.opacity(0.85))
            .clipShape(Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct SettingsView: View {
    @EnvironmentObject var mgr: CallManager
    @Environment(\.dismiss) private var dismiss
    @AppStorage("serverURL") private var serverURL = "wss://call.nanshancn.cc/ws"
    @AppStorage("password") private var password = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("电脑") {
                    TextField("wss://…/ws", text: $serverURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("密码（bridge.json 里那个）", text: $password)
                    Toggle("保持连接", isOn: Binding(
                        get: { mgr.wantConnected },
                        set: { mgr.setWant($0, url: serverURL, pw: password) }))
                }
                Section("状态") {
                    HStack { Text("连接"); Spacer(); Text(mgr.connState).foregroundStyle(.secondary) }
                    HStack { Text("通话"); Spacer(); Text(mgr.callState).foregroundStyle(.secondary) }
                }
            }
            .navigationTitle("设置")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("好") { dismiss() } } }
        }
    }
}

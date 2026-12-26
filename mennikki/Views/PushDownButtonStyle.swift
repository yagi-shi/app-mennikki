import SwiftUI

/// 押すと沈み込み、離すと戻るボタン（3D の押し込み）。
/// ボタンの下に、ぼかさない影を出しておき、押している間は、影の高さの分だけボタンを下げて、影を消す
struct PushDownButtonStyle: PrimitiveButtonStyle {
    /// ボタンの下に出す影の色
    let shadowColor: Color
    /// 離したときに、ばねで弾ませて戻すか。false のときは、沈むときと同じ速さで、弾まずに戻す（一覧のカード）
    var bouncesOnRelease = true

    func makeBody(configuration: Configuration) -> some View {
        PushDownButton(configuration: configuration, shadowColor: shadowColor, bouncesOnRelease: bouncesOnRelease)
    }

    /// 一瞬だけ押したときも、沈み切ってから戻す。
    /// SwiftUI は指が触れている間しか「押している」と伝えないので、そのまま形を変えると、
    /// 一瞬押しでは沈む動きの途中で戻り始めて、沈んだように見えない。
    /// また、スクロールできる画面の中では、一瞬押しのときに「押している」と伝えないことがあるので、
    /// ボタンの処理を動かすときにまだ沈んでいなければ、そこで沈ませてから戻す
    private struct PushDownButton: View {
        let configuration: PrimitiveButtonStyleConfiguration
        let shadowColor: Color
        let bouncesOnRelease: Bool
        /// 沈んだ形で見せているか。指が離れても、沈み切るまでは true のまま
        @State private var isSunk = false
        /// 沈む動きが終わる時刻
        @State private var sinkEndTime: ContinuousClock.Instant = .now
        @State private var riseTask: Task<Void, Never>?
        /// 沈み切るのを待ってから、ボタンの処理を動かそうとしているか。待っている間に押されても、処理を 2 回動かさない
        @State private var isWaitingToTrigger = false

        var body: some View {
            // 押したかどうかの判定と、スクロールしたときの取り消しは、標準のボタンに任せる
            Button(role: configuration.role) {
                triggerAfterSinking()
            } label: {
                configuration.label
            }
            .buttonStyle(PressStateReportingStyle { isPressed in
                if isPressed { sink() } else { riseAfterSinking() }
            })
            // 影と沈み込みは、標準のボタンの外側に付ける。
            // ラベルの中で付けると、iOS 18 では 2 重にかかり、影の高さも沈む深さも 2 倍になる（iOS 26 では起きない）
            // 影を、ボタンの文字ではなく、ボタン全体の形に付ける
            .compositingGroup()
            .shadow(color: shadowColor, radius: 0, x: 0, y: isSunk ? 0 : Layout.depth)
            .offset(y: isSunk ? Layout.depth : 0)
        }

        /// ボタンの処理を動かす。一瞬押しで、まだ沈み切っていないときは、沈み切ってから動かす。
        /// すぐに動かすと、次の画面が同時に動き始めて、沈む動きが隠れるため（待つのは長くても pressDuration）
        private func triggerAfterSinking() {
            guard !isWaitingToTrigger else { return }

            if !isSunk {
                sink()
                riseAfterSinking()
            }
            guard ContinuousClock.now < sinkEndTime else {
                configuration.trigger()
                return
            }

            isWaitingToTrigger = true
            Task {
                try? await Task.sleep(until: sinkEndTime)
                isWaitingToTrigger = false
                configuration.trigger()
            }
        }

        private func sink() {
            // 戻るのを待っている間に、また押されたときは、戻さない
            riseTask?.cancel()
            sinkEndTime = .now + .seconds(Layout.pressDuration)
            withAnimation(Layout.pressAnimation) { isSunk = true }
        }

        /// 沈む動きが終わるのを待ってから戻す
        private func riseAfterSinking() {
            riseTask?.cancel()
            let releaseAnimation = bouncesOnRelease ? Layout.bouncyReleaseAnimation : Layout.pressAnimation
            riseTask = Task {
                try? await Task.sleep(until: sinkEndTime)
                guard !Task.isCancelled else { return }
                withAnimation(releaseAnimation) { isSunk = false }
            }
        }
    }

    /// 見た目は変えずに、押している状態が変わったことだけを知らせる
    private struct PressStateReportingStyle: ButtonStyle {
        let onPressedChange: (Bool) -> Void

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .onChange(of: configuration.isPressed) { _, isPressed in
                    onPressedChange(isPressed)
                }
        }
    }

    private enum Layout {
        /// 沈み込む深さ。影の高さと同じ
        static let depth: CGFloat = 5
        static let pressDuration: TimeInterval = 0.08
        static let pressAnimation = Animation.easeInOut(duration: pressDuration)
        /// 弾ませて戻すときの、ばね（UIKit の画面の、ばねの減衰 0.5 に当たる）
        static let bouncyReleaseAnimation = Animation.spring(duration: 0.15, bounce: 0.5)
    }
}

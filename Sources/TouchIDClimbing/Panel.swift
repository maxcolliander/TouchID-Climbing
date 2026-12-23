import ClimbingCore
import SwiftUI

/// What opens from the menu bar: what's going on, and the two things you can adjust.
struct Panel: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            status
            Divider()
            rest
            keywords
            Divider()
            footer
        }
        .padding(16)
        .frame(width: 320)
    }

    private var status: some View {
        let text = MenuText(model.status)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: text.symbol)
                    .font(.title2)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(text.headline)
                        .font(.headline)
                    Text(text.detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            if model.status.problem == .noCalendarAccess {
                Button { model.openCalendarSettings() } label: {
                    Text("Allow Calendar Access…").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            Button { model.toggle() } label: {
                Text(text.toggle).frame(maxWidth: .infinity)
            }
            if !model.canSkipPrompts {
                Button { model.allowSkippingPrompts() } label: {
                    Text("Skip Touch ID in Apps Too…").frame(maxWidth: .infinity)
                }
                .help("Needs the Accessibility permission, to press “Use Password…” for you")
            }
        }
        .controlSize(.large)
    }

    private var rest: some View {
        let hours = model.settings.restHours
        return HStack(spacing: 12) {
            Text("Rest after climbing")
                .frame(maxWidth: .infinity, alignment: .leading)
            restStepper(hours / 24, "day", step: 24)
            // Room for "23 hours", so that the days stay in place while you change the hours.
            restStepper(hours % 24, "hour", step: 1)
                .frame(minWidth: 76, alignment: .trailing)
        }
    }

    /// Both change the same number of hours, so an hour more than "1 day 23 hours" is "2 days 0 hours".
    private func restStepper(_ amount: Int, _ unit: String, step: Int) -> some View {
        Stepper(
            value: Binding(get: { model.settings.restHours }, set: { hours in model.change { $0.restHours = hours } }),
            in: RestSettings.restHourChoices, step: step
        ) {
            Text("\(amount) \(unit)\(amount == 1 ? "" : "s")")
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
    }

    private var keywords: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Look for")
            KeywordField(
                keywords: model.settings.keywords,
                draft: Binding(get: { model.draft }, set: { model.draft = $0 }),
                add: { text in model.change { $0.addKeywords(text) } },
                remove: { keyword in model.change { $0.keywords.removeAll { $0 == keyword } } })
            Text("Parts of words count. Start with # to find only tags.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var footer: some View {
        HStack {
            Toggle("Open at login", isOn: Binding(get: { model.opensAtLogin }, set: { model.setOpensAtLogin($0) }))
                .toggleStyle(.checkbox)
            Spacer()
            Button("Quit") { model.quit() }
                .help("Switches Touch ID back on if this app switched it off")
        }
    }
}

/// The keywords, each with a button to remove it, and a field to add more.
private struct KeywordField: View {
    let keywords: [String]
    @Binding var draft: String
    let add: (String) -> Void
    let remove: (String) -> Void

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(keywords, id: \.self) { keyword in
                HStack(spacing: 0) {
                    Text(keyword)
                        .lineLimit(1)
                    smallButton("Remove \(keyword)", symbol: "xmark") { remove(keyword) }
                }
                .padding(.leading, 9)
                .padding(.trailing, 3)
                .background(.quaternary, in: .capsule)
            }
            HStack(spacing: 0) {
                TextField("Add", text: $draft)
                    .textFieldStyle(.plain)
                    .onSubmit(addDraft)
                    .accessibilityLabel("Add a word or tag to look for")
                // Shows that what you typed doesn't count yet.
                if !draft.isEmpty {
                    smallButton("Add \(draft)", symbol: "return", action: addDraft)
                }
            }
            .padding(.leading, 9)
            .padding(.trailing, 3)
            .frame(width: 100, height: 24)
            .overlay(Capsule(style: .circular).strokeBorder(.quaternary))
        }
        .font(.callout)
    }

    private func smallButton(_ label: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(.secondary)
                .frame(width: 18, height: 24)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func addDraft() {
        add(draft)
        draft = ""
    }
}

/// Places views like words in a paragraph.
private struct FlowLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        return CGSize(width: width, height: frames(of: subviews, in: width).map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, frames(of: subviews, in: bounds.width)) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size))
        }
    }

    private func frames(of subviews: Subviews, in width: CGFloat) -> [CGRect] {
        var next = CGPoint.zero
        var lineHeight: CGFloat = 0
        return subviews.map { subview in
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if next.x > 0, next.x + size.width > width {
                next = CGPoint(x: 0, y: next.y + lineHeight + spacing)
                lineHeight = 0
            }
            defer {
                next.x += size.width + spacing
                lineHeight = max(lineHeight, size.height)
            }
            return CGRect(origin: next, size: size)
        }
    }
}

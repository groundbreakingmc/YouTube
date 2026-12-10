import SwiftUI

/// Pop-up menu "Выкл / Предлагать / Авто" for one SponsorBlock category.
///
/// The value menu keeps its own size on the right, so a long hint wraps
/// under the title instead of squeezing the menu.
struct SkipModePicker: View {
    let category: SponsorCategory
    let showsHint: Bool
    @AppStorage private var mode: SkipMode

    init(category: SponsorCategory, showsHint: Bool = false) {
        self.category = category
        self.showsHint = showsHint
        _mode = AppStorage(wrappedValue: category.defaultMode, SettingsKey.skipMode(category))
    }

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(category.color)
                .frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(category.title)
                if showsHint {
                    Text(category.hint)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            Picker(category.title, selection: $mode) {
                ForEach(SkipMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .fixedSize()
        }
    }
}

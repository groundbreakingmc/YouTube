import SwiftUI

/// Pop-up menu "Выкл / Предлагать / Авто" for one SponsorBlock category.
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
        Picker(selection: $mode) {
            ForEach(SkipMode.allCases) { mode in
                Text(mode.title).tag(mode)
            }
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(category.title)
                    if showsHint {
                        Text(category.hint)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            } icon: {
                Circle()
                    .fill(category.color)
                    .frame(width: 10, height: 10)
            }
        }
        .pickerStyle(.menu)
    }
}

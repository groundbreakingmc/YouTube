import SwiftUI

/// Settings sheet, opened from the profile.
struct SettingsView: View {
    @AppStorage(SettingsKey.seekStep) private var seekStep = 10
    @AppStorage(SettingsKey.backgroundPlayback) private var backgroundPlayback = true
    @AppStorage(SettingsKey.pictureInPicture) private var pictureInPicture = true
    @AppStorage(SettingsKey.returnDislike) private var returnDislike = true

    private let seekSteps = [5, 10, 15, 20, 30]

    var body: some View {
        NavigationStack {
            Form {
                Section("Пропуск · SponsorBlock") {
                    ForEach(SponsorCategory.allCases) { category in
                        SkipModePicker(category: category)
                    }
                }
                Section("Плеер") {
                    Picker("Перемотка двойным тапом", selection: $seekStep) {
                        ForEach(seekSteps, id: \.self) { step in
                            Text("\(step) с").tag(step)
                        }
                    }
                    Group {
                        Toggle("Фоновое воспроизведение", isOn: $backgroundPlayback)
                        Toggle("Картинка в картинке", isOn: $pictureInPicture)
                        Toggle("Return YouTube Dislike", isOn: $returnDislike)
                    }
                    // The app accent is white/black; switches keep the system green.
                    .tint(.green)
                }
            }
            .navigationTitle("Настройки")
        }
    }
}

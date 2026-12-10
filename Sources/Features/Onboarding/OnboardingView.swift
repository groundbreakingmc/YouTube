import SwiftUI

/// First-run screen: what to skip, with hints and recommended values.
struct OnboardingView: View {
    let onDone: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(SponsorCategory.allCases) { category in
                        SkipModePicker(category: category, showsHint: true)
                    }
                } footer: {
                    Text("Значения выбраны с расчётом пропускать рекламу и не терять содержание. Их можно поменять в настройках.")
                }
            }
            .navigationTitle("Что пропускать?")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово", action: onDone)
                }
            }
        }
    }
}

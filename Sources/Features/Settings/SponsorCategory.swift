import SwiftUI

/// What the player does with a SponsorBlock segment.
enum SkipMode: String, CaseIterable, Identifiable {
    case off, suggest, auto

    var id: Self { self }

    var title: String {
        switch self {
        case .off: "Выкл"
        case .suggest: "Предлагать"
        case .auto: "Авто"
        }
    }
}

/// SponsorBlock categories; raw values are the API names.
enum SponsorCategory: String, CaseIterable, Identifiable {
    case sponsor
    case selfpromo
    case interaction
    case intro
    case outro
    case preview
    case musicOfftopic = "music_offtopic"
    case filler

    var id: Self { self }

    var title: String {
        switch self {
        case .sponsor: "Реклама автора"
        case .selfpromo: "Самореклама"
        case .interaction: "Просьба подписаться"
        case .intro: "Вступление"
        case .outro: "Концовка"
        case .preview: "Повтор и превью"
        case .musicOfftopic: "Без музыки"
        case .filler: "Не по теме"
        }
    }

    /// One-line hint for the first-run screen.
    var hint: String {
        switch self {
        case .sponsor: "Оплаченная реклама внутри видео"
        case .selfpromo: "Мерч, свои курсы, Patreon"
        case .interaction: "«Подпишитесь и поставьте лайк»"
        case .intro: "Заставка без содержания"
        case .outro: "Титры и прощание"
        case .preview: "Пересказ прошлого и анонс следующего"
        case .musicOfftopic: "Разговоры в музыкальном клипе"
        case .filler: "Шутки и отступления от темы"
        }
    }

    /// Recommended mode: ads are skipped, content-like parts are only suggested.
    var defaultMode: SkipMode {
        switch self {
        case .sponsor, .selfpromo, .interaction: .auto
        case .intro, .outro, .preview, .musicOfftopic: .suggest
        case .filler: .off
        }
    }

    /// Segment colour on the scrubber, as in SponsorBlock.
    var color: Color {
        switch self {
        case .sponsor: Color(red: 0.00, green: 0.83, blue: 0.00)
        case .selfpromo: Color(red: 1.00, green: 1.00, blue: 0.00)
        case .interaction: Color(red: 0.80, green: 0.00, blue: 1.00)
        case .intro: Color(red: 0.00, green: 1.00, blue: 1.00)
        case .outro: Color(red: 0.01, green: 0.01, blue: 0.93)
        case .preview: Color(red: 0.00, green: 0.56, blue: 0.84)
        case .musicOfftopic: Color(red: 1.00, green: 0.60, blue: 0.00)
        case .filler: Color(red: 0.45, green: 0.00, blue: 1.00)
        }
    }
}

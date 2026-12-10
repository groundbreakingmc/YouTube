import SwiftUI

/// Full-screen player. For now: video, play/pause, closing by the chevron or a swipe down.
/// Seeking, double tap, ×2, SponsorBlock and the rest come in the player stage.
struct PlayerView: View {
    @Environment(PlayerModel.self) private var model
    @State private var showsControls = true

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            video
            VStack(alignment: .leading, spacing: 4) {
                Text(model.video?.title ?? "")
                    .font(.title3.bold())
                if let channelName = model.video?.channelName {
                    Text(channelName)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 16)
            Spacer()
        }
        .background(Color(red: 0.06, green: 0.06, blue: 0.08))
        // The player is always dark, whatever the system theme.
        .environment(\.colorScheme, .dark)
    }

    private var video: some View {
        ZStack {
            PlayerSurface(model: model)
            if let errorMessage = model.errorMessage {
                Text(errorMessage)
                    .multilineTextAlignment(.center)
                    .padding()
            } else if model.stream == nil {
                ProgressView()
            }
            if showsControls {
                controls
            }
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .background(.black)
        .contentShape(.rect)
        .onTapGesture {
            withAnimation(.easeOut(duration: 0.2)) { showsControls.toggle() }
        }
        .gesture(
            DragGesture(minimumDistance: 30).onEnded { drag in
                if drag.translation.height > 100 { model.close() }
            }
        )
    }

    private var controls: some View {
        ZStack {
            Color.black.opacity(0.32)
            Button {
                model.togglePlayback()
            } label: {
                Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title)
                    .frame(width: 64, height: 64)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel(model.isPlaying ? "Пауза" : "Играть")
        }
        .overlay(alignment: .topLeading) {
            Button {
                model.close()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.headline)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Свернуть")
            .padding(4)
        }
        .foregroundStyle(.white)
    }
}

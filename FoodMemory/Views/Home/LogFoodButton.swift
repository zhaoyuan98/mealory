import SwiftUI

/// The app's primary action, and deliberately the only floating control on screen.
struct LogFoodButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "camera.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 62, height: 62)
                .background(Color.accentColor, in: .circle)
                .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
        }
        .accessibilityLabel("Log food")
    }
}

#Preview {
    LogFoodButton {}
        .padding()
}

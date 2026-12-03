import SwiftUI
import CoreImage.CIFilterBuiltins
import KickUnblockCore

struct SignInView: View {
    @ObservedObject var account: TVAccount
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack(spacing: 100) {
            VStack(alignment: .leading, spacing: 36) {
                Text("Sign in").font(.title.weight(.bold))
                step(1, "Make sure you have the Kick mobile app and are signed in")
                step(2, "Scan the QR code with your smartphone camera")
                step(3, "Confirm the code below matches with the one on your KICK mobile app")
                if case .waiting(let p) = account.signIn {
                    Text(p.code).font(.system(size: 72, weight: .heavy, design: .monospaced)).tracking(12)
                        .foregroundStyle(Color.kuAccent)
                        .accessibilityIdentifier("tv-signin-code")
                }
                Button("Cancel") { dismiss() }.padding(.top, 20)
            }
            .frame(maxWidth: 820, alignment: .leading)
            panel.frame(width: 520, height: 520)
        }
        .padding(80)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.kuBackground.ignoresSafeArea())
        .onAppear { if !account.isSignedIn { account.beginSignIn() } }
        .onDisappear { if !account.isSignedIn { account.cancelSignIn() } }
        .onChange(of: account.isSignedIn) { if account.isSignedIn { dismiss() } }
    }

    @ViewBuilder private var panel: some View {
        switch account.signIn {
        case .waiting(let p):
            QRCodeImage(text: p.loginURL.absoluteString)
                .padding(28)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 24))
                .accessibilityLabel("Sign-in QR code")
        case .loggingIn:
            VStack(spacing: 24) { ProgressView(); Text("Logging in...").foregroundStyle(.kuSecondary) }
        case .failed:
            VStack(spacing: 24) {
                Text("Log in unsuccessful").font(.title3.weight(.bold))
                Text("Something went wrong, please try again").foregroundStyle(.kuSecondary).multilineTextAlignment(.center)
                Button("Try again") { account.beginSignIn() }
            }
        case .idle, .preparing:
            VStack(spacing: 24) { ProgressView(); Text("Preparing…").foregroundStyle(.kuSecondary) }
        }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 24) {
            Text("\(n)").font(.headline.weight(.heavy)).foregroundStyle(.black)
                .frame(width: 56, height: 56).background(Color.kuAccent, in: Circle())
            Text(text).font(.headline).foregroundStyle(.kuPrimary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct QRCodeImage: View {
    let text: String

    var body: some View {
        if let image = Self.render(text) {
            Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
        }
    }

    static func render(_ text: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 12, y: 12)),
              let cg = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

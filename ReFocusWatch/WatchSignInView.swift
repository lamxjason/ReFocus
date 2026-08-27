import AuthenticationServices
import CryptoKit
import Security
import SwiftUI

struct WatchSignInView: View {
    @ObservedObject var model: WatchSessionModel
    @State private var currentNonce: String?
    @State private var isSigningIn = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 7) {
                Image(systemName: "icloud")
                    .font(.body)
                    .foregroundStyle(.cyan)
                Text("Connect ReFocus")
                    .font(.headline)
                Text("Control the same focus when your iPhone is away.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                SignInWithAppleButton(.signIn) { request in
                    let nonce = WatchAppleSignInNonce.randomNonceString()
                    currentNonce = nonce
                    request.requestedScopes = []
                    request.nonce = WatchAppleSignInNonce.sha256(nonce)
                } onCompletion: { result in
                    Task { await handleAuthorization(result) }
                }
                .signInWithAppleButtonStyle(.white)
                .frame(height: 38)
                .accessibilityLabel("Continue with Apple")

                if isSigningIn {
                    ProgressView()
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    private func handleAuthorization(_ result: Result<ASAuthorization, Error>) async {
        guard !isSigningIn else { return }
        isSigningIn = true
        defer { isSigningIn = false }

        do {
            let authorization = try result.get()
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let identityToken = credential.identityToken,
                  let idToken = String(data: identityToken, encoding: .utf8),
                  let nonce = currentNonce else {
                errorMessage = "Apple sign-in did not finish."
                return
            }
            try await model.completeAppleSignIn(idToken: idToken, nonce: nonce)
            errorMessage = nil
        } catch {
            errorMessage = "Sign in could not finish. Try again."
        }
    }
}

private enum WatchAppleSignInNonce {
    static func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        let characters = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""

        while result.count < length {
            var randoms = [UInt8](repeating: 0, count: 16)
            guard SecRandomCopyBytes(kSecRandomDefault, randoms.count, &randoms) == errSecSuccess else {
                continue
            }
            for random in randoms where result.count < length && Int(random) < characters.count {
                result.append(characters[Int(random)])
            }
        }
        return result
    }

    static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}

//
//  AuthWelcomeFooterView.swift
//  Bloom
//
//  Created by Аскольд on 14.08.2026.
//

import BloomCore
import SwiftUI

struct AuthWelcomeFooterView: View {
    let appeared: Bool
    @Binding var path: NavigationPath
    @Environment(BloomManager.self) private var bloomManager
    @Environment(AppState.self) private var appState
    @AppStorage(ClearGlassSetting.storageKey) private var clearGlass = false
    @AppStorage(AppAccent.storageKey) private var accentRaw = AppAccent.blue.rawValue
    @Namespace private var glassNamespace

    @State private var isLoading = false
    @State private var task: Task<Void, Never>?
    @State private var failure: Failure?
    @State private var isFailurePresented = false
    @State private var isResetAccountConfirmPresented = false
    @State private var isMissingKeyPresented = false

    /// Kept until the next failure, so the alert keeps its own title while it dismisses.
    private enum Failure {
        case registration
        case login
    }

    private var accent: AppAccent {
        AppAccent(rawValue: accentRaw) ?? .blue
    }

    var body: some View {
        VStack(spacing: Theme.spacing.lg) {
            BloomGlassGroup(spacing: Theme.spacing.lg) {
                VStack(spacing: Theme.spacing.lg) {
                    faceIDButton
                    mnemonicButton
                }
            }
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 16)
            .blur(radius: appeared ? 0 : 8)
            .animation(.smooth(duration: 0.75).delay(0.24), value: appeared)

            LegalConsentText()
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 16)
                .blur(radius: appeared ? 0 : 8)
                .animation(.smooth(duration: 0.65).delay(0.4), value: appeared)
        }
        .padding(.horizontal, 36)
        .padding(.top, 16)
        .padding(.bottom, 36)
        .onDisappear { task?.cancel() }
        .alert(
            failure == .login ? "Could Not Sign In" : "Could Not Create Account",
            isPresented: $isFailurePresented
        ) {
            if failure == .login {
                // The saved key is unusable, so offer the route that still works.
                Button("Continue with Mnemonic") {
                    path.append(AuthRoute.mnemonic)
                }
                Button("Create New Account", role: .destructive) {
                    isResetAccountConfirmPresented = true
                }
            }
            Button("OK", role: .cancel) {}
        } message: {
            if failure == .login {
                Text("The saved key could not be used. Try your recovery phrase.")
            } else {
                Text("We couldn't create your account. Check your internet connection and try again.")
            }
        }
        .alert("Create a new account?", isPresented: $isResetAccountConfirmPresented) {
            Button("Create New Account", role: .destructive) {
                task?.cancel()
                // The SDK replaces the saved key only after registration succeeds.
                task = Task { await signIn(replacingAccount: true) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Creating a new account will replace the saved recovery key.")
        }
    }

    private var faceIDButton: some View {
        signInButton
            .alert("No saved account on this Mac", isPresented: $isMissingKeyPresented) {
                Button("Continue with Mnemonic") { path.append(AuthRoute.mnemonic) }
                Button("Create New Account") {
                    task?.cancel()
                    task = Task { await register() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("No key found on this Mac. Use your recovery phrase to open existing chats.")
            }
    }

    private var signInButton: some View {
        Button {
            task?.cancel()
            task = Task { await signIn() }
        } label: {
            HStack(spacing: Theme.spacing.sm) {
                if isLoading {
                    ProgressView()
                        .tint(accent.contentColor)
                } else {
                    FaceIDGlyphView(tint: accent.contentColor)
                }
                Text("Continue on this Mac")
            }
            .font(.system(.headline, design: .rounded, weight: .semibold))
            .foregroundStyle(accent.contentColor)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .contentShape(Capsule())
            .overlay {
                ShimmerView()
                    .clipShape(Capsule())
            }
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .accessibilityIdentifier("continueButton")
        .bloomGlass(
            clear: clearGlass,
            tint: isLoading ? Theme.colors.grayBackdrop : Theme.colors.primary,
            interactive: true
        )
        .bloomGlassID("faceIDButton", in: glassNamespace)
    }

    private var mnemonicButton: some View {
        NavigationLink(value: AuthRoute.mnemonic) {
            HStack(spacing: Theme.spacing.sm) {
                Image("key")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                Text("Continue with Mnemonic")
            }
            .font(.system(.headline, design: .rounded, weight: .semibold))
            .foregroundStyle(.foreground)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .accessibilityIdentifier("mnemonicLoginButton")
        .bloomGlass(clear: clearGlass, interactive: true)
        .bloomGlassID("mnemonicButton", in: glassNamespace)
    }
}

private extension AuthWelcomeFooterView {
    func signIn(replacingAccount: Bool = false) async {
        isLoading = true
        defer { isLoading = false }

        #if DEBUG
            if AppMode.current == .mock {
                if MockScenario.current == .error {
                    failure = .registration
                    isFailurePresented = true
                } else if await bloomManager.loginUser(recoveryKey: MockData.mnemonic) != nil, !Task.isCancelled {
                    appState.authenticate()
                }
                return
            }
        #endif
        guard await PhraseUnlock.request(reason: String(localized: "Sign in to Bloom")),
              !Task.isCancelled else { return }
        if replacingAccount { await register(); return }
        await openSavedAccount()
    }

    func openSavedAccount() async {
        guard let account = MacSavedAccount.current else { return }
        let result = await account.signIn(using: bloomManager)
        guard !Task.isCancelled else { return }
        switch result {
        case .signedIn: appState.authenticate()
        case .missing: isMissingKeyPresented = true
        case .failed:
            failure = .login
            isFailurePresented = true
        }
    }

    func register() async {
        isLoading = true
        defer { isLoading = false }
        let registration = await bloomManager.registerUser()
        if let phrase = registration.mnemonic {
            MacSavedAccount.current?.remember(phrase, for: bloomManager)
        }
        guard !Task.isCancelled else { return }

        // A phrase means the account exists even if its record failed to decode.
        if let phrase = registration.mnemonic {
            path.append(AuthRoute.mnemonicReveal(phrase))
        } else if registration.user != nil {
            path.append(AuthRoute.success(isNewAccount: true))
        } else {
            failure = .registration
            isFailurePresented = true
        }
    }
}

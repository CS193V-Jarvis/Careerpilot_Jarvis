import SwiftUI

// Unlocking the encrypted copy of your data on this phone (DataEncryption.swift).
//
// The key that encrypts your saved data is made from your password when you sign in. When this
// phone doesn't have it, this screen gets it, in whichever way fits the account:
// - The account has a password (email sign-in): enter your password. Covers people who were
//   signed in before encryption was added, and password accounts that also use Google.
// - No password (Google, another provider, or email codes), and the account already has an encrypted copy: enter your data passcode, the one
//   you chose the first time (like an encrypted chat app's backup PIN).
// - No password, nothing encrypted yet: choose a data passcode. Asked once per phone after that.
//
// Your data is always saved on this phone, so "Not now" is fine: it just isn't saved to your
// account until it's unlocked.

struct UnlockDataView: View {
    let onDone: () -> Void
    @Environment(AuthModel.self) private var auth
    @Environment(CareerStore.self) private var store

    private enum Mode: Equatable {
        case checking
        case password
        case enterPasscode(SealedData)
        case createPasscode(replacing: Bool)

        static func == (a: Mode, b: Mode) -> Bool {
            switch (a, b) {
            case (.checking, .checking), (.password, .password), (.enterPasscode, .enterPasscode): true
            case let (.createPasscode(x), .createPasscode(y)): x == y
            default: false
            }
        }
    }

    @State private var mode = Mode.checking
    @State private var secret = ""
    @State private var confirm = ""
    @State private var working = false
    @State private var problem: String?
    @State private var confirmingFresh = false

    /// For a new passcode. Anyone with the encrypted copy can guess passcodes on their own computer,
    /// so it's longer than the account password's 8 (#224).
    static let minimumPasscode = 10
    /// Passcodes made before #224 could be 6 characters, and they still unlock.
    static let oldMinimumPasscode = 6

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Image(systemName: "lock.shield")
                        .font(.largeTitle)
                        .foregroundStyle(Theme.agent)
                        .accessibilityHidden(true)
                    content
                    if let problem {
                        Label(problem, systemImage: "exclamationmark.circle")
                            .font(.subheadline)
                            .foregroundStyle(Theme.error)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(24)
                .frame(maxWidth: 480, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.background)
            .foregroundStyle(Theme.ink)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Unlock your data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Not now", action: onDone)
                }
            }
            .task { await decideMode() }
            .confirmationDialog("Start fresh with a new passcode?", isPresented: $confirmingFresh, titleVisibility: .visible) {
                Button("Use this phone’s data and a new passcode", role: .destructive) {
                    secret = ""
                    confirm = ""
                    problem = nil
                    mode = .createPasscode(replacing: true)
                }
            } message: {
                Text("Your account copy can’t be opened without the old passcode. What’s on this phone will replace it, saved with the new passcode.")
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch mode {
        case .checking:
            ProgressView("Checking your account…")
                .frame(maxWidth: .infinity, minHeight: 120)
        case .password:
            intro("Your saved data is encrypted with your password, so only you can read it. Enter your Career Pilot password to keep saving to your account on this phone.")
            secureField("Password", text: $secret)
            primary("Unlock", enabled: !secret.isEmpty) { await unlockWithPassword() }
        case .enterPasscode:
            intro("Your saved data is encrypted with the data passcode you chose, so only you can read it. Enter it once on this phone.")
            secureField("Data passcode", text: $secret)
            primary("Unlock", enabled: secret.count >= Self.oldMinimumPasscode) { await unlockWithPasscode() }
            Button("Forgot your passcode?") { confirmingFresh = true }
                .font(.subheadline)
                .frame(minHeight: 44)
        case .createPasscode(let replacing):
            intro(replacing
                  ? "Choose a new data passcode. This phone’s data will be saved to your account with it."
                  : "Your account doesn’t use a password, so choose a data passcode. It encrypts your saved data so only you can read it. You’ll enter it once on each new phone.")
            secureField("Data passcode (at least \(Self.minimumPasscode) characters)", text: $secret, isNew: true)
            if secret.count >= Self.minimumPasscode, let weak = passcodeStrength.problem {
                Label(weak, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.error)
                    .fixedSize(horizontal: false, vertical: true)
            }
            secureField("Type it again", text: $confirm, isNew: true)
            Text("Keep it somewhere safe, like your Passwords app. Without it, your account copy can’t be opened on a new phone.")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            primary("Save passcode", enabled: passcodeStrength.acceptable && secret == confirm) {
                await createPasscode()
            }
            if !confirm.isEmpty, secret != confirm {
                Text("The two don’t match yet.")
                    .font(.footnote)
                    .foregroundStyle(Theme.error)
            }
        }
    }

    private func intro(_ text: String) -> some View {
        Text(text).fixedSize(horizontal: false, vertical: true)
    }

    private func secureField(_ label: String, text: Binding<String>, isNew: Bool = false) -> some View {
        SecureField(label, text: text)
            .textContentType(isNew ? .newPassword : .password)
            .padding(12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border))
    }

    private func primary(_ title: String, enabled: Bool, action: @escaping () async -> Void) -> some View {
        Button {
            guard !working else { return }
            working = true
            problem = nil
            Task {
                await action()
                working = false
            }
        } label: {
            Group {
                if working { ProgressView().tint(Theme.onAccent) } else { Text(title) }
            }
            .fontWeight(.semibold)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.agent.opacity(enabled ? 1 : 0.5), in: RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(Theme.onAccent)
        }
        .disabled(!enabled || working)
    }

    // MARK: Steps

    private func decideMode() async {
        guard mode == .checking else { return }
        if let methods = await auth.signInMethods(), methods.contains("credential") {
            mode = .password
            return
        }
        do {
            if let sealed = try await CloudSave.sealedCopy() {
                mode = .enterPasscode(sealed)
            } else {
                mode = .createPasscode(replacing: false)
            }
        } catch {
            problem = "Couldn’t reach your account. Check your connection, then try again."
            mode = .createPasscode(replacing: false)
        }
    }

    private func unlockWithPassword() async {
        do {
            try await auth.unlockWithPassword(secret)
            await finish()
        } catch {
            problem = error.localizedDescription
        }
    }

    private func unlockWithPasscode() async {
        guard case .enterPasscode(let sealed) = mode, let userID = store.ownerID,
              let key = await DataKey.deriveInBackground(password: secret, userID: userID) else { return }
        guard (try? sealed.open(key: key, userID: userID)) != nil else {
            problem = "That passcode doesn’t match. Try again."
            return
        }
        DataKey.save(key, for: userID)
        await finish()
    }

    /// Not easy to guess (PasswordStrength.swift), like a password.
    private var passcodeStrength: PasswordStrength.Verdict {
        PasswordStrength.check(secret, minimum: Self.minimumPasscode, email: auth.user?.email ?? "", name: store.name)
    }

    private func createPasscode() async {
        // Leaked in a data breach? Only part of its hash is sent.
        if let breached = await PwnedPasswords.problem(secret) {
            problem = breached
            return
        }
        guard case .createPasscode(let replacing) = mode, let userID = store.ownerID,
              let key = await DataKey.deriveInBackground(password: secret, userID: userID) else { return }
        DataKey.save(key, for: userID)
        if replacing {
            store.save() // marks this phone's copy as the newest, so it replaces the account copy
            await store.uploadNow()
            onDone()
        } else {
            await finish()
        }
    }

    private func finish() async {
        secret = ""
        confirm = ""
        await store.syncWithAccount()
        onDone()
    }
}

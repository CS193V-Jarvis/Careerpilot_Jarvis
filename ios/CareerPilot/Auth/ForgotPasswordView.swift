import SwiftUI

// "Forgot password?" on the sign-in screen (#62). Two steps:
// 1. Your email: Neon Auth emails a 6-digit code (AuthModel.sendResetCode).
// 2. The code and a new password, checked like a new account's: then you're signed in with it
//    (AuthModel.resetPassword).
//
// Your saved data is encrypted with a key made from your password (DataEncryption.swift), so the
// copy saved with the old password can't be opened any more. On a phone that has your data, it's
// saved again with the new password and nothing is lost; on a phone that doesn't, you start fresh.
// Step 2 says so before you reset.

struct ForgotPasswordView: View {
    @Environment(AuthModel.self) private var auth
    @Environment(\.dismiss) private var dismiss

    @State var email: String
    @State private var codeSent = false
    @State private var code = ""
    @State private var password = ""
    @State private var working = false
    @State private var error: String?
    @State private var note: String?

    private enum Field { case email, code, password }
    @FocusState private var focus: Field?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if codeSent { codeStep } else { emailStep }

                    if let note, error == nil {
                        Label(note, systemImage: "envelope")
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let error {
                        Label(error, systemImage: "exclamationmark.circle")
                            .font(.subheadline)
                            .foregroundStyle(Theme.error)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background)
            .foregroundStyle(Theme.ink)
            .navigationTitle("Reset your password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .interactiveDismissDisabled(working)
    }

    // MARK: Step 1: email

    private var emailStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Enter the email you sign in with. We’ll send you a 6-digit code to choose a new password.")
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            TextField("Email", text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.send)
                .focused($focus, equals: .email)
                .onSubmit(sendCode)
                .resetFieldStyle()
            primaryButton("Send code", enabled: emailOK, action: sendCode)
        }
    }

    // MARK: Step 2: code and new password

    private var codeStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Enter the code we emailed to \(trimmedEmail), and choose a new password.")
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)

            TextField("6-digit code", text: $code)
                .textContentType(.oneTimeCode)
                .keyboardType(.numberPad)
                .focused($focus, equals: .code)
                .onChange(of: code) { _, value in
                    // Digits only, at most 6 (a pasted code can have spaces).
                    let digits = String(value.filter(\.isNumber).prefix(6))
                    if digits != value { code = digits }
                }
                .resetFieldStyle()

            VStack(alignment: .leading, spacing: 6) {
                SecureField("New password", text: $password)
                    .textContentType(.password)
                    .submitLabel(.go)
                    .focused($focus, equals: .password)
                    .onSubmit(reset)
                    .resetFieldStyle()
                passwordRule
            }

            // The trade-off of data only your password can open (DataEncryption.swift).
            Label {
                Text("Your saved data is locked with your old password. On the phone you usually use, it’s kept and saved again with your new password. On a phone that doesn’t have it, you’ll start fresh.")
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "lock")
            }
            .font(.footnote)
            .foregroundStyle(Theme.ink2)

            primaryButton("Reset password and sign in", enabled: code.count == 6 && strength.acceptable, action: reset)

            Button("Send a new code") { sendCode() }
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .disabled(working)
        }
    }

    // MARK: Checks

    private var trimmedEmail: String { email.trimmingCharacters(in: .whitespaces) }

    /// The same check as the sign-in screen: text, one @, and a dot after it.
    private var emailOK: Bool {
        let parts = trimmedEmail.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, !trimmedEmail.contains(" ") else { return false }
        let domain = parts[1]
        return domain.contains(".") && !domain.hasPrefix(".") && !domain.hasSuffix(".")
    }

    /// The same rules as creating an account (PasswordStrength.swift).
    private var strength: PasswordStrength.Verdict {
        PasswordStrength.check(password, minimum: AuthConfig.minimumPasswordLength, email: trimmedEmail, name: "")
    }

    private var passwordRule: some View {
        let needed = AuthConfig.minimumPasswordLength
        let verdict = strength
        return Group {
            if password.count >= needed, let problem = verdict.problem {
                Label(problem, systemImage: "exclamationmark.circle")
                    .foregroundStyle(Theme.error)
                    .fixedSize(horizontal: false, vertical: true)
            } else if password.count >= needed {
                Label(verdict == .strong ? "Strong password" : "Good password. Longer is even better.",
                      systemImage: "checkmark.circle.fill")
                    .foregroundStyle(Theme.kept)
            } else {
                Text(password.isEmpty ? "At least \(needed) characters." : "\(password.count) of \(needed) characters")
                    .foregroundStyle(Theme.ink2)
            }
        }
        .font(.footnote)
    }

    private func primaryButton(_ title: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if working {
                    ProgressView().tint(Theme.onAccent)
                } else {
                    Text(title)
                }
            }
            .fontWeight(.semibold)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.agent, in: RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(Theme.onAccent)
        }
        .disabled(working || !enabled)
        .opacity(enabled ? 1 : 0.5)
    }

    // MARK: Actions

    private func sendCode() {
        guard emailOK, !working else { return }
        focus = nil
        error = nil
        working = true
        Task {
            do {
                try await auth.sendResetCode(email: trimmedEmail)
                // Said this way because Neon Auth doesn't reveal whether the account exists.
                note = "If there’s an account for \(trimmedEmail), a code is on its way. Check your spam folder too."
                code = ""
                withAnimation { codeSent = true }
                focus = .code
            } catch {
                self.error = error.localizedDescription
            }
            working = false
        }
    }

    private func reset() {
        guard code.count == 6, strength.acceptable, !working else { return }
        focus = nil
        error = nil
        working = true
        Task {
            // Leaked in a data breach? Only part of the password's hash is sent (PwnedPasswords.swift).
            if let breached = await PwnedPasswords.problem(password) {
                error = breached
                focus = .password
                working = false
                return
            }
            do {
                try await auth.resetPassword(email: trimmedEmail, code: code, newPassword: password)
                // Signed in: the sign-in screen (and this sheet) go away on their own.
                dismiss()
            } catch {
                self.error = error.localizedDescription
            }
            working = false
        }
    }
}

private extension View {
    func resetFieldStyle() -> some View {
        padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
    }
}

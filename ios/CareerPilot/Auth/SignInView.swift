import SwiftUI

// The first screen when nobody is signed in: sign in, or create an account.

struct SignInView: View {
    enum Mode { case signIn, signUp }

    @Environment(AuthModel.self) private var auth
    @State private var mode: Mode = .signIn
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var working = false
    @State private var error: String?

    private enum Field { case name, email, password }
    @FocusState private var focus: Field?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                Picker("", selection: $mode) {
                    Text("Sign in").tag(Mode.signIn)
                    Text("Create account").tag(Mode.signUp)
                }
                .pickerStyle(.segmented)
                .onChange(of: mode) { error = nil }

                fields

                if let error {
                    Label(error, systemImage: "exclamationmark.circle")
                        .font(.subheadline)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: submit) {
                    Group {
                        if working {
                            ProgressView().tint(Theme.onAccent)
                        } else {
                            Text(mode == .signIn ? "Sign in" : "Create account")
                        }
                    }
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.agent.opacity(canSubmit ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(Theme.onAccent)
                }
                .disabled(!canSubmit || working)

                if mode == .signIn {
                    VStack(spacing: 4) {
                        Button("Try the demo", action: tryDemo)
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .disabled(working)
                        Text("Demo login: \(AuthConfig.demoEmail) · \(AuthConfig.demoPassword)")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                            .textSelection(.enabled)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(24)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "paperplane.circle.fill")
                .font(.system(size: 52))
                .foregroundStyle(Theme.agent)
            Text("Career Pilot")
                .font(.largeTitle.bold())
            Text(mode == .signIn
                 ? "Sign in to pick up your job search where you left off."
                 : "Make an account to keep your job search in one place.")
                .foregroundStyle(Theme.ink2)
        }
        .padding(.top, 40)
    }

    private var fields: some View {
        VStack(spacing: 12) {
            if mode == .signUp {
                TextField("Your name", text: $name)
                    .textContentType(.name)
                    .submitLabel(.next)
                    .focused($focus, equals: .name)
                    .onSubmit { focus = .email }
                    .fieldStyle()
            }
            TextField("Email", text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .focused($focus, equals: .email)
                .onSubmit { focus = .password }
                .fieldStyle()
            VStack(alignment: .leading, spacing: 6) {
                SecureField("Password", text: $password)
                    // .newPassword lets the iPhone suggest a strong password and save it.
                    .textContentType(mode == .signUp ? .newPassword : .password)
                    .submitLabel(.go)
                    .focused($focus, equals: .password)
                    .onSubmit { if canSubmit { submit() } }
                    .fieldStyle()
                if mode == .signUp {
                    Text("At least \(AuthConfig.minimumPasswordLength) characters.")
                        .font(.caption)
                        .foregroundStyle(Theme.ink2)
                }
            }
        }
    }

    private var canSubmit: Bool {
        let emailOK = email.contains("@") && email.contains(".")
        let passwordOK = mode == .signIn
            ? !password.isEmpty
            : password.count >= AuthConfig.minimumPasswordLength
        let nameOK = mode == .signIn || !name.trimmingCharacters(in: .whitespaces).isEmpty
        return emailOK && passwordOK && nameOK
    }

    /// Fills in the shared demo account (Olivia's job search) and signs in.
    private func tryDemo() {
        email = AuthConfig.demoEmail
        password = AuthConfig.demoPassword
        submit()
    }

    private func submit() {
        guard canSubmit, !working else { return }
        focus = nil
        error = nil
        working = true
        Task {
            do {
                if mode == .signIn {
                    try await auth.signIn(email: email, password: password)
                } else {
                    try await auth.signUp(name: name, email: email, password: password)
                }
            } catch {
                self.error = error.localizedDescription
            }
            working = false
        }
    }
}

private extension View {
    func fieldStyle() -> some View {
        padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
    }
}

#Preview {
    SignInView()
        .environment(AuthModel())
}

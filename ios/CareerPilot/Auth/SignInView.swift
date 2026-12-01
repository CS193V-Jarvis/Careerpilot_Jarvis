import AuthenticationServices
import SwiftUI

// The first screen when nobody is signed in: sign in, or create an account.

struct SignInView: View {
    enum Mode { case signIn, signUp }

    @Environment(AuthModel.self) private var auth
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession
    @State private var mode: Mode = .signIn
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var working = false
    @State private var emailCode = false
    @State private var error: String?
    /// Turned on when Create account / Sign in is tapped with something missing, so every field
    /// that needs fixing says so (not only the one being typed in).
    @State private var showProblems = false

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
                .onChange(of: mode) { error = nil; showProblems = false }

                fields

                if let error {
                    Label(error, systemImage: "exclamationmark.circle")
                        .font(.subheadline)
                        .foregroundStyle(Theme.error)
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
                    .background(Theme.agent, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(Theme.onAccent)
                }
                // Stays tappable: if something's missing, tapping says what (see submit()).
                .disabled(working)

                otherWays

                if mode == .signIn {
                    VStack(spacing: 4) {
                        Button("Try the demo", action: tryDemo)
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .disabled(working)
                        // PLACEHOLDER (labeled): the demo is a made-up student's sample data.
                        Text("Look around with sample data: a made-up student’s job search.")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                            .multilineTextAlignment(.center)
                        Text("Demo login: \(AuthConfig.demoEmail) · \(AuthConfig.demoPassword)")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                            .textSelection(.enabled)
                        if AppEnvironment.current == .development {
                            Label("Development server: test accounts only", systemImage: "hammer")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Theme.ink2)
                                .padding(.top, 8)
                        }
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
                VStack(alignment: .leading, spacing: 6) {
                    TextField("Your name", text: $name)
                        .textContentType(.name)
                        .submitLabel(.next)
                        .focused($focus, equals: .name)
                        .onSubmit { focus = .email }
                        .fieldStyle()
                    if showProblems && !nameOK {
                        problem("Add your name.")
                    }
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                TextField("Email", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.next)
                    .focused($focus, equals: .email)
                    .onSubmit { focus = .password }
                    .fieldStyle()
                // Said as soon as you move on from the email, or when you tap the button,
                // so a bad email never looks like a password problem.
                if !emailOK && (showProblems || (!trimmedEmail.isEmpty && focus != .email)) {
                    problem("Enter an email address like name@stanford.edu.")
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                SecureField("Password", text: $password)
                    // .newPassword lets the iPhone suggest a strong password and save it.
                    .textContentType(mode == .signUp ? .newPassword : .password)
                    .submitLabel(.go)
                    .focused($focus, equals: .password)
                    .onSubmit { submit() }
                    .fieldStyle()
                if mode == .signUp {
                    passwordRule
                } else if showProblems && password.isEmpty {
                    problem("Enter your password.")
                }
            }
        }
    }

    // MARK: Checking the fields

    private var trimmedEmail: String { email.trimmingCharacters(in: .whitespaces) }

    /// Something like name@school.edu: text, one @, and a dot in the part after it.
    private var emailOK: Bool {
        let parts = trimmedEmail.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, !trimmedEmail.contains(" ") else { return false }
        let domain = parts[1]
        return domain.contains(".") && !domain.hasPrefix(".") && !domain.hasSuffix(".")
    }

    /// Creating an account: long enough and not easy to guess (PasswordStrength.swift).
    private var strength: PasswordStrength.Verdict {
        PasswordStrength.check(password, minimum: AuthConfig.minimumPasswordLength, email: trimmedEmail, name: name)
    }

    private var passwordOK: Bool {
        mode == .signIn ? !password.isEmpty : strength.acceptable
    }

    private var nameOK: Bool {
        mode == .signIn || !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var canSubmit: Bool { emailOK && passwordOK && nameOK }

    /// "5 of 8 characters" while too short (red once you've tried to continue), then whether it's
    /// easy to guess, then a green check.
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
            } else if showProblems {
                Label("\(password.count) of \(needed) characters. Add \(needed - password.count) more.",
                      systemImage: "exclamationmark.circle")
                    .foregroundStyle(Theme.error)
            } else {
                Text(password.isEmpty ? "At least \(needed) characters." : "\(password.count) of \(needed) characters")
                    .foregroundStyle(Theme.ink2)
            }
        }
        .font(.footnote)
    }

    /// A message under a field that says what to fix.
    private func problem(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.circle")
            .font(.footnote)
            .foregroundStyle(Theme.error)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// What to fix first, read aloud by VoiceOver when the button is tapped too early.
    private var firstProblem: String {
        if !nameOK { return "Add your name." }
        if !emailOK { return "Enter an email address like name@stanford.edu." }
        if mode == .signUp {
            return strength.problem ?? "Your password needs at least \(AuthConfig.minimumPasswordLength) characters."
        }
        return "Enter your password."
    }

    /// "Continue with …" for each provider set up for this tier (none for now, #236), and email codes.
    /// These work in both Sign in and Create account: they do both.
    private var otherWays: some View {
        VStack(spacing: 12) {
            HStack {
                Rectangle().fill(Theme.border).frame(height: 1)
                Text("or").font(.footnote).foregroundStyle(Theme.ink2)
                Rectangle().fill(Theme.border).frame(height: 1)
            }
            .accessibilityHidden(true)
            ForEach(AppEnvironment.current.signInProviders) { provider in
                Button { continueWith(provider) } label: {
                    Label { Text("Continue with \(provider.name)") } icon: { ProviderIcon(provider: provider) }
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
                        .foregroundStyle(Theme.ink)
                }
                .disabled(working)
                .accessibilityHint("Opens \(provider.name)’s sign-in. New here? This creates your account too.")
            }
            Button { emailCode = true } label: {
                Label("Email me a sign-in code", systemImage: "envelope")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
                    .foregroundStyle(Theme.ink)
            }
            .disabled(working)
            .accessibilityHint("No password needed. New here? This creates your account too.")
        }
        .sheet(isPresented: $emailCode) { EmailCodeSheet(email: email) }
    }

    private func continueWith(_ provider: SignInProvider) {
        guard !working else { return }
        focus = nil
        error = nil
        working = true
        Task {
            do {
                try await auth.signIn(with: provider, using: webAuthenticationSession)
            } catch is CancellationError {
                // They closed the sign-in window: nothing to say.
            } catch {
                self.error = error.localizedDescription
            }
            working = false
        }
    }

    /// Fills in the shared demo account (Olivia's job search) and signs in.
    private func tryDemo() {
        email = AuthConfig.demoEmail
        password = AuthConfig.demoPassword
        submit()
    }

    private func submit() {
        guard !working else { return }
        guard canSubmit else {
            // Say what's missing, and move to the first field that needs fixing (VoiceOver goes there too).
            showProblems = true
            if !nameOK { focus = .name } else if !emailOK { focus = .email } else { focus = .password }
            AccessibilityNotification.Announcement(firstProblem).post()
            return
        }
        focus = nil
        error = nil
        working = true
        Task {
            do {
                if mode == .signIn {
                    try await auth.signIn(email: email, password: password)
                } else {
                    // Leaked in a data breach? Only part of the password's hash is sent.
                    if let breached = await PwnedPasswords.problem(password) {
                        self.error = breached
                        AccessibilityNotification.Announcement(breached).post()
                        focus = .password
                        working = false
                        return
                    }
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

/// "Email me a sign-in code": type your email, get a 6-digit code, type it in. No password.
private struct EmailCodeSheet: View {
    @State var email: String
    @Environment(AuthModel.self) private var auth
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var sent = false
    @State private var working = false
    @State private var error: String?

    private var emailOK: Bool {
        let parts = email.trimmingCharacters(in: .whitespaces).split(separator: "@", omittingEmptySubsequences: false)
        return parts.count == 2 && !parts[0].isEmpty && parts[1].contains(".") && !email.contains(" ")
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(sent
                     ? "We sent a 6-digit code to \(email). It can take a minute; check your spam folder too."
                     : "No password needed. We’ll email you a code to sign in, or to create your account if you’re new.")
                    .fixedSize(horizontal: false, vertical: true)
                if !sent {
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(14)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
                } else {
                    TextField("6-digit code", text: $code)
                        .textContentType(.oneTimeCode)
                        .keyboardType(.numberPad)
                        .padding(14)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
                }
                if let error {
                    Label(error, systemImage: "exclamationmark.circle")
                        .font(.subheadline)
                        .foregroundStyle(Theme.error)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button(action: next) {
                    Group {
                        if working { ProgressView().tint(Theme.onAccent) } else { Text(sent ? "Sign in" : "Send code") }
                    }
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.agent, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(Theme.onAccent)
                }
                .disabled(working || (sent ? code.filter(\.isNumber).count < 6 : !emailOK))
                if sent {
                    Button("Send a new code") { sent = false; code = "" }
                        .font(.subheadline)
                        .frame(minHeight: 44)
                }
                Spacer()
            }
            .padding(24)
            .background(Theme.background)
            .foregroundStyle(Theme.ink)
            .navigationTitle("Sign in with a code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }

    private func next() {
        guard !working else { return }
        error = nil
        working = true
        Task {
            do {
                if sent {
                    try await auth.signIn(email: email, code: code)
                    dismiss()
                } else {
                    try await auth.sendEmailCode(to: email)
                    sent = true
                }
            } catch {
                self.error = error.localizedDescription
            }
            working = false
        }
    }
}

import AuthenticationServices
import SwiftUI

// "Ways to sign in" on Profile's Account card (#150): which sign-in methods this account has, and
// "Disconnect" for a provider. There's no "Connect Google" button here any more (#196); people still
// sign in with Google from the sign-in screen (SignInView.swift), and AuthModel.connect is kept for
// if it comes back.
//
// Your password can't be removed, because it unlocks your encrypted data on a new phone
// (UnlockDataView.swift).

struct SignInMethodsView: View {
    @Environment(AuthModel.self) private var auth
    @Environment(CareerStore.self) private var store

    @State private var methods: [String]?
    @State private var checked = false
    @State private var working = false
    @State private var problem: String?
    @State private var removing: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Ways to sign in")
                .font(.caption.bold())
                .foregroundStyle(Theme.ink2)
            if let methods {
                if methods.isEmpty {
                    row(symbol: "envelope", name: "Codes sent to your email", provider: nil, removable: nil)
                }
                ForEach(methods, id: \.self) { method in
                    row(symbol: Self.symbol(for: method), name: Self.name(for: method), provider: SignInProvider(rawValue: method),
                        removable: method != "credential" && methods.count > 1 ? method : nil)
                }
                if store.isDemoAccount {
                    Text("The demo account signs in with its password only.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
            } else if checked {
                Text("Couldn’t check your sign-in methods right now.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            } else {
                ProgressView()
                    .accessibilityLabel("Checking your sign-in methods")
            }
            if let problem {
                Label(problem, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.error)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .task { await load() }
        .confirmationDialog(removing.map { "Disconnect \(Self.name(for: $0))?" } ?? "",
                            isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                            titleVisibility: .visible) {
            if let method = removing {
                Button("Disconnect", role: .destructive) { Task { await disconnect(method) } }
            }
        } message: {
            Text("You can still sign in with your other methods.")
        }
    }

    private func row(symbol: String, name: String, provider: SignInProvider?, removable: String?) -> some View {
        HStack {
            if let provider, provider.logo != nil {
                Label { Text(name) } icon: { ProviderIcon(provider: provider) }
            } else {
                Label(name, systemImage: symbol)
            }
            Spacer()
            if let removable {
                Button("Disconnect") { removing = removable }
                    .font(.footnote.weight(.semibold))
                    .frame(minHeight: 44)
                    .disabled(working)
            }
        }
    }

    private func load() async {
        methods = await auth.signInMethods()
        checked = true
    }

    private func disconnect(_ method: String) async {
        working = true
        problem = nil
        defer { working = false }
        do {
            try await auth.disconnect(method)
        } catch {
            problem = error.localizedDescription
        }
        await load()
    }

    static func name(for method: String) -> String {
        if method == "credential" { return "Email and password" }
        return SignInProvider(rawValue: method)?.name ?? method.capitalized
    }

    static func symbol(for method: String) -> String {
        if method == "credential" { return "key" }
        return SignInProvider(rawValue: method)?.symbol ?? "person.badge.key"
    }
}

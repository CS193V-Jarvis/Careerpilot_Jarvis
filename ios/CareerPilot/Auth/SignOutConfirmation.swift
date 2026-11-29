import SwiftUI

// "Sign out of Career Pilot?", shared by every place that offers Sign out: the ⋯ menu on Home, the
// account menu at the top of Profile and the Account card at the bottom of Profile.
// Signing out goes back to the Sign in / Create account screen (CareerPilotApp shows SignInView
// whenever no one is signed in).

private struct SignOutConfirmation: ViewModifier {
    @Binding var isPresented: Bool
    @Environment(AuthModel.self) private var auth

    func body(content: Content) -> some View {
        content
            .confirmationDialog("Sign out of Career Pilot?", isPresented: $isPresented,
                                titleVisibility: .visible) {
                Button("Sign out", role: .destructive) {
                    Task { await auth.signOut() }
                }
            } message: {
                Text("Your data stays saved on this phone for when you sign back in.")
            }
    }
}

extension View {
    /// Asks "Sign out of Career Pilot?" while `isPresented` is true, and signs out if they confirm.
    func signOutConfirmation(isPresented: Binding<Bool>) -> some View {
        modifier(SignOutConfirmation(isPresented: isPresented))
    }
}

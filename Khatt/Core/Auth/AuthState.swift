import Foundation

/// Represents the current authentication and identity state of the app.
public enum AuthState: Equatable, Sendable {
    case loading
    case unauthenticated
    case authenticated(userId: String, email: String?, fullName: String?)
    case guest

    public var isAuthenticated: Bool {
        if case .authenticated = self { return true }
        return false
    }

    public var isGuest: Bool {
        if case .guest = self { return true }
        return false
    }

    public var userId: String? {
        if case let .authenticated(id, _, _) = self { return id }
        return nil
    }

    public var displayTitle: String {
        switch self {
        case .loading:
            return "Loading..."
        case .unauthenticated:
            return "Not Signed In"
        case let .authenticated(_, email, fullName):
            if let fullName, !fullName.isEmpty {
                return fullName
            } else if let email, !email.isEmpty {
                return email
            }
            return "Apple Account"
        case .guest:
            return "Local Guest"
        }
    }
}

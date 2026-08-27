import Foundation
import Supabase

@MainActor
final class PremiumServerEntitlementClient {
    static let shared = PremiumServerEntitlementClient()

    private let supabase: SupabaseManager

    init(supabase: SupabaseManager = .shared) {
        self.supabase = supabase
    }

    func verify(
        signedTransactionInfo: String,
        signedRenewalInfo: String? = nil
    ) async throws -> PremiumEntitlementState {
        _ = try supabase.requireUserId()

        let request = StoreKitEntitlementRequest(
            signedTransactionInfo: signedTransactionInfo,
            signedRenewalInfo: signedRenewalInfo
        )
        let response: StoreKitEntitlementResponse = try await supabase.client.functions.invoke(
            "storekit-entitlement",
            options: FunctionInvokeOptions(body: request)
        )

        guard response.success else {
            throw PremiumServerEntitlementError.rejected
        }

        return try response.entitlementState()
    }

    func fetchCurrentEntitlement() async throws -> PremiumEntitlementState {
        let userId = try supabase.requireUserId()
        let rows: [PremiumEntitlementRow] = try await supabase.client
            .from("premium_entitlements")
            .select("product_id,state,expires_at,last_event_at")
            .eq("user_id", value: userId.uuidString)
            .order("last_event_at", ascending: false)
            .execute()
            .value

        let states = try rows.map { try $0.entitlementState() }
        return states.max(
            by: {
                PremiumEntitlementProjection.priority($0) <
                    PremiumEntitlementProjection.priority($1)
            }
        ) ?? .free
    }
}

private struct StoreKitEntitlementRequest: Encodable {
    let signedTransactionInfo: String
    let signedRenewalInfo: String?
}

private struct StoreKitEntitlementResponse: Decodable {
    let success: Bool
    let state: String?
    let productId: String?
    let expiresAt: String?

    func entitlementState() throws -> PremiumEntitlementState {
        try PremiumEntitlementProjection.state(
            rawState: state,
            productId: productId,
            expiresAt: expiresAt
        )
    }
}

private struct PremiumEntitlementRow: Decodable {
    let productId: String
    let state: String
    let expiresAt: String
    let lastEventAt: String

    enum CodingKeys: String, CodingKey {
        case productId = "product_id"
        case state
        case expiresAt = "expires_at"
        case lastEventAt = "last_event_at"
    }

    func entitlementState() throws -> PremiumEntitlementState {
        _ = lastEventAt
        return try PremiumEntitlementProjection.state(
            rawState: state,
            productId: productId,
            expiresAt: expiresAt
        )
    }
}

private enum PremiumEntitlementProjection {
    static func state(
        rawState: String?,
        productId: String?,
        expiresAt: String?
    ) throws -> PremiumEntitlementState {
        guard let rawState else {
            throw PremiumServerEntitlementError.invalidResponse
        }

        let expiration = try expirationDate(expiresAt)
        if (rawState == "active" || rawState == "grace_period"),
           let expiration,
           expiration <= Date() {
            return .expired
        }

        switch rawState {
        case "free":
            return .free
        case "active":
            return .active(
                productId: try requiredProductId(productId),
                expiration: expiration
            )
        case "grace_period":
            return .gracePeriod(
                productId: try requiredProductId(productId),
                expiration: expiration
            )
        case "billing_retry":
            return .billingRetry(
                productId: try requiredProductId(productId),
                expiration: expiration
            )
        case "expired":
            return .expired
        case "revoked":
            return .revoked
        default:
            throw PremiumServerEntitlementError.invalidResponse
        }
    }

    static func priority(_ state: PremiumEntitlementState) -> Int {
        switch state {
        case .active: return 10
        case .gracePeriod: return 9
        case .billingRetry: return 8
        case .expired: return 7
        case .revoked: return 6
        case .verificationFailed: return 5
        case .unavailable: return 4
        case .pending: return 3
        case .purchasing: return 2
        case .loading: return 1
        case .free: return 0
        }
    }

    private static func requiredProductId(_ productId: String?) throws -> String {
        guard let productId, !productId.isEmpty else {
            throw PremiumServerEntitlementError.invalidResponse
        }
        return productId
    }

    private static func expirationDate(_ expiresAt: String?) throws -> Date? {
        guard let expiresAt, !expiresAt.isEmpty else { return nil }

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: expiresAt) {
            return date
        }

        formatter.formatOptions = [.withInternetDateTime]
        guard let date = formatter.date(from: expiresAt) else {
            throw PremiumServerEntitlementError.invalidResponse
        }
        return date
    }
}

enum PremiumServerEntitlementError: LocalizedError {
    case rejected
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .rejected:
            return "The purchase could not be confirmed for this account."
        case .invalidResponse:
            return "Premium status could not be read."
        }
    }
}

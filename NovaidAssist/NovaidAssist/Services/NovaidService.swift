// NovaidService.swift
// NovaidAssist — Connects to the Novaid Qatar MVP backend API.

import Foundation

// MARK: - Models

struct EmergencySession: Codable {
    let id: String
    let token: String
    let status: String
    let callerLat: Double
    let callerLng: Double
    let livekitRoom: String?
    let initiatedAt: String
    let emergencyType: String?
    let severity: String?
}

struct EmergencyCallResponse: Codable {
    let session: EmergencySession
    let responder: ResponderInfo?
    let livekit: LiveKitInfo?
    let message: String?
    let emergencyNumber: String?
}

struct ResponderInfo: Codable {
    let id: String
    let name: String
    let distanceKm: Double
}

struct LiveKitInfo: Codable {
    let room: String
    let token: String
    let wsUrl: String
}

struct AcceptResponse: Codable {
    let session: EmergencySession
    let livekit: LiveKitInfo
}

// MARK: - NovaidService

@MainActor
class NovaidService: ObservableObject {

    static let shared = NovaidService()

    // For local dev on simulator: use localhost
    // For physical device on same WiFi: set NOVAID_API_URL env var to http://YOUR_MAC_IP:3000
    var baseURL: String {
        ProcessInfo.processInfo.environment["NOVAID_API_URL"] ?? "http://localhost:3000"
    }

    @Published var currentSession: EmergencySession?
    @Published var matchedResponder: ResponderInfo?
    @Published var livekitInfo: LiveKitInfo?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var noResponderAvailable = false

    // MARK: - User: Press "Call Emergency"
    func callEmergency(lat: Double, lng: Double,
                       emergencyType: String = "unknown",
                       severity: String = "unknown") async -> LiveKitInfo? {
        isLoading = true
        errorMessage = nil
        noResponderAvailable = false
        let body: [String: Any] = ["lat": lat, "lng": lng,
                                    "emergencyType": emergencyType, "severity": severity]
        do {
            let response: EmergencyCallResponse = try await post(path: "/api/v1/emergency/call", body: body)
            currentSession = response.session
            if response.responder == nil {
                noResponderAvailable = true
                isLoading = false
                return nil
            }
            matchedResponder = response.responder
            livekitInfo = response.livekit
            isLoading = false
            return response.livekit
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
            return nil
        }
    }

    // MARK: - Responder: Accept incoming emergency
    func acceptEmergency(sessionId: String) async -> LiveKitInfo? {
        do {
            let response: AcceptResponse = try await post(
                path: "/api/v1/emergency/\(sessionId)/accept", body: [:])
            currentSession = response.session
            livekitInfo = response.livekit
            return response.livekit
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    // MARK: - Close session
    func closeSession() async {
        guard let id = currentSession?.id else { return }
        try? await delete(path: "/api/v1/emergency/\(id)")
        currentSession = nil; livekitInfo = nil; matchedResponder = nil
    }

    // MARK: - Register as responder
    func registerResponder(userId: String, name: String, lat: Double, lng: Double,
                           pushTokenApns: String? = nil) async {
        var body: [String: Any] = ["userId": userId, "name": name, "lat": lat, "lng": lng]
        if let t = pushTokenApns { body["pushTokenApns"] = t }
        struct R: Codable {}
        _ = try? await post(path: "/api/v1/responder/register", body: body) as R
    }

    // MARK: - Update responder status
    func goOnline(lat: Double, lng: Double) async {
        struct R: Codable {}
        _ = try? await patch(path: "/api/v1/responder/status",
                              body: ["status": "AVAILABLE", "lat": lat, "lng": lng]) as R
    }

    func goOffline() async {
        struct R: Codable {}
        _ = try? await patch(path: "/api/v1/responder/status", body: ["status": "OFFLINE"]) as R
    }

    // MARK: - Health check
    func healthCheck() async -> Bool {
        struct H: Codable { let status: String }
        return (try? await get(path: "/health") as H)?.status == "ok"
    }

    // MARK: - HTTP Helpers
    private func post<T: Codable>(path: String, body: [String: Any]) async throws -> T {
        var req = URLRequest(url: URL(string: baseURL + path)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        req.timeoutInterval = 15
        let (data, resp) = try await URLSession.shared.data(for: req)
        try validateResponse(resp, data: data)
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func patch<T: Codable>(path: String, body: [String: Any]) async throws -> T {
        var req = URLRequest(url: URL(string: baseURL + path)!)
        req.httpMethod = "PATCH"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        req.timeoutInterval = 15
        let (data, resp) = try await URLSession.shared.data(for: req)
        try validateResponse(resp, data: data)
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func get<T: Codable>(path: String) async throws -> T {
        var req = URLRequest(url: URL(string: baseURL + path)!)
        req.timeoutInterval = 15
        let (data, resp) = try await URLSession.shared.data(for: req)
        try validateResponse(resp, data: data)
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func delete(path: String) async throws {
        var req = URLRequest(url: URL(string: baseURL + path)!)
        req.httpMethod = "DELETE"; req.timeoutInterval = 15
        _ = try await URLSession.shared.data(for: req)
    }

    private func validateResponse(_ response: URLResponse, data: Data?) throws {
        guard let http = response as? HTTPURLResponse, http.statusCode >= 400 else { return }
        let msg = data.flatMap { try? JSONDecoder().decode([String: String].self, from: $0) }?["error"]
                  ?? "HTTP \(http.statusCode)"
        throw NSError(domain: "NovaidAPI", code: http.statusCode,
                      userInfo: [NSLocalizedDescriptionKey: msg])
    }
}

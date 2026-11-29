import ActivityKit
import Foundation

enum TrainLiveActivityPayloadKey {
    static let ticketId = "ticketId"
    static let trainNumber = "trainNumber"
    static let operatorName = "operatorName"
    static let originCode = "originCode"
    static let destinationCode = "destinationCode"
    static let departureTime = "departureTime"
    static let arrivalTime = "arrivalTime"
    static let platform = "platform"
    static let coach = "coach"
    static let seat = "seat"
    static let progress = "progress"
    static let statusText = "statusText"
}

struct LiveActivitiesAppAttributes: ActivityAttributes, Identifiable {
    public typealias LiveDeliveryData = ContentState

    public struct ContentState: Codable, Hashable {
        var appGroupId: String
        var payload: [String: String]

        init(appGroupId: String, payload: [String: Any]) {
            self.appGroupId = appGroupId
            self.payload = payload.mapValues { String(describing: $0) }
        }

        static func == (lhs: ContentState, rhs: ContentState) -> Bool {
            lhs.appGroupId == rhs.appGroupId && lhs.payload == rhs.payload
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(appGroupId)
            for key in payload.keys.sorted() {
                hasher.combine(key)
                hasher.combine(payload[key])
            }
        }
    }

    var id = UUID()
}

extension LiveActivitiesAppAttributes {
    func prefixedKey(_ key: String) -> String {
        "\(id.uuidString)_\(key)"
    }
}

// The package requires the serialized ActivityAttributes type name above.
typealias TrainActivityAttributes = LiveActivitiesAppAttributes

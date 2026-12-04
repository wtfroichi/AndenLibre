import SwiftUI
import WidgetKit

private struct DynamicCodingKeys: CodingKey {
    var stringValue: String
    var intValue: Int?

    init?(stringValue: String) {
        self.stringValue = stringValue
        intValue = nil
    }

    init?(intValue: Int) {
        self.stringValue = "\(intValue)"
        self.intValue = intValue
    }
}

private struct CachedDeparture: Codable, Identifiable {
    let payloadID: String?
    let scheduledTime: String
    let trainType: String
    let trainNumber: String
    let destination: String
    let `operator`: String
    let platform: String?
    let delayMinutes: Int?

    enum CodingKeys: String, CodingKey {
        case payloadID = "id"
        case scheduledTime
        case trainType
        case trainNumber
        case destination
        case `operator`
        case platform
        case delayMinutes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DynamicCodingKeys.self)

        payloadID = Self.decodeString(container, keys: ["id", "payloadId", "payload_id"])
        scheduledTime = Self.decodeString(container, keys: [
            "scheduledTime", "scheduled_time", "departureTime", "departure_time", "time"
        ]) ?? ""
        trainType = Self.decodeString(container, keys: [
            "trainType", "train_type", "service", "category", "trainCategory"
        ]) ?? ""
        trainNumber = Self.decodeString(container, keys: [
            "trainNumber", "train_number", "number", "train"
        ]) ?? ""
        destination = Self.decodeString(container, keys: [
            "destination", "destinationName", "destination_name", "headsign"
        ]) ?? ""
        `operator` = Self.decodeString(container, keys: [
            "operator", "serviceBrand", "service_brand", "operatorName", "operator_name"
        ]) ?? ""
        platform = Self.decodeString(container, keys: [
            "platform", "track", "platformName", "platform_name"
        ])
        delayMinutes = Self.decodeInt(container, keys: [
            "delayMinutes", "delay_minutes", "delay"
        ])
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(payloadID, forKey: .payloadID)
        try container.encode(scheduledTime, forKey: .scheduledTime)
        try container.encode(trainType, forKey: .trainType)
        try container.encode(trainNumber, forKey: .trainNumber)
        try container.encode(destination, forKey: .destination)
        try container.encode(`operator`, forKey: .operator)
        try container.encodeIfPresent(platform, forKey: .platform)
        try container.encodeIfPresent(delayMinutes, forKey: .delayMinutes)
    }

    private static func decodeString(
        _ container: KeyedDecodingContainer<DynamicCodingKeys>,
        keys: [String]
    ) -> String? {
        for key in keys {
            guard let codingKey = DynamicCodingKeys(stringValue: key) else { continue }
            if let value = try? container.decode(String.self, forKey: codingKey),
               !value.isEmpty {
                return value
            }
            if let value = try? container.decode(Int.self, forKey: codingKey) {
                return String(value)
            }
        }
        return nil
    }

    private static func decodeInt(
        _ container: KeyedDecodingContainer<DynamicCodingKeys>,
        keys: [String]
    ) -> Int? {
        for key in keys {
            guard let codingKey = DynamicCodingKeys(stringValue: key) else { continue }
            if let value = try? container.decode(Int.self, forKey: codingKey) {
                return value
            }
            if let value = try? container.decode(String.self, forKey: codingKey),
               let parsed = Int(value) {
                return parsed
            }
        }
        return nil
    }

    var stableID: String { payloadID ?? "\(scheduledTime)-\(trainNumber)" }
    var clockTime: String? {
        guard let range = scheduledTime.range(
            of: #"\d{1,2}:\d{2}"#,
            options: .regularExpression
        ) else { return nil }
        let value = String(scheduledTime[range])
        let parts = value.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2, parts[0] < 24, parts[1] < 60 else { return nil }
        return String(format: "%02d:%02d", parts[0], parts[1])
    }
    var minutesAfterMidnight: Int? {
        guard let clockTime else { return nil }
        let parts = clockTime.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        return parts[0] * 60 + parts[1]
    }
    var displayTime: String { clockTime ?? scheduledTime }
    var serviceLabel: String {
        let service = trainType.trimmingCharacters(in: .whitespacesAndNewlines)
        if `operator`.lowercased().hasPrefix("renfe") {
            let clean = service.range(of: #"^\d+$"#, options: .regularExpression) == nil
            return clean && !service.isEmpty ? "RENFE \(service)" : "RENFE"
        }
        return `operator`.uppercased()
    }

    var platformLabel: String {
        guard let platform else { return "Vía —" }
        let value = platform.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty,
              !["0", "00", "-", "--", "—", "null", "por asignar"]
                .contains(value.lowercased()),
              Double(value).map({ $0 > 0 }) ?? true else {
            return "Vía —"
        }
        return "Vía \(value)"
    }

    var serviceColor: Color {
        let value = serviceLabel.uppercased()
        if value.contains("CERCAN") { return Color(red: 0.0, green: 0.48, blue: 0.31) }
        if value.contains("OUIGO") { return Color(red: 0.90, green: 0.0, blue: 0.49) }
        if value.contains("IRYO") { return Color(red: 0.78, green: 0.06, blue: 0.18) }
        if value.contains("AVE") || value.contains("AVANT") || value.contains("AVLO") {
            return Color(red: 0.51, green: 0.0, blue: 0.40)
        }
        return Color(red: 0.43, green: 0.11, blue: 0.36)
    }

    var id: String { stableID }
}

private struct StationBoardResponse: Decodable {
    let items: [CachedDeparture]

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DynamicCodingKeys.self)
        var decodedItems: [CachedDeparture]?
        for key in ["departures", "items", "trains", "data"] {
            if let keyContainer = DynamicCodingKeys(stringValue: key),
               let list = try? container.decode([CachedDeparture].self, forKey: keyContainer) {
                decodedItems = list
                break
            }
        }
        if decodedItems == nil,
           let payloadKey = DynamicCodingKeys(stringValue: "payload"),
           let payload = try? container.decode(StationBoardResponse.self, forKey: payloadKey) {
            decodedItems = payload.items
        }
        items = decodedItems ?? []
    }
}

private func fetchCachedREST(
    baseURL: String,
    anonKey: String,
    stationCode: String,
    completion: @escaping (Data?) -> Void
) {
    guard let encodedCode = stationCode.addingPercentEncoding(
        withAllowedCharacters: .urlQueryAllowed
    ), let url = URL(
        string: "\(baseURL)/rest/v1/station_boards_cache?station_code=eq.\(encodedCode)&direction=eq.departures&select=payload"
    ) else {
        completion(nil)
        return
    }

    var request = URLRequest(url: url, timeoutInterval: 8)
    request.setValue(anonKey, forHTTPHeaderField: "apikey")
    request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    URLSession.shared.dataTask(with: request) { data, response, _ in
        guard let data,
              (response as? HTTPURLResponse)?.statusCode == 200,
              let rows = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
              let payload = rows.first?["payload"] else {
            completion(nil)
            return
        }
        guard JSONSerialization.isValidJSONObject(payload),
              let payloadData = try? JSONSerialization.data(withJSONObject: payload) else {
            completion(nil)
            return
        }
        completion(payloadData)
    }.resume()
}

private struct StationDeparturesEntry: TimelineEntry {
    let date: Date
    let stationCode: String
    let stationName: String
    let departures: [CachedDeparture]
}

private struct StationDeparturesProvider: TimelineProvider {
    func placeholder(in context: Context) -> StationDeparturesEntry {
        StationDeparturesEntry(
            date: Date(),
            stationCode: "",
            stationName: "Estación",
            departures: []
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (StationDeparturesEntry) -> Void) {
        completion(readEntry(defaults: UserDefaults(suiteName: "group.com.rprieto.andenlibre")))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StationDeparturesEntry>) -> Void) {
        let defaults = UserDefaults(suiteName: "group.com.rprieto.andenlibre")
        let cached = readEntry(defaults: defaults)
        guard let defaults else {
            completion(timeline(for: cached))
            return
        }
        let station = selectedStation(defaults: defaults)
        let baseURL = defaults.string(forKey: "widget_supabase_url")
            ?? "https://tzfmyfyecfzanjokeugy.supabase.co"
        let anonKey = defaults.string(forKey: "widget_supabase_anon_key")
            ?? "sb_publishable_inw5P8_x_530ztDwY7xnGg_gqlDCjrU"

        fetchDepartures(
            baseURL: baseURL,
            anonKey: anonKey,
            stationCode: station.code
        ) { data in
            guard let data,
                  let board = try? JSONDecoder().decode(StationBoardResponse.self, from: data),
                  let encoded = try? JSONEncoder().encode(board.items),
                  let json = String(data: encoded, encoding: .utf8) else {
                completion(timeline(for: cached))
                return
            }
            defaults.set(json, forKey: "stationDeparturesJSON.\(station.code)")
            defaults.set(json, forKey: "widget_board_\(station.code)")
            defaults.set(
                ISO8601DateFormatter().string(from: Date()),
                forKey: "stationDeparturesUpdatedAt.\(station.code)"
            )
            completion(timeline(for: readEntry(defaults: defaults)))
        }
    }

    private func fetchDepartures(
        baseURL: String,
        anonKey: String,
        stationCode: String,
        completion: @escaping (Data?) -> Void
    ) {
        let cleanBaseURL = baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let functionURL = URL(string: "\(cleanBaseURL)/functions/v1/adif-board") else {
            completion(nil)
            return
        }

        var request = URLRequest(url: functionURL, timeoutInterval: 8)
        request.httpMethod = "POST"
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(
            withJSONObject: ["stationCode": stationCode, "direction": "departures"],
            options: []
        )

        URLSession.shared.dataTask(with: request) { data, response, _ in
            if let data,
               (response as? HTTPURLResponse)?.statusCode == 200 {
                completion(data)
                return
            }
            fetchCachedREST(
                baseURL: cleanBaseURL,
                anonKey: anonKey,
                stationCode: stationCode,
                completion: completion
            )
        }.resume()
    }

    private func timeline(for entry: StationDeparturesEntry) -> Timeline<StationDeparturesEntry> {
        Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(5 * 60)))
    }

    private func selectedStation(defaults: UserDefaults) -> (code: String, name: String) {
        switch defaults.string(forKey: "widget_station_mode") ?? "nearest" {
        case "custom":
            return (
                defaults.string(forKey: "widget_custom_station_code") ?? "22100",
                defaults.string(forKey: "widget_custom_station_name") ?? "Ourense"
            )
        case "default":
            return (
                defaults.string(forKey: "defaultStationCode") ?? "22100",
                defaults.string(forKey: "defaultStationName") ?? "Ourense"
            )
        default:
            return (
                defaults.string(forKey: "widget_nearest_station_code") ??
                    defaults.string(forKey: "defaultStationCode") ?? "22100",
                defaults.string(forKey: "widget_nearest_station_name") ??
                    defaults.string(forKey: "defaultStationName") ?? "Ourense"
            )
        }
    }

    private func readEntry(defaults: UserDefaults?) -> StationDeparturesEntry {
        let station = defaults.map { selectedStation(defaults: $0) }
        let stationCode = station?.code ?? "22100"
        let stationName = station?.name ?? "Ourense"
        let json = defaults?.string(forKey: "widget_board_\(stationCode)")
            ?? defaults?.string(forKey: "stationDeparturesJSON.\(stationCode)")
            ?? "[]"
        let decoded = (try? JSONDecoder().decode([CachedDeparture].self, from: Data(json.utf8))) ?? []
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "HH:mm"
        let currentParts = formatter.string(from: Date()).split(separator: ":").compactMap { Int($0) }
        let currentMinutes = currentParts.count == 2
            ? currentParts[0] * 60 + currentParts[1]
            : 0
        let upcoming = decoded
            .filter { $0.minutesAfterMidnight != nil }
            .sorted {
                let left = (($0.minutesAfterMidnight ?? 0) - currentMinutes + 1440) % 1440
                let right = (($1.minutesAfterMidnight ?? 0) - currentMinutes + 1440) % 1440
                return left < right
            }
        return StationDeparturesEntry(
            date: Date(),
            stationCode: stationCode,
            stationName: stationName,
            departures: upcoming
        )
    }
}

struct StationDeparturesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: "StationDeparturesWidget",
            provider: StationDeparturesProvider()
        ) { entry in
            StationDeparturesWidgetView(entry: entry)
        }
        .configurationDisplayName("Saídas en tempo real · AndénLibre")
        .description("Próximas saídas da estación seleccionada.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private struct StationDeparturesWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StationDeparturesEntry

    private var visibleDepartures: [CachedDeparture] {
        switch family {
        case .systemLarge:
            return Array(entry.departures.prefix(6))
        case .systemMedium:
            return Array(entry.departures.prefix(4))
        default:
            return Array(entry.departures.prefix(3))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: family == .systemLarge ? 3 : (family == .systemMedium ? 5 : 8)) {
            HStack(spacing: 6) {
                Image(systemName: "tram.fill")
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 1) {
                    Text("SAÍDAS")
                        .font(.system(size: 9, weight: .heavy, design: .rounded))
                        .foregroundStyle(.secondary)
                    Text(entry.stationName)
                        .font(.system(size: family == .systemSmall ? 12 : (family == .systemLarge ? 16 : 14), weight: .bold))
                        .lineLimit(family == .systemLarge ? 2 : 1)
                        .minimumScaleFactor(0.82)
                        .foregroundStyle(.primary)
                }
                Spacer(minLength: 0)
            }

            if visibleDepartures.isEmpty {
                Spacer(minLength: 0)
                Text("Sen saídas dispoñibles")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 0)
            } else {
                ForEach(visibleDepartures) { departure in
                    departureRow(departure)
                }
                Spacer(minLength: 0)
            }
        }
        .padding(12)
        .containerBackground(.fill.tertiary, for: .widget)
        .background {
            if #available(iOS 26.0, *) {
                RoundedRectangle(cornerRadius: 20)
                    .fill(.clear)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20))
            } else {
                RoundedRectangle(cornerRadius: 20)
                    .fill(.thinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(.white.opacity(0.65), lineWidth: 1)
                    }
            }
        }
    }

    @ViewBuilder
    private func departureRow(_ departure: CachedDeparture) -> some View {
        let isLarge = family == .systemLarge
        let rowSpacing: CGFloat = isLarge ? 5 : 7
        let timeSize: CGFloat = isLarge ? 18 : 15
        let destinationSize: CGFloat = isLarge ? 11 : 9

        HStack(spacing: rowSpacing) {
            Text(departure.displayTime)
                .font(.system(size: timeSize, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(.primary)
                .fixedSize()
            if let delay = departure.delayMinutes, delay > 0 {
                Text("+\(delay)′")
                    .font(.system(size: 8, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(Color.orange)
                    .fixedSize()
            }
            VStack(alignment: .leading, spacing: isLarge ? 1 : 2) {
                Text(departure.serviceLabel)
                    .font(.system(size: isLarge ? 9 : 8, weight: .heavy))
                    .lineLimit(family == .systemSmall ? 2 : 1)
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(departure.serviceColor)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(departure.serviceColor.opacity(0.12), in: Capsule())
                    .widgetAccentable()
                if family != .systemSmall {
                    Text(departure.trainNumber)
                        .font(.system(size: isLarge ? 10 : 9, weight: .semibold, design: .rounded).monospacedDigit())
                        .lineLimit(1)
                        .foregroundStyle(.secondary)
                }
                Text(departure.destination)
                    .font(.system(size: destinationSize, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Text(departure.platformLabel)
                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 5)
                .padding(.vertical, 3)
                .foregroundStyle(.primary)
                .overlay {
                    Capsule()
                        .stroke(.primary.opacity(0.25), lineWidth: 0.7)
                }
        }
    }
}

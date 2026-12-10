import Foundation

/// Untyped JSON. InnerTube responses are deep and change often, so screens read only the few
/// fields they need instead of mirroring the whole schema in Decodable types.
nonisolated enum JSONValue: Decodable, Sendable {
    case object([String: JSONValue])
    case array([JSONValue])
    case string(String)
    case number(Double)
    case bool(Bool)
    case null

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([String: JSONValue].self) {
            self = .object(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else {
            self = .number(try container.decode(Double.self))
        }
    }

    /// Missing keys and wrong types give `.null`, so paths can be chained without checks.
    subscript(key: String) -> JSONValue {
        if case .object(let object) = self { object[key] ?? .null } else { .null }
    }

    subscript(index: Int) -> JSONValue {
        if case .array(let array) = self, array.indices.contains(index) { array[index] } else { .null }
    }

    var string: String? {
        if case .string(let value) = self { value } else { nil }
    }

    var bool: Bool? {
        if case .bool(let value) = self { value } else { nil }
    }

    var isNull: Bool {
        if case .null = self { true } else { false }
    }

    var array: [JSONValue] {
        if case .array(let value) = self { value } else { [] }
    }

    /// InnerTube text: `simpleText`, `runs` or the `content` of view models.
    var text: String? {
        if let simple = self["simpleText"].string { return simple }
        if let content = self["content"].string { return content }
        let runs = self["runs"].array.compactMap { $0["text"].string }
        return runs.isEmpty ? nil : runs.joined()
    }

    /// Visits every key depth-first. When `visit` returns true the value is consumed
    /// and its children are not visited.
    func walk(_ visit: (_ key: String, _ value: JSONValue) -> Bool) {
        switch self {
        case .object(let object):
            for (key, value) in object where !visit(key, value) {
                value.walk(visit)
            }
        case .array(let array):
            for value in array {
                value.walk(visit)
            }
        default:
            break
        }
    }

    /// The first value stored under `key` anywhere inside.
    func first(_ key: String) -> JSONValue? {
        var found: JSONValue?
        walk { currentKey, value in
            if found != nil { return true }
            if currentKey == key { found = value; return true }
            return false
        }
        return found
    }
}

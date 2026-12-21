import Foundation

/// 任意 JSON 值，用于结构不固定的 RPC 结果。
enum JSONValue: Codable, Hashable, Sendable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else {
            self = .object(try container.decode([String: JSONValue].self))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case let .bool(value): try container.encode(value)
        case let .number(value): try container.encode(value)
        case let .string(value): try container.encode(value)
        case let .array(value): try container.encode(value)
        case let .object(value): try container.encode(value)
        }
    }

    subscript(key: String) -> JSONValue? {
        if case let .object(object) = self { return object[key] }
        return nil
    }

    subscript(index: Int) -> JSONValue? {
        if case let .array(array) = self, array.indices.contains(index) { return array[index] }
        return nil
    }

    var string: String? {
        switch self {
        case let .string(value): return value
        case let .number(value):
            if value.isFinite, abs(value) < 1e15, value == value.rounded() { return String(Int64(value)) }
            return String(value)
        case let .bool(value): return value ? "true" : "false"
        default: return nil
        }
    }

    var double: Double? {
        switch self {
        case let .number(value): return value
        case let .string(value): return Double(value)
        case let .bool(value): return value ? 1 : 0
        default: return nil
        }
    }

    var int: Int? { double.map { Int($0) } }
    var bool: Bool? {
        switch self {
        case let .bool(value): return value
        case let .number(value): return value != 0
        case let .string(value): return value == "true" || value == "1"
        default: return nil
        }
    }

    var array: [JSONValue]? { if case let .array(value) = self { return value } else { return nil } }
    var object: [String: JSONValue]? { if case let .object(value) = self { return value } else { return nil } }
    var isNull: Bool { if case .null = self { return true } else { return false } }

    /// 转成 JSONSerialization 可用的对象（用于把结果再作为参数发回去）。
    var anyValue: Any {
        switch self {
        case .null: return NSNull()
        case let .bool(value): return value
        case let .number(value): return value
        case let .string(value): return value
        case let .array(value): return value.map(\.anyValue)
        case let .object(value): return value.mapValues(\.anyValue)
        }
    }

    func decode<T: Decodable>(_ type: T.Type) throws -> T {
        let data = try JSONEncoder().encode(self)
        return try JSONDecoder().decode(T.self, from: data)
    }
}

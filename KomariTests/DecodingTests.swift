import XCTest
@testable import Komari

final class DecodingTests: XCTestCase {
    func testNodesAndStatus() throws {
        let nodes = Data(#"{"jsonrpc":"2.0","id":1,"result":{"0b0f":{"uuid":"0b0f","name":"Oracle Osaka","cpu_cores":2,"region":"🇯🇵","mem_total":12524150784,"weight":36,"price":0,"expired_at":null,"traffic_limit":0,"traffic_limit_type":"max","created_at":"2026-07-10T15:02:00.4083601Z"}}}"#.utf8)
        let map = try KomariClient.decodeRPC(nodes, as: [String: Node].self)
        XCTAssertEqual(map["0b0f"]?.displayName, "Oracle Osaka")
        XCTAssertNil(map["0b0f"]?.expiresAt)

        let status = Data(#"{"jsonrpc":"2.0","id":1,"result":{"0b0f":{"client":"0b0f","time":"2026-12-21T09:30:20.61180027Z","cpu":40.7,"ram":5304823808,"ram_total":12524150784,"disk":1,"disk_total":4,"net_in":5187,"net_out":24234,"process":204,"connections":335,"online":true,"uptime":14116653,"ping":{"7":{"name":"上海移动","latest":290,"avg":201,"loss":1.7}}}}}"#.utf8)
        let latest = try KomariClient.decodeRPC(status, as: [String: NodeStatus].self)
        let item = try XCTUnwrap(latest["0b0f"])
        XCTAssertTrue(item.isOnline)
        XCTAssertEqual(item.diskFraction, 0.25, accuracy: 0.0001)
        XCTAssertEqual(item.ping?["7"]?.name, "上海移动")
        XCTAssertNotNil(item.updatedAt)
    }

    func testMetricPointsV1() throws {
        let data = Data(#"{"jsonrpc":"2.0","id":1,"result":{"series":[{"metric_key":"ping.latency_ms","tags":{"task_id":"10"},"points":[[1797841800000,122.4,29],[1797843600000,null,0]],"point_format":"points_v1"}]}}"#.utf8)
        let response = try KomariClient.decodeRPC(data, as: QueryMetricsResponse.self)
        let series = try XCTUnwrap(response.series?.first)
        XCTAssertEqual(series.taskID, "10")
        XCTAssertEqual(series.points?.count, 2)
        XCTAssertEqual(series.points?.first?.value, 122.4)
        XCTAssertNil(series.points?.last?.value)
        XCTAssertEqual(series.points?.first?.date.timeIntervalSince1970, 1_797_841_800)
    }

    func testRPCError() {
        let data = Data(#"{"jsonrpc":"2.0","id":1,"error":{"code":-32041,"message":"Permission denied"}}"#.utf8)
        XCTAssertThrowsError(try KomariClient.decodeRPC(data, as: [String: Node].self)) { error in
            XCTAssertEqual(error as? KomariError, .rpc(-32041, "Permission denied"))
            XCTAssertTrue((error as? KomariError)?.isPermissionDenied ?? false)
        }
    }

    func testDates() {
        XCTAssertNotNil(KomariDate.parse("2026-12-21T09:30:20.61180027Z"))
        XCTAssertNotNil(KomariDate.parse("2026-12-21T17:30:20+08:00"))
        XCTAssertNotNil(KomariDate.parse("2026-12-21T09:30:20.5Z"))
        XCTAssertNil(KomariDate.parse("0001-01-01T00:00:00Z"))
        XCTAssertNil(KomariDate.parse(nil))
    }

    func testBaseURL() {
        XCTAssertEqual(KomariClient.normalizeBaseURL("komari.example.com/")?.absoluteString, "https://komari.example.com")
        XCTAssertEqual(KomariClient.normalizeBaseURL(" http://10.0.0.2:25774 ")?.absoluteString, "http://10.0.0.2:25774")
        XCTAssertNil(KomariClient.normalizeBaseURL(""))
        let client = KomariClient(instance: Instance(name: "", baseURL: "http://10.0.0.2:25774/panel", authMode: .apiKey), credential: "k")
        XCTAssertEqual(client.origin, "http://10.0.0.2:25774")
        XCTAssertEqual(client.url("/api/rpc2").absoluteString, "http://10.0.0.2:25774/panel/api/rpc2")
        XCTAssertEqual(client.webSocketURL("/api/rpc2").scheme, "ws")
        var request = URLRequest(url: client.url("/x"))
        client.authorize(&request)
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer k")
    }

    func testFormat() {
        XCTAssertEqual(Format.bytes(1536), "1.5 KB")
        XCTAssertEqual(Format.bytes(512), "512 B")
        XCTAssertEqual(Format.percent(12.345), "12.3%")
    }
}

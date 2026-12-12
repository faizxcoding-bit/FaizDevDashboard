import XCTest
@testable import FaizDev

final class OBD2ParserTests: XCTestCase {
    func testParsesSpacedPID010DSpeedResponse() {
        let result = OBD2Parser.parseResponse("41 0D 3C\r\n>")
        XCTAssertEqual(result, .speedKmh(60.0))
    }

    func testParsesCompactPID010DSpeedResponse() {
        let result = OBD2Parser.parseResponse("410D64>")
        XCTAssertEqual(result, .speedKmh(100.0))
    }

    func testParsesNoDataResponse() {
        let result = OBD2Parser.parseResponse("NO DATA\r>")
        XCTAssertEqual(result, .noData)
    }

    func testParsesAdapterError() {
        let result = OBD2Parser.parseResponse("UNABLE TO CONNECT\r>")
        if case .adapterError = result {
            XCTAssertTrue(true)
        } else {
            XCTFail("Expected adapterError, got \(result)")
        }
    }

    func testHandlesInvalidHexSafely() {
        let result = OBD2Parser.parseResponse("41 0D ZZ>")
        if case .speedKmh = result {
            XCTFail("Invalid hex must not produce a speed")
        }
    }
}

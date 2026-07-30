//
//  PasswordValidatorTests.swift
//  sfrTests
//

import XCTest
@testable import sfr

@MainActor
final class PasswordValidatorTests: XCTestCase {

    func testShortPassword() {
        let result = PasswordValidator.validate("Aa1bb")
        XCTAssertFalse(result.isValid)
        XCTAssertTrue(result.errors.contains(.passwordTooShort(minLength: AppConstants.minPasswordLength)))
    }

    func testMissingUppercase() {
        let result = PasswordValidator.validate("aa1bbbbb")
        XCTAssertFalse(result.isValid)
        XCTAssertTrue(result.errors.contains(.passwordMissingUppercase))
    }

    func testMissingLowercase() {
        let result = PasswordValidator.validate("AA1BBBBB")
        XCTAssertFalse(result.isValid)
        XCTAssertTrue(result.errors.contains(.passwordMissingLowercase))
    }

    func testMissingDigit() {
        let result = PasswordValidator.validate("Aabbbbbb")
        XCTAssertFalse(result.isValid)
        XCTAssertTrue(result.errors.contains(.passwordMissingNumber))
    }

    func testMatchAndMismatch() {
        XCTAssertNil(PasswordValidator.validateMatch("Aa1bbbbb", "Aa1bbbbb"))
        XCTAssertEqual(
            PasswordValidator.validateMatch("Aa1bbbbb", "Aa1bbbbc"),
            .passwordsDoNotMatch
        )
    }

    func testValidPasswordAa1bbbbb() {
        let result = PasswordValidator.validate("Aa1bbbbb")
        XCTAssertTrue(result.isValid)
        XCTAssertTrue(result.errors.isEmpty)
    }

    func testValidateSetupMatchAndValid() {
        let ok = PasswordValidator.validateSetup(password: "Aa1bbbbb", confirmation: "Aa1bbbbb")
        XCTAssertTrue(ok.isValid)

        let mismatch = PasswordValidator.validateSetup(password: "Aa1bbbbb", confirmation: "Aa1bbbbc")
        XCTAssertFalse(mismatch.isValid)
        XCTAssertTrue(mismatch.errors.contains(.passwordsDoNotMatch))
    }
}

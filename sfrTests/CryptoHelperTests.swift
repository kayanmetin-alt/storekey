//
//  CryptoHelperTests.swift
//  sfrTests
//
//  Keychain-free: deriveKey + encrypt(_:with:) / decrypt(_:with:)
//

import XCTest
import CryptoKit
@testable import sfr

@MainActor
final class CryptoHelperTests: XCTestCase {

    /// Disposable test password — never written to Keychain in these tests.
    private let testPassword = "Aa1-unit-test-only-zz"

    private func keyRawData(_ key: SymmetricKey) -> Data {
        key.withUnsafeBytes { Data($0) }
    }

    func testDeriveKeyIsDeterministic() throws {
        let a = try CryptoHelper.shared.deriveKey(from: testPassword)
        let b = try CryptoHelper.shared.deriveKey(from: testPassword)
        XCTAssertEqual(keyRawData(a), keyRawData(b))
    }

    func testDeriveKeyDiffersForDifferentPasswords() throws {
        let a = try CryptoHelper.shared.deriveKey(from: testPassword)
        let b = try CryptoHelper.shared.deriveKey(from: testPassword + "-other")
        XCTAssertNotEqual(keyRawData(a), keyRawData(b))
    }

    func testDeriveKeyDoesNotThrowForValidUTF8Password() {
        XCTAssertNoThrow(try CryptoHelper.shared.deriveKey(from: testPassword))
        XCTAssertNoThrow(try CryptoHelper.shared.deriveKey(from: ""))
    }

    func testEncryptDecryptRoundtripWithDerivedKey() throws {
        let key = try CryptoHelper.shared.deriveKey(from: testPassword)
        let plaintext = "hello-vault-roundtrip-ü"
        let cipher = try CryptoHelper.shared.encrypt(plaintext, with: key)
        let plain = try CryptoHelper.shared.decrypt(cipher, with: key)
        XCTAssertEqual(plain, plaintext)
        XCTAssertNotEqual(cipher, plaintext)
    }

    func testSessionRoundtripWithoutKeychain() throws {
        let crypto = CryptoHelper.shared
        try crypto.setSession(fromPassword: testPassword)
        defer { crypto.clearSession() }

        let plaintext = "session-roundtrip"
        let cipher = try crypto.encrypt(plaintext)
        let plain = try crypto.decrypt(cipher)
        XCTAssertEqual(plain, plaintext)
    }

    func testDecryptWithWrongKeyThrows() throws {
        let keyA = try CryptoHelper.shared.deriveKey(from: testPassword)
        let keyB = try CryptoHelper.shared.deriveKey(from: "Bb2-other-password-yy")
        let cipher = try CryptoHelper.shared.encrypt("secret", with: keyA)
        XCTAssertThrowsError(try CryptoHelper.shared.decrypt(cipher, with: keyB))
    }

    func testDecryptInvalidBase64Throws() {
        let key = try! CryptoHelper.shared.deriveKey(from: testPassword)
        XCTAssertThrowsError(try CryptoHelper.shared.decrypt("%%%not-base64%%%", with: key)) { error in
            XCTAssertTrue(error is CryptoError)
        }
    }
}

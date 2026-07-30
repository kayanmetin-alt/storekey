//
//  CryptoHelperTests.swift
//  sfrTests
//
//  Keychain-free crypto unit tests (PBKDF2 + AEAD + wrap semantics via encrypt)
//

import XCTest
import CryptoKit
@testable import sfr

@MainActor
final class CryptoHelperTests: XCTestCase {

    private let testPassword = "Aa1-unit-test-only-zz"
    private let testSalt = Data("0123456789abcdef".utf8)

    private func keyRawData(_ key: SymmetricKey) -> Data {
        key.withUnsafeBytes { Data($0) }
    }

    func testPBKDF2IsDeterministic() throws {
        let a = try CryptoHelper.shared.pbkdf2(
            password: testPassword,
            salt: testSalt,
            iterations: 1000
        )
        let b = try CryptoHelper.shared.pbkdf2(
            password: testPassword,
            salt: testSalt,
            iterations: 1000
        )
        XCTAssertEqual(keyRawData(a), keyRawData(b))
    }

    func testPBKDF2DiffersForDifferentPasswords() throws {
        let a = try CryptoHelper.shared.pbkdf2(password: testPassword, salt: testSalt, iterations: 1000)
        let b = try CryptoHelper.shared.pbkdf2(password: testPassword + "-x", salt: testSalt, iterations: 1000)
        XCTAssertNotEqual(keyRawData(a), keyRawData(b))
    }

    func testLegacyDeriveKeyStillDeterministic() throws {
        let a = try CryptoHelper.shared.legacyDeriveKey(from: testPassword)
        let b = try CryptoHelper.shared.legacyDeriveKey(from: testPassword)
        XCTAssertEqual(keyRawData(a), keyRawData(b))
    }

    func testEncryptDecryptRoundtripWithVaultKey() throws {
        let key = SymmetricKey(size: .bits256)
        let plaintext = "hello-vault-roundtrip-ü"
        let cipher = try CryptoHelper.shared.encrypt(plaintext, with: key)
        let plain = try CryptoHelper.shared.decrypt(cipher, with: key)
        XCTAssertEqual(plain, plaintext)
    }

    func testSessionRoundtripWithVaultKey() throws {
        let crypto = CryptoHelper.shared
        let vaultKey = SymmetricKey(size: .bits256)
        crypto.setSession(vaultKey: vaultKey)
        defer { crypto.clearSession() }

        let plaintext = "session-roundtrip"
        let cipher = try crypto.encrypt(plaintext)
        XCTAssertEqual(try crypto.decrypt(cipher), plaintext)
    }

    func testClearSessionBlocksDecrypt() throws {
        let crypto = CryptoHelper.shared
        crypto.setSession(vaultKey: SymmetricKey(size: .bits256))
        let cipher = try crypto.encrypt("x")
        crypto.clearSession()
        XCTAssertThrowsError(try crypto.decrypt(cipher))
    }

    func testDecryptWithWrongKeyThrows() throws {
        let keyA = SymmetricKey(size: .bits256)
        let keyB = SymmetricKey(size: .bits256)
        let cipher = try CryptoHelper.shared.encrypt("secret", with: keyA)
        XCTAssertThrowsError(try CryptoHelper.shared.decrypt(cipher, with: keyB))
    }

    func testDecryptInvalidBase64Throws() {
        let key = SymmetricKey(size: .bits256)
        XCTAssertThrowsError(try CryptoHelper.shared.decrypt("%%%not-base64%%%", with: key)) { error in
            XCTAssertTrue(error is CryptoError)
        }
    }

    func testWrapUnwrapViaAEADRoundtrip() throws {
        let vaultKey = SymmetricKey(size: .bits256)
        let kek = try CryptoHelper.shared.pbkdf2(password: testPassword, salt: testSalt, iterations: 1000)
        let raw = vaultKey.withUnsafeBytes { Data($0) }
        let sealed = try AES.GCM.seal(raw, using: kek)
        let combined = try XCTUnwrap(sealed.combined)
        let opened = try AES.GCM.open(AES.GCM.SealedBox(combined: combined), using: kek)
        XCTAssertEqual(opened, raw)
    }
}

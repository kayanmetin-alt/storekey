//
//  SettingsManagerLockoutTests.swift
//  sfrTests
//
//  Uses a disposable UserDefaults suite — does not touch .standard.
//

import XCTest
@testable import sfr

@MainActor
final class SettingsManagerLockoutTests: XCTestCase {

    private var suiteName: String!
    private var defaults: UserDefaults!
    private var settings: SettingsManager!

    override func setUp() {
        super.setUp()
        suiteName = "sfr.tests.lockout.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
        settings = SettingsManager(userDefaults: defaults)
        settings.guvenlikKilidiAktif = true
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        settings = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testIncrementFailedAttemptsLocksAtMax() {
        for _ in 0..<AppConstants.maxFailedAttempts {
            settings.incrementFailedAttempts()
        }
        XCTAssertEqual(settings.yanlisGirisSayisi, AppConstants.maxFailedAttempts)
        XCTAssertGreaterThan(settings.kilitBitisZamani, Date().timeIntervalSince1970)

        let locked = settings.isSystemLocked()
        XCTAssertTrue(locked.locked)
        XCTAssertGreaterThan(locked.remainingSeconds, 0)
    }

    func testIncrementBelowMaxDoesNotSetLockDeadline() {
        for _ in 0..<(AppConstants.maxFailedAttempts - 1) {
            settings.incrementFailedAttempts()
        }
        XCTAssertEqual(settings.yanlisGirisSayisi, AppConstants.maxFailedAttempts - 1)
        XCTAssertEqual(settings.kilitBitisZamani, 0, accuracy: 0.001)
    }

    func testResetLockoutCounters() {
        settings.yanlisGirisSayisi = 4
        settings.kurtarmaYanlisSayisi = 2
        settings.kilitBitisZamani = Date().timeIntervalSince1970 + 120
        settings.kurtarmaKilitBitis = Date().timeIntervalSince1970 + 60

        settings.resetLockoutCounters()

        XCTAssertEqual(settings.yanlisGirisSayisi, 0)
        XCTAssertEqual(settings.kurtarmaYanlisSayisi, 0)
        XCTAssertEqual(settings.kilitBitisZamani, 0, accuracy: 0.001)
        XCTAssertEqual(settings.kurtarmaKilitBitis, 0, accuracy: 0.001)
        XCTAssertFalse(settings.isSystemLocked().locked)
    }

    func testSecurityLockDisabledNeverLocks() {
        settings.guvenlikKilidiAktif = false
        for _ in 0..<AppConstants.maxFailedAttempts {
            settings.incrementFailedAttempts()
        }
        let result = settings.isSystemLocked()
        XCTAssertFalse(result.locked)
        XCTAssertEqual(result.remainingSeconds, 0)
    }

    func testRecoveryLockAfterPenaltyThreshold() {
        // Formula: (kurtarmaYanlisSayisi - 2) * baseDuration; penalty when > 0 → after 3rd attempt
        settings.incrementRecoveryAttempts() // 1
        settings.incrementRecoveryAttempts() // 2
        XCTAssertFalse(settings.isRecoveryLocked().locked)

        settings.incrementRecoveryAttempts() // 3 → penalty
        let locked = settings.isRecoveryLocked()
        XCTAssertTrue(locked.locked)
        XCTAssertGreaterThan(locked.remainingSeconds, 0)
    }
}

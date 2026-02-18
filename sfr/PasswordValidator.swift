//
//  PasswordValidator.swift
//  sfr
//
//  Password validation utility
//

import Foundation

// MARK: - Password Validation Result
struct PasswordValidationResult {
    let isValid: Bool
    let errors: [ValidationError]
    
    var errorMessage: String? {
        guard !isValid else { return nil }
        return errors.map { $0.localizedDescription }.joined(separator: "\n")
    }
}

// MARK: - Password Validator
struct PasswordValidator {
    /// Validates a password according to app constants
    static func validate(_ password: String) -> PasswordValidationResult {
        var errors: [ValidationError] = []
        
        // Length check
        if password.count < AppConstants.minPasswordLength {
            errors.append(.passwordTooShort(minLength: AppConstants.minPasswordLength))
        }
        
        if password.count > AppConstants.maxPasswordLength {
            errors.append(.passwordTooLong(maxLength: AppConstants.maxPasswordLength))
        }
        
        // Character requirements
        if AppConstants.requireUppercase && !password.contains(where: { $0.isUppercase }) {
            errors.append(.passwordMissingUppercase)
        }
        
        if AppConstants.requireLowercase && !password.contains(where: { $0.isLowercase }) {
            errors.append(.passwordMissingLowercase)
        }
        
        if AppConstants.requireNumbers && !password.contains(where: { $0.isNumber }) {
            errors.append(.passwordMissingNumber)
        }
        
        if AppConstants.requireSpecialChars && !password.contains(where: { !$0.isLetter && !$0.isNumber && !$0.isWhitespace }) {
            errors.append(.passwordMissingSpecialChar)
        }
        
        return PasswordValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    /// Validates that two passwords match
    static func validateMatch(_ password1: String, _ password2: String) -> ValidationError? {
        guard password1 == password2 else {
            return .passwordsDoNotMatch
        }
        return nil
    }
    
    /// Validates a complete password setup (password + confirmation)
    static func validateSetup(password: String, confirmation: String) -> PasswordValidationResult {
        var errors: [ValidationError] = []
        
        // Individual password validation
        let passwordResult = validate(password)
        errors.append(contentsOf: passwordResult.errors)
        
        // Match validation
        if let matchError = validateMatch(password, confirmation) {
            errors.append(matchError)
        }
        
        return PasswordValidationResult(isValid: errors.isEmpty, errors: errors)
    }
}

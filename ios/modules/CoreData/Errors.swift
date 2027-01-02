// What goes wrong, in Apple's numbers and words

public let NSManagedObjectValidationError = 1550, NSManagedObjectConstraintValidationError = 1551, NSValidationMultipleErrorsError = 1560, NSValidationMissingMandatoryPropertyError = 1570, NSValidationRelationshipLacksMinimumCountError = 1580, NSValidationRelationshipExceedsMaximumCountError = 1590, NSValidationRelationshipDeniedDeleteError = 1600
public let NSValidationNumberTooLargeError = 1610, NSValidationNumberTooSmallError = 1620, NSValidationDateTooLateError = 1630, NSValidationDateTooSoonError = 1640, NSValidationInvalidDateError = 1650, NSValidationStringTooLongError = 1660, NSValidationStringTooShortError = 1670, NSValidationStringPatternMatchingError = 1680, NSValidationInvalidURIError = 1690
public let NSManagedObjectContextLockingError = 132000, NSPersistentStoreCoordinatorLockingError = 132010, NSManagedObjectReferentialIntegrityError = 133000, NSManagedObjectExternalRelationshipError = 133010, NSManagedObjectMergeError = 133020, NSManagedObjectConstraintMergeError = 133021
public let NSPersistentStoreInvalidTypeError = 134000, NSPersistentStoreTypeMismatchError = 134010, NSPersistentStoreIncompatibleSchemaError = 134020, NSPersistentStoreSaveError = 134030, NSPersistentStoreIncompleteSaveError = 134040, NSPersistentStoreSaveConflictsError = 134050, NSCoreDataError = 134060, NSPersistentStoreOperationError = 134070, NSPersistentStoreOpenError = 134080, NSPersistentStoreTimeoutError = 134090, NSPersistentStoreUnsupportedRequestTypeError = 134091, NSPersistentStoreIncompatibleVersionHashError = 134100
/// The last three are guesses.
public let NSStagedMigrationFrameworkVersionMismatchError = 134505, NSStagedMigrationBackwardMigrationError = 134506, NSManagedObjectModelReferenceNotFoundError = 134504
public let NSMigrationError = 134110, NSMigrationConstraintViolationError = 134111, NSMigrationCancelledError = 134120, NSMigrationMissingSourceModelError = 134130, NSMigrationMissingMappingModelError = 134140, NSMigrationManagerSourceStoreError = 134150, NSMigrationManagerDestinationStoreError = 134160, NSEntityMigrationPolicyError = 134170, NSSQLiteError = 134180, NSInferredMappingModelError = 134190, NSExternalRecordImportError = 134200, NSPersistentHistoryTokenExpiredError = 134301
/// `NSDetailedErrorsKey` is not what the errors are kept under, which is `NSDetailedErrors`: an app that asks by it finds nothing at Apple's either.
public let NSValidationObjectErrorKey = "NSValidationErrorObject", NSValidationKeyErrorKey = "NSValidationErrorKey", NSValidationPredicateErrorKey = "NSValidationErrorPredicate", NSValidationValueErrorKey = "NSValidationErrorValue", NSDetailedErrorsKey = "NSDetailedErrorsKey"
public let NSAffectedStoresErrorKey = "NSAffectedStoresErrorKey", NSAffectedObjectsErrorKey = "NSAffectedObjectsErrorKey", NSPersistentStoreSaveConflictsErrorKey = "conflictList", NSSQLiteErrorDomain = "NSSQLiteErrorDomain"

extension CocoaError.Code {
    public static var managedObjectValidation: Self { Self(rawValue: 1550) }
    public static var managedObjectConstraintValidation: Self { Self(rawValue: 1551) }
    public static var validationMultipleErrors: Self { Self(rawValue: 1560) }
    public static var validationMissingMandatoryProperty: Self { Self(rawValue: 1570) }
    public static var validationRelationshipLacksMinimumCount: Self { Self(rawValue: 1580) }
    public static var validationRelationshipExceedsMaximumCount: Self { Self(rawValue: 1590) }
    public static var validationRelationshipDeniedDelete: Self { Self(rawValue: 1600) }
    public static var validationNumberTooLarge: Self { Self(rawValue: 1610) }
    public static var validationNumberTooSmall: Self { Self(rawValue: 1620) }
    public static var validationDateTooLate: Self { Self(rawValue: 1630) }
    public static var validationDateTooSoon: Self { Self(rawValue: 1640) }
    public static var validationInvalidDate: Self { Self(rawValue: 1650) }
    public static var validationStringTooLong: Self { Self(rawValue: 1660) }
    public static var validationStringTooShort: Self { Self(rawValue: 1670) }
    public static var validationStringPatternMatching: Self { Self(rawValue: 1680) }
    public static var validationInvalidURI: Self { Self(rawValue: 1690) }
    public static var managedObjectContextLocking: Self { Self(rawValue: 132000) }
    public static var persistentStoreCoordinatorLocking: Self { Self(rawValue: 132010) }
    public static var managedObjectReferentialIntegrity: Self { Self(rawValue: 133000) }
    public static var managedObjectExternalRelationship: Self { Self(rawValue: 133010) }
    public static var managedObjectMerge: Self { Self(rawValue: 133020) }
    public static var managedObjectConstraintMerge: Self { Self(rawValue: 133021) }
    public static var persistentStoreInvalidType: Self { Self(rawValue: 134000) }
    public static var persistentStoreTypeMismatch: Self { Self(rawValue: 134010) }
    public static var persistentStoreIncompatibleSchema: Self { Self(rawValue: 134020) }
    public static var persistentStoreSave: Self { Self(rawValue: 134030) }
    public static var persistentStoreIncompleteSave: Self { Self(rawValue: 134040) }
    public static var persistentStoreSaveConflicts: Self { Self(rawValue: 134050) }
    public static var coreData: Self { Self(rawValue: 134060) }
    public static var persistentStoreOperation: Self { Self(rawValue: 134070) }
    public static var persistentStoreOpen: Self { Self(rawValue: 134080) }
    public static var persistentStoreTimeout: Self { Self(rawValue: 134090) }
    public static var persistentStoreUnsupportedRequestType: Self { Self(rawValue: 134091) }
    public static var persistentStoreIncompatibleVersionHash: Self { Self(rawValue: 134100) }
    public static var migration: Self { Self(rawValue: 134110) }
    public static var migrationConstraintViolation: Self { Self(rawValue: 134111) }
    public static var migrationCancelled: Self { Self(rawValue: 134120) }
    public static var migrationMissingSourceModel: Self { Self(rawValue: 134130) }
    public static var migrationMissingMappingModel: Self { Self(rawValue: 134140) }
    public static var migrationManagerSourceStore: Self { Self(rawValue: 134150) }
    public static var migrationManagerDestinationStore: Self { Self(rawValue: 134160) }
    public static var entityMigrationPolicy: Self { Self(rawValue: 134170) }
    public static var sqlite: Self { Self(rawValue: 134180) }
    public static var inferredMappingModel: Self { Self(rawValue: 134190) }
    public static var externalRecordImport: Self { Self(rawValue: 134200) }
    public static var persistentHistoryTokenExpired: Self { Self(rawValue: 134301) }
    // The same by their older names
    public static var managedObjectValidationError: Self { .managedObjectValidation }
    public static var validationMultipleErrorsError: Self { .validationMultipleErrors }
    public static var validationMissingMandatoryPropertyError: Self { .validationMissingMandatoryProperty }
    public static var validationRelationshipLacksMinimumCountError: Self { .validationRelationshipLacksMinimumCount }
    public static var validationRelationshipExceedsMaximumCountError: Self { .validationRelationshipExceedsMaximumCount }
    public static var validationRelationshipDeniedDeleteError: Self { .validationRelationshipDeniedDelete }
    public static var validationNumberTooLargeError: Self { .validationNumberTooLarge }
    public static var validationNumberTooSmallError: Self { .validationNumberTooSmall }
    public static var validationDateTooLateError: Self { .validationDateTooLate }
    public static var validationDateTooSoonError: Self { .validationDateTooSoon }
    public static var validationInvalidDateError: Self { .validationInvalidDate }
    public static var validationStringTooLongError: Self { .validationStringTooLong }
    public static var validationStringTooShortError: Self { .validationStringTooShort }
    public static var validationStringPatternMatchingError: Self { .validationStringPatternMatching }
    public static var managedObjectContextLockingError: Self { .managedObjectContextLocking }
    public static var persistentStoreCoordinatorLockingError: Self { .persistentStoreCoordinatorLocking }
    public static var managedObjectReferentialIntegrityError: Self { .managedObjectReferentialIntegrity }
    public static var managedObjectExternalRelationshipError: Self { .managedObjectExternalRelationship }
    public static var managedObjectMergeError: Self { .managedObjectMerge }
    public static var managedObjectConstraintMergeError: Self { .managedObjectConstraintMerge }
    public static var persistentStoreInvalidTypeError: Self { .persistentStoreInvalidType }
    public static var persistentStoreTypeMismatchError: Self { .persistentStoreTypeMismatch }
    public static var persistentStoreIncompatibleSchemaError: Self { .persistentStoreIncompatibleSchema }
    public static var persistentStoreSaveError: Self { .persistentStoreSave }
    public static var persistentStoreIncompleteSaveError: Self { .persistentStoreIncompleteSave }
    public static var persistentStoreSaveConflictsError: Self { .persistentStoreSaveConflicts }
    public static var coreDataError: Self { .coreData }
    public static var persistentStoreOperationError: Self { .persistentStoreOperation }
    public static var persistentStoreOpenError: Self { .persistentStoreOpen }
    public static var persistentStoreTimeoutError: Self { .persistentStoreTimeout }
    public static var persistentStoreUnsupportedRequestTypeError: Self { .persistentStoreUnsupportedRequestType }
    public static var persistentStoreIncompatibleVersionHashError: Self { .persistentStoreIncompatibleVersionHash }
    public static var migrationError: Self { .migration }
    public static var migrationCancelledError: Self { .migrationCancelled }
    public static var migrationMissingSourceModelError: Self { .migrationMissingSourceModel }
    public static var migrationMissingMappingModelError: Self { .migrationMissingMappingModel }
    public static var migrationManagerSourceStoreError: Self { .migrationManagerSourceStore }
    public static var migrationManagerDestinationStoreError: Self { .migrationManagerDestinationStore }
    public static var entityMigrationPolicyError: Self { .entityMigrationPolicy }
    public static var sqliteError: Self { .sqlite }
    public static var inferredMappingModelError: Self { .inferredMappingModel }
    public static var externalRecordImportError: Self { .externalRecordImport }
}

extension CocoaError {
    public static var managedObjectValidation: Code { .managedObjectValidation }
    public static var managedObjectConstraintValidation: Code { .managedObjectConstraintValidation }
    public static var validationMultipleErrors: Code { .validationMultipleErrors }
    public static var validationMissingMandatoryProperty: Code { .validationMissingMandatoryProperty }
    public static var validationRelationshipLacksMinimumCount: Code { .validationRelationshipLacksMinimumCount }
    public static var validationRelationshipExceedsMaximumCount: Code { .validationRelationshipExceedsMaximumCount }
    public static var validationRelationshipDeniedDelete: Code { .validationRelationshipDeniedDelete }
    public static var validationNumberTooLarge: Code { .validationNumberTooLarge }
    public static var validationNumberTooSmall: Code { .validationNumberTooSmall }
    public static var validationDateTooLate: Code { .validationDateTooLate }
    public static var validationDateTooSoon: Code { .validationDateTooSoon }
    public static var validationInvalidDate: Code { .validationInvalidDate }
    public static var validationStringTooLong: Code { .validationStringTooLong }
    public static var validationStringTooShort: Code { .validationStringTooShort }
    public static var validationStringPatternMatching: Code { .validationStringPatternMatching }
    public static var validationInvalidURI: Code { .validationInvalidURI }
    public static var managedObjectContextLocking: Code { .managedObjectContextLocking }
    public static var persistentStoreCoordinatorLocking: Code { .persistentStoreCoordinatorLocking }
    public static var managedObjectReferentialIntegrity: Code { .managedObjectReferentialIntegrity }
    public static var managedObjectExternalRelationship: Code { .managedObjectExternalRelationship }
    public static var managedObjectMerge: Code { .managedObjectMerge }
    public static var managedObjectConstraintMerge: Code { .managedObjectConstraintMerge }
    public static var persistentStoreInvalidType: Code { .persistentStoreInvalidType }
    public static var persistentStoreTypeMismatch: Code { .persistentStoreTypeMismatch }
    public static var persistentStoreIncompatibleSchema: Code { .persistentStoreIncompatibleSchema }
    public static var persistentStoreSave: Code { .persistentStoreSave }
    public static var persistentStoreIncompleteSave: Code { .persistentStoreIncompleteSave }
    public static var persistentStoreSaveConflicts: Code { .persistentStoreSaveConflicts }
    public static var coreData: Code { .coreData }
    public static var persistentStoreOperation: Code { .persistentStoreOperation }
    public static var persistentStoreOpen: Code { .persistentStoreOpen }
    public static var persistentStoreTimeout: Code { .persistentStoreTimeout }
    public static var persistentStoreUnsupportedRequestType: Code { .persistentStoreUnsupportedRequestType }
    public static var persistentStoreIncompatibleVersionHash: Code { .persistentStoreIncompatibleVersionHash }
    public static var migration: Code { .migration }
    public static var migrationConstraintViolation: Code { .migrationConstraintViolation }
    public static var migrationCancelled: Code { .migrationCancelled }
    public static var migrationMissingSourceModel: Code { .migrationMissingSourceModel }
    public static var migrationMissingMappingModel: Code { .migrationMissingMappingModel }
    public static var migrationManagerSourceStore: Code { .migrationManagerSourceStore }
    public static var migrationManagerDestinationStore: Code { .migrationManagerDestinationStore }
    public static var entityMigrationPolicy: Code { .entityMigrationPolicy }
    public static var sqlite: Code { .sqlite }
    public static var inferredMappingModel: Code { .inferredMappingModel }
    public static var externalRecordImport: Code { .externalRecordImport }
    public static var persistentHistoryTokenExpired: Code { .persistentHistoryTokenExpired }
    public static var managedObjectValidationError: Code { .managedObjectValidation }
    public static var validationMultipleErrorsError: Code { .validationMultipleErrors }
    public static var validationMissingMandatoryPropertyError: Code { .validationMissingMandatoryProperty }
    public static var validationRelationshipLacksMinimumCountError: Code { .validationRelationshipLacksMinimumCount }
    public static var validationRelationshipExceedsMaximumCountError: Code { .validationRelationshipExceedsMaximumCount }
    public static var validationRelationshipDeniedDeleteError: Code { .validationRelationshipDeniedDelete }
    public static var validationNumberTooLargeError: Code { .validationNumberTooLarge }
    public static var validationNumberTooSmallError: Code { .validationNumberTooSmall }
    public static var validationDateTooLateError: Code { .validationDateTooLate }
    public static var validationDateTooSoonError: Code { .validationDateTooSoon }
    public static var validationInvalidDateError: Code { .validationInvalidDate }
    public static var validationStringTooLongError: Code { .validationStringTooLong }
    public static var validationStringTooShortError: Code { .validationStringTooShort }
    public static var validationStringPatternMatchingError: Code { .validationStringPatternMatching }
    public static var managedObjectContextLockingError: Code { .managedObjectContextLocking }
    public static var persistentStoreCoordinatorLockingError: Code { .persistentStoreCoordinatorLocking }
    public static var managedObjectReferentialIntegrityError: Code { .managedObjectReferentialIntegrity }
    public static var managedObjectExternalRelationshipError: Code { .managedObjectExternalRelationship }
    public static var managedObjectMergeError: Code { .managedObjectMerge }
    public static var managedObjectConstraintMergeError: Code { .managedObjectConstraintMerge }
    public static var persistentStoreInvalidTypeError: Code { .persistentStoreInvalidType }
    public static var persistentStoreTypeMismatchError: Code { .persistentStoreTypeMismatch }
    public static var persistentStoreIncompatibleSchemaError: Code { .persistentStoreIncompatibleSchema }
    public static var persistentStoreSaveError: Code { .persistentStoreSave }
    public static var persistentStoreIncompleteSaveError: Code { .persistentStoreIncompleteSave }
    public static var persistentStoreSaveConflictsError: Code { .persistentStoreSaveConflicts }
    public static var coreDataError: Code { .coreData }
    public static var persistentStoreOperationError: Code { .persistentStoreOperation }
    public static var persistentStoreOpenError: Code { .persistentStoreOpen }
    public static var persistentStoreTimeoutError: Code { .persistentStoreTimeout }
    public static var persistentStoreUnsupportedRequestTypeError: Code { .persistentStoreUnsupportedRequestType }
    public static var persistentStoreIncompatibleVersionHashError: Code { .persistentStoreIncompatibleVersionHash }
    public static var migrationError: Code { .migration }
    public static var migrationCancelledError: Code { .migrationCancelled }
    public static var migrationMissingSourceModelError: Code { .migrationMissingSourceModel }
    public static var migrationMissingMappingModelError: Code { .migrationMissingMappingModel }
    public static var migrationManagerSourceStoreError: Code { .migrationManagerSourceStore }
    public static var migrationManagerDestinationStoreError: Code { .migrationManagerDestinationStore }
    public static var entityMigrationPolicyError: Code { .entityMigrationPolicy }
    public static var sqliteError: Code { .sqlite }
    public static var inferredMappingModelError: Code { .inferredMappingModel }
    public static var externalRecordImportError: Code { .externalRecordImport }

    public var affectedObjects: [AnyObject]? { userInfo[NSAffectedObjectsErrorKey] as? [AnyObject] }
    public var affectedStores: [AnyObject]? { userInfo[NSAffectedStoresErrorKey] as? [AnyObject] }
    public var validationObject: Any? { userInfo[NSValidationObjectErrorKey] }
    public var validationKey: String? { userInfo[NSValidationKeyErrorKey] as? String }
    public var validationPredicate: NSPredicate? { userInfo[NSValidationPredicateErrorKey] as? NSPredicate }
    public var validationValue: Any? { userInfo[NSValidationValueErrorKey] }
}

func _wrong(_ code: Int, _ info: [String: Any], _ more: [String: Any] = [:]) -> NSError { NSError(domain: NSCocoaErrorDomain, code: code, userInfo: info.merging(more) { $1 }) }
func _several(_ all: [NSError]) -> NSError { all.count == 1 ? all[0] : _wrong(NSValidationMultipleErrorsError, ["NSDetailedErrors": all]) }

private func make(_ code: Int, _ info: [String: Any]) -> NSError { _wrong(code, info) }
extension NSManagedObject {
    final func _fails(_ code: Int, _ p: NSPropertyDescription, _ v: Any?, _ rule: NSPredicate? = nil) -> NSError {
        var info: [String: Any] = [NSValidationObjectErrorKey: self, NSValidationKeyErrorKey: p.name]
        info[NSValidationValueErrorKey] = v ?? NSNull()
        if let rule { info[NSValidationPredicateErrorKey] = rule }
        if code == NSValidationRelationshipDeniedDeleteError { info["NSValidationErrorShouldAttemptRecoveryKey"] = 1 }
        let m = entity.managedObjectModel, name = m == nil || m!._hasWords || m!._isSwiftData ? p.name : "%{PROPERTY}@"
        let says: String? = switch code {
        case NSValidationMissingMandatoryPropertyError: "\(name) is a required value."
        case NSValidationRelationshipLacksMinimumCountError: "Too few items in \(name)."
        case NSValidationRelationshipExceedsMaximumCountError: "Too many items in \(name)."
        case NSValidationRelationshipDeniedDeleteError: "Items cannot be deleted from \(name)."
        case NSValidationNumberTooLargeError: "\(name) is too large."
        case NSValidationNumberTooSmallError: "\(name) is too small."
        case NSValidationDateTooLateError: "\(name) is too late."
        case NSValidationDateTooSoonError: "\(name) is too soon."
        case NSValidationInvalidDateError: "\(name) is not a valid date."
        case NSValidationStringTooLongError: "\(name) is too long."
        case NSValidationStringTooShortError: "\(name) is too short."
        case NSValidationStringPatternMatchingError: "\(name) is invalid."
        case NSValidationInvalidURIError: "\(name) is not a valid URI."
        case NSManagedObjectValidationError: "\(name) is not valid."
        default: nil
        }
        if let says { info[NSLocalizedDescriptionKey] = says }
        return make(code, info)
    }
    /// What is wrong with a value for this property: all of it
    final func _wrong(_ i: Int, _ v: _Kept, _ given: Any?) -> [NSError] {
        let p = entity._all[i]
        if let r = p as? NSRelationshipDescription {
            if r.isToMany {
                var n = 0
                if case .many(let m) = v { n = m?.count ?? 0 } else { return [] }
                if n == 0, r.isOptional { return [] }
                if n < max(r.minCount, r.isOptional ? 0 : 1) { return [_fails(NSValidationRelationshipLacksMinimumCountError, p, _plain(i))] }
                if r.maxCount > 1, n > r.maxCount { return [_fails(NSValidationRelationshipExceedsMaximumCountError, p, _plain(i))] }
            } else if v.isNone, !r.isOptional { return [_fails(NSValidationMissingMandatoryPropertyError, p, nil)] }
            return []
        }
        if v.isNone { return p.isOptional ? [] : [_fails(NSValidationMissingMandatoryPropertyError, p, nil)] }
        return p.validationPredicates.enumerated().compactMap { n, rule in
            if rule.evaluate(with: given) { return nil }
            // A length and the least and the most are no predicates in the file of a model.
            let code = n < p._codes.count ? p._codes[n] : NSManagedObjectValidationError
            let e = _fails(code, p, given, n < p._codes.count && code != NSValidationStringPatternMatchingError ? nil : rule)
            if let own = p.validationWarnings.indices.contains(n) ? p.validationWarnings[n] as? String : nil { var info = e.userInfo; info[NSLocalizedDescriptionKey] = own; return make(e.code, info) }
            return e
        }
    }
    /// What the model says is asked of each property, and then the class's own `validateName(_:)`.
    final func _validate() throws {
        var bad: [NSError] = [], denied = Set<Int>()
        for i in entity._checked {
            if entity._all[i] is NSRelationshipDescription, isUpdated, !isInserted, !_marks[i] { continue }
            let v = _get(i), p = entity._all[i]
            let all = _wrong(i, v, p.validationPredicates.isEmpty ? nil : _plain(i))
            if !all.isEmpty { bad += all; denied.insert(i) }
        }
        for (i, ask) in entity._asked(of: self) where !denied.contains(i) {
            let given = _plain(i)
            do { if let other = try _ask(ask, given) { _set(i, _taken(other, entity._all[i])) } } catch { bad.append(error as NSError) }
        }
        if !bad.isEmpty { throw _several(bad) }
    }
    /// What an own `validateName(_:)` puts in the place of a value: nothing where it leaves it, `NSNull` for none
    final func _ask(_ ask: (AnyObject, Any?, Any?) throws -> Any?, _ given: Any?) throws -> Any? {
        let was = given.map { $0 as AnyObject }
        var place: AnyObject? = was
        try withUnsafeMutablePointer(to: &place) { _ = try ask(self, AutoreleasingUnsafeMutablePointer<AnyObject?>($0), nil) }
        return place === was ? nil : place ?? NSNull()
    }
    /// What must be gone before this may be
    final func _denied() -> [NSError] {
        entity._all.compactMap { p in
            guard let r = p as? NSRelationshipDescription, r.deleteRule == .denyDeleteRule else { return nil }
            let left = r.isToMany ? _many(r._at) : _one(r._at).map { [$0] } ?? []
            return left.contains { !$0.isDeleted } ? _fails(NSValidationRelationshipDeniedDeleteError, r, _plain(r._at)) : nil
        }
    }
}

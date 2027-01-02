// LAEnvironment: what this phone could know its owner by, and the numbers by C's names (unmeasured: asked in ios-net-la-2)
import LocalAuthentication
final class Ear: NSObject, LAEnvironment.Observer { func environment(_ e: LAEnvironment, stateDidChangeFromOldState o: LAEnvironment.State) {} }
let e = LAEnvironment.currentUser, s = e.state, ear = Ear()
e.addObserver(ear); e.removeObserver(ear)
print(e === LAEnvironment.currentUser, s.allMechanisms.map { "\($0.localizedName) \($0.iconSystemName) \($0.isUsable)" }, s.userPassword!.isSet, s.biometry!.isEnrolled, s.biometry!.biometryType == .faceID, s.companions)
print(kLAPolicyDeviceOwnerAuthentication, kLAErrorDomain, LAPolicy(rawValue: Int(kLAPolicyDeviceOwnerAuthenticationWithBiometrics))!, LACompanionType.mac.rawValue)

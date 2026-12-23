import ClimbingCore
import Foundation
import LocalAuthentication

/// `--check`, run by install.sh: switches Touch ID off and on for real, and leaves it as it was.
enum SwitchCheck {
    /// `--preflight`, run by install.sh before it asks for anything: whether this Mac and account use Touch ID.
    static func preflight() -> Int32 {
        do {
            let touchID = TouchIDSwitch()
            _ = try touchID.isOn()
            guard try touchID.fingerprintCount() > 0 else {
                throw TouchIDSwitchError("Your account has no fingerprints yet. Add one in System Settings → Touch ID & Password.")
            }
            return 0
        } catch {
            print("✗ Can’t use Touch ID on this Mac: \(error.localizedDescription)")
            return 1
        }
    }

    static func run() -> Int32 {
        let touchID = TouchIDSwitch()
        guard let wasOn = try? touchID.isOn(), let fingerprints = try? touchID.fingerprintCount() else {
            print("✗ Couldn't read the Touch ID settings. Does this Mac have Touch ID?")
            return 1
        }
        do {
            let appsHadTouchID = appsCanUseTouchID()
            try touchID.set(on: false)
            if !appsHadTouchID {
                print("✓ Touch ID switches off (not checked in apps: Touch ID wasn't available to begin with)")
            } else if becomesTrue({ !appsCanUseTouchID() }) {
                print("✓ Touch ID switches off, and apps can no longer ask for it")
            } else {
                throw TouchIDSwitchError("Touch ID is off in the settings, but apps can still ask for it")
            }

            try touchID.set(on: true)
            guard !appsHadTouchID || becomesTrue(appsCanUseTouchID) else {
                throw TouchIDSwitchError("Touch ID is on again in the settings, but not in apps")
            }
            print("✓ Touch ID switches back on")

            guard try touchID.fingerprintCount() == fingerprints else {
                throw TouchIDSwitchError("The number of enrolled fingerprints changed")
            }
            print("✓ Your fingerprints are still enrolled (\(fingerprints))")
            try touchID.set(on: wasOn)
            return 0
        } catch {
            print("✗ \(error.localizedDescription)")
            try? touchID.set(on: wasOn)
            return 1
        }
    }

    private static func appsCanUseTouchID() -> Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
    }

    /// Gives macOS up to three seconds to pass the change on to apps.
    private static func becomesTrue(_ condition: () -> Bool) -> Bool {
        for _ in 0..<30 {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.1)
        }
        return false
    }
}

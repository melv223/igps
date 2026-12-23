# Milestone 1 feasibility log

The goal is to learn whether a recipient sees a fresh update in Find My → People
while the source iPhone is locked and away from the Mac. A local location fix,
the Devices tab and an old pin are insufficient evidence.

## Evidence so far

| Check | Observation |
| --- | --- |
| Build | Xcode 26.6 with iOS 26.5 SDK built the simulator app and signed the iPhone app. The signature passed verification. |
| Device connection | Xcode reached a paired iPhone 15 Pro Max running iOS 26.6.2 with Developer Mode enabled. CoreDevice initially reported a network connection and then confirmed wired USB before the live test. |
| Device install | The first attempt hit the free-profile app limit. Installation succeeded on retry. After an initial launch denial, Xcode confirmed version 0.1 (1) installed and the iGPS process running. |
| Session checks | Passed on the Mac. |
| iOS 26.5 simulator, iPhone 17 Pro Max | Brooklyn matched with a positive simulation flag. A Bronx point was outside the area. A single old fix became stale. Denied access stopped the check. |
| Simulator background | With Settings in front, a new Brooklyn fix arrived in the background. The same iGPS process showed matching background and pin timestamps on return. |
| Physical baseline | The tester reported “Outside the test area” on the iPhone before simulation. |
| Xcode attached, unlocked | After Xcode selected Brooklyn, the tester reported “At the test pin” and the recipient saw Brooklyn in Find My → People. This is one observed change on this configuration. |
| First lock | The recipient saw the actual location return after locking. This failed the persistence requirement. The cause is unknown. |
| First restore | Xcode's “Don’t Simulate Location” cleared the indicator. The tester confirmed normal local and recipient readings after unlocking. |
| Second trial, lock before simulation | Starting from the normal baseline, the tester locked the phone before the Mac selected Brooklyn. During the short locked check, the recipient reported Brooklyn with a fresh timestamp. On unlock, iGPS showed “At the test pin” for the background interval. |
| Second restore | Xcode cleared the override. The tester confirmed normal readings on both phones before the debug session was stopped. |
| Standalone and cellular | Untested. The source for this run was the Mac debugger. A wireless debugging connection still depends on the Mac. |

**Decision so far.** A Mac-assisted change reached the recipient while locked
in one short trial. Keeping an existing simulation through the transition to
lock failed in the first trial. These test different behaviors. The second
build also added background reporting. We cannot attribute the different
outcomes to lock order alone. Treat actual location disclosure as possible
at any time. Do not promise uninterrupted sharing or phone-only operation.

## Reading the results

- The whole reported accuracy circle must fit inside the 100 m target for a
  match. A circle overlapping the boundary is inconclusive.
- A fix older than 30 seconds loses its current status. A stationary location
  can produce few callbacks. A stale fix alone cannot establish a disconnect.
- The simulation flag describes the last fix from Core Location. An absent or
  negative flag does not prove that the location is genuine.
- Background matches count fresh fixes delivered after the app entered the
  background. A background callback cannot distinguish a screen lock from
  switching apps. Log lock and unlock times independently. The latest background
  interval resets each time iGPS enters the background. Read it before leaving
  iGPS again. An empty interval is inconclusive.
- The longest gap ends at the last delivered fix. Check the last fix time for
  the current gap. If the app restarts, record the interruption.

## Physical test sequence

Use a controlled test window. Simulation can affect other location-dependent
apps and existing recipients. Do not rely on simulated positioning for navigation.
Only use a willing test recipient. Avoid recording names, account IDs or actual
addresses. If a recipient is unavailable, mark the People result unverified.

1. **Baseline.** In Find My → Me check the sharing source without changing it.
   Launch iGPS from Xcode with no simulated location. Start a check and verify
   a fresh baseline. Check the recipient's People view for a current timestamp.
2. **Mac attached.** Once ready for a device-wide test, select Brooklyn in
   Xcode's Debug → Simulate Location menu. The project includes `Brooklyn.gpx`.
   Confirm a new local fix, check Maps, then independently check People on
   the recipient's device. Record each result separately.
3. **Lock.** Record start time and lock the source phone. Have the recipient
   check for updated timestamps after 1 and 5 minutes. Unlock and compare
   the last background fix to the interval. Repeat longer only after a short pass.
4. **Disconnect.** Leaving USB alone is insufficient if Xcode still has a
   wireless session. End the debugger, move off the Mac's network and compare
   fresh observations on cellular. Distinguish a retained pin from the ability
   to choose a new location independently. This app has no standalone setter.
5. **Restore.** Clear the debugger's simulated location with None or Don't
   Simulate Location, as applicable. Stop the debugger. Verify fresh normal
   readings locally and with the recipient. If the location is still wrong,
   restart the phone and recheck. Stop the monitor after verification.

For repeatability, alternate the two lock orders on the same build with a
confirmed return to baseline between runs. Record elapsed time, connection,
last background fix time, recipient match and update age. Check the recipient
before unlocking. A fix arriving after the phone is already locked tests
delivery. Rechecking an earlier pin through a lock tests persistence.

**Decision rule.** A successful Mac test only establishes Mac-assisted behavior.
Standalone success requires a fresh change initiated away from the Mac and
verified by the recipient. No finite test proves indefinite persistence. iOS may
suspend or terminate apps. Do not assume a location will stay private after a
session interruption.

## References

- [Apple developer account limits](https://developer.apple.com/help/account/basics/about-your-developer-account)
- [Core Location simulation flag](https://developer.apple.com/documentation/corelocation/cllocationsourceinformation/issimulatedbysoftware)
- [Background location delivery](https://developer.apple.com/documentation/corelocation/handling-location-updates-in-the-background)
- [Find My sharing and Live Location](https://support.apple.com/en-us/105104)

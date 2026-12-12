# Garmin facts

All SDK paths in this document are relative to the unpacked Connect IQ
SDK 9.3.1. The version is in `bin/version.txt`. The top-level HTML files
redirect to the local guides under `doc/docs`. See `CoreTopics.html`,
`ConnectIQBasics.html`, and `ReferenceGuides.html`.

## App types and delivery

| Fact checked in the SDK | Effect here | SDK files |
| --- | --- | --- |
| `Communications.registerForPhoneAppMessages()` is API 1.4.0. It delivers each waiting message when a listener is registered, then each new arrival. The module lists Watch App, Widget, Glance, Background, Audio Content Provider, and Data Field. Foreground data fields get the module at API 5.0.0. The callback has no narrower runtime list in this reference | Use a watch app and a separate data field. Both manifests use API 5.0.0. The glance reads the watch app's storage | `doc/Toybox/Communications.html`, `doc/Toybox/Communications/PhoneAppMessage.html`, `doc/Toybox/Communications/Message.html`, `samples/Comm/source/CommApp.mc` |
| The watch-face foreground runtime is absent from the Communications list. The watch-face manifest requires Background alongside Communications. A face can do communications in its service, and the SDK documents a phone-message service event on supported devices. The SDK FAQ says only the selected face runs its background service | The foreground listener cannot implement a face. An indirect background face is possible. This project uses the permitted data field for its extra surface | `doc/Toybox/Communications.html`, `bin/projectInfo.xml`, `doc/Toybox/Background.html`, `doc/Toybox/System/ServiceDelegate.html`, `doc/docs/Connect_IQ_FAQ/How_Do_I_Create_a_Connect_IQ_Background_Service.html`, `bin/templates/watchface/settings/source/Background.mc` |
| The background phone-message event is API 3.2.0. It calls `System.ServiceDelegate.onPhoneAppMessage()`. A service can be terminated to free memory and has a 30-second ceiling. Temporal events are at least five minutes apart. The SDK documents a startup exception for a time specified by `Moment` in a watch app or widget. `Background.exit(data)` can pass about 8 KB. The 255-byte limit belongs to the wake-prompt text | Register the message event for the watch app, save its payload and exit with null. No service timers, wake prompts, or background alarm guarantees | `doc/docs/Core_Topics/Backgrounding.html`, `doc/Toybox/Background.html`, `doc/Toybox/System/ServiceDelegate.html`, `doc/Toybox/Application/AppBase.html`, `samples/BackgroundTimer/source/BackgroundTimerApp.mc`, `samples/BackgroundTimer/source/BackgroundTimerBackground.mc` |
| Messages use a per-app mailbox. The Android Mobile SDK uses Garmin Connect Mobile for paired devices and delivers to the matching app. Supported Java objects include `Map` and `List`. Sending returns a status through a listener. The local Android and watch references give no numeric phone-message limit, mailbox depth, or delivery latency guarantee | Send native dictionaries. Use a 2,048-byte compact JSON project budget and validate real native payloads on hardware. Handle send errors and keep age tied to the actual observation | `doc/docs/Core_Topics/Mobile_SDK_for_Android.html`, `doc/docs/Core_Topics/Communicating_with_Mobile_Apps.html`, `doc/Toybox/Communications.html`, `doc/Toybox/Communications/ConnectionListener.html`, `samples/Comm/source/CommDelegate.mc` |
| A glance uses `AppBase.getGlanceView()` and `WatchUi.GlanceView` from API 3.1.0. On API 4.0+ apps and widgets need a glance implementation to appear in the list. A glance has a bounded drawing context. The system can suspend it, and some devices ignore its `requestUpdate()` | Build it in the same watch app. Read storage and recompute age on every redraw. The foreground timer is only in the open watch app | `doc/docs/Core_Topics/Glances.html`, `doc/Toybox/WatchUi/GlanceView.html`, `doc/Toybox/Application/AppBase.html`, `doc/docs/Monkey_C/Annotations.html` |
| Device apps and audio content providers can publish up to four complications at API 4.2.0 by declaring resources and the ComplicationPublisher permission. Watch faces can subscribe with ComplicationSubscriber. The SDK lists all six selected devices for the Complications module. A complication consumer controls rendering | A publisher could publish data received by the watch app. The chosen data field controls its own age and styling inside an activity | `doc/docs/Core_Topics/Complications.html`, `doc/Toybox/Complications.html`, `bin/projectInfo.xml`, `bin/resources.xsd`, `samples/ConfigurableWatchFace/source/ConfigurationWatchFaceView.mc` |
| Data fields have activity-specific bounds and obscured edges in some layouts. A complex data field gets activity info about once per second through `compute()` | Draw only age-bearing values in fields with space for them. The field has its own app ID and storage. It can receive a separate copy of the snapshot while running | `doc/Toybox/WatchUi/DataField.html`, `doc/docs/Device_Reference/fr265.html`, `bin/templates/datafield/complex/source/View.mc`, `samples/SimpleDataField/source/SimpleDataFieldView.mc` |
| Persistent `Application.Storage` is API 2.4.0. The total object store limit varies by device. Each stored value is limited to 32 KB. Background access requires API 3.2.0 support. Cross-instance changes can call `onStorageChanged()` from API 3.2.0 | Store each writer’s latest snapshot and accepted alarm IDs together. Keep separate foreground and background slots and select the newest snapshot by send time. Store foreground alarm actions separately | `doc/Toybox/Application/Storage.html`, `doc/Toybox/Application/AppBase.html`, `doc/docs/Core_Topics/Persisting_Data.html`, `samples/ApplicationStorage/source/ApplicationStorage.mc` |

## Targets and sensors

The device-reference files confirm each ID and round screen. They list 65,536
bytes each for the glance and background runtimes and 786,432 for the watch
app. The field budget is 131,072 on `fenix847mm` and 262,144 on the other
five targets. These are execution memory budgets. See
`doc/docs/Device_Reference/fenix7.html`, `fenix847mm.html`, `fr265.html`,
`fr965.html`, `venu3.html`, and `vivoactive5.html` in that directory.

| Sensor | Documented access | SDK files |
| --- | --- | --- |
| Heart rate | A watch app can use the live Sensor API with permission. The Sensor module lists Watch App, Widget, Glance, Background, Audio Content Provider, and Data Field as contexts. Function-level restrictions still apply. The data-field-safe route is `Activity.Info.currentHeartRate`, which can be null. Recorded BPM may also be read on supported devices through `SensorHistory.getHeartRateHistory()` with the applicable manifest permission, or `ActivityMonitor.getHeartRateHistory()`. The manifest permits SensorHistory for faces as well | `doc/Toybox/Sensor.html`, `doc/Toybox/Sensor/Info.html`, `doc/Toybox/Activity/Info.html`, `doc/Toybox/ActivityMonitor.html`, `doc/Toybox/SensorHistory.html`, `bin/projectInfo.xml`, `samples/SimpleDataField/source/SimpleDataFieldView.mc` |
| Beat intervals | `Sensor.registerSensorDataListener()` supports `:heartBeatIntervals`. `HeartRateData.heartBeatIntervals` is a batch of milliseconds on supported devices, with no per-beat timestamp in that object. The method is documented to crash in data fields. The watch-face foreground does not have the Sensor module | `doc/Toybox/Sensor.html`, `doc/Toybox/Sensor/HeartRateData.html`, `doc/Toybox/Sensor/SensorData.html`, `bin/projectInfo.xml` |
| Accelerometer | A foreground watch app can read `Sensor.Info.accel` where present or request high-frequency accelerometer samples and optional timestamps with `registerSensorDataListener()`. The callback period is at most four seconds and the rate is device dependent. Both `getInfo()` and that listener are documented to crash in a data field | `doc/Toybox/Sensor.html`, `doc/Toybox/Sensor/Info.html`, `doc/Toybox/Sensor/AccelerometerData.html`, `samples/AccelMag/source/` |
| Raw optical PPG | The documented heart-rate data exposes BPM or beat intervals. The Sensor and SensorLogging APIs checked here expose no raw optical waveform | `doc/Toybox/Sensor.html`, `doc/Toybox/Sensor/HeartRateData.html`, `doc/Toybox/Sensor/SensorData.html`, `doc/Toybox/SensorLogging.html` |

The phone contract reserves optional sensor messages. This build requests no
sensor permissions and advertises no sensor streams. The background module
list alone does not establish that a watch face or service can continuously
collect live sensor samples.

## Presentation APIs

- The watch app uses the manifest, resource and app patterns in
  `bin/templates/watch-app/simple/`. The device field follows
  `bin/templates/datafield/complex/`. The Analog sample shows the separate
  watch-face lifecycle in `samples/Analog/source/AnalogApp.mc` and
  `samples/Analog/source/AnalogView.mc`.
- Text, lines, circles, and sizes use `Graphics.Dc`. Its colors are 24-bit RGB,
  so the Android ARGB palette is carried over as its RGB channels. Device
  color depth can quantize them. See `doc/Toybox/Graphics/Dc.html`,
  `doc/Toybox/Graphics.html`, and the target device references above.
- Display age uses UTC Unix seconds from `Time.now().value()`, converted to
  milliseconds with a Long. A foreground repeating timer asks the view to
  redraw while it is visible. See `doc/Toybox/Time.html`,
  `doc/Toybox/Time/Moment.html`, `doc/Toybox/Lang/Number.html`,
  `doc/Toybox/Timer/Timer.html`, and `doc/Toybox/WatchUi/View.html`.
- Menus and select events use the watch app's delegates. Compare
  `doc/Toybox/WatchUi.html`, `doc/Toybox/WatchUi/BehaviorDelegate.html`,
  `doc/Toybox/WatchUi/Menu2.html`, `doc/Toybox/WatchUi/Menu2InputDelegate.html`,
  and `doc/Toybox/WatchUi/MenuItem.html`.
- `Attention.vibrate()` is available to watch apps with a motor. It takes up
  to eight profiles. Forerunners may vibrate at a fixed duty cycle. This app
  uses one foreground pulse. See `doc/Toybox/Attention.html`,
  `doc/Toybox/Attention/VibeProfile.html`, and `samples/Attention/source/`.
- Core validation uses the APIs in `doc/Toybox/Lang/Dictionary.html`,
  `doc/Toybox/Lang/Array.html`, `doc/Toybox/Lang/String.html`,
  `doc/Toybox/Lang/Char.html`, and the numeric pages in `doc/Toybox/Lang/`.
  Native dictionaries use `Number` or `Long` for integer fields. Schema-valid
  absolute times are stored as `Long` and checked against the clock when
  applying a snapshot. Numeric strings, `Float` and `Double` are rejected for
  integer fields. The sender measures compact JSON with
  `String.toUtf8Array().size()`. Snapshot trimming takes the sender's compact
  encoder through `Lang.Method.invoke()` and keeps point prefixes using
  `Array.slice()` with an exclusive end index. See
  `doc/Toybox/Lang/Method.html` and `doc/docs/Monkey_C/Functions.html`.

## JSON vector resources

The SDK supports `<jsonData id="…" filename="…" />` and loads each resource
with `WatchUi.loadResource(Rez.JsonData.<id>)`. See
`doc/docs/Core_Topics/Resources.html`, `doc/Toybox/WatchUi.html`, and
`samples/JsonDataResources/resources/jsonData/jsonResources.xml` and
`samples/JsonDataResources/source/JsonDataResourcesView.mc`.
`test.jungle` adds the fixture and test directories via `base.resourcePath`
and `base.sourcePath`. The release jungles omit those directories. See
`doc/docs/Reference_Guides/Jungle_Reference.html`.

An offline check using SDK 9.3.1's `bin/monkeybrains.jar` JSON resource writer
and serializer round-tripped all 68 records. It preserved `1760000600001`
and `253402300800000` as exact Longs. The SDK writer can store a decimal as
32-bit `Float` when its conversion differs by less than `0.00001`, so a
resource can lose fractional precision. The decimal glucose fixture remains
floating point and `1e309` becomes a Double infinity for the finite-range
check. The fixtures remain byte-for-byte copies of the Android JSON. The
largest serialized record is the 14-step replay at 3,244 bytes. The test
runner loads each message individually and uses the foreground watch app's
786,432-byte execution budget. Resource loading and peak runtime memory
still need verification in the simulator.

Connect IQ gives the watch no way to tell one phone from another (RM12). The
documented `PhoneAppMessage` carries a payload and no peer identifier, and
`Application.Storage` belongs to the installed app on the watch: the SDK names
nothing that clears it when the watch pairs with a new phone, only that
`onAppInstall` and `onAppUpdate` run on install and update. Keep the state
across a phone change, then. GlucoPhone's `PhoneWatchSession` numbers alarms
per pairing (`a1`, `a2`, ...), so a new phone reuses the old phone's IDs, and it
takes an acknowledgement for an ID it has not issued yet. The watch therefore
trusts a remembered ID (a receipt, a prompt, a pending acknowledgement) only
within four hours of that ID's own time, and resends no acknowledgement more
than four hours older than the phone's latest snapshot. One ID lives at most one
repeat interval, two hours at GlucoPhone's longest. A new phone that reuses an
ID within four hours of the old one's last use is still mistaken for the old
pairing; IDs unique across pairings on the phone would close that. What a real
re-pair does to the storage still needs hardware verification. See
`doc/Toybox/Communications/PhoneAppMessage.html`,
`doc/Toybox/Communications/Message.html`, `doc/Toybox/Application/Storage.html`
and `doc/docs/Core_Topics/Application_and_System_Modules.html`.

The persistent histories grow with distinct alarm IDs. The SDK's 32 KB limit
per stored value and device-specific total store limit still apply. The two
snapshot slots guard against an older write overwriting the highest send time.
Delivery overlap and storage behavior during foreground/background handoff
still need hardware verification.

## Tools

- Garmin SDK Manager downloads the SDK and the device profiles separately
  after account login. Linux uses the SDK Manager tree under
  `~/.Garmin/ConnectIQ`. The compiler's device reader in
  `bin/monkeybrains.jar` names `compiler.json` and `simulator.json`.
  See `doc/docs/Readme/Getting_Started.html` and
  `doc/docs/Reference_Guides/Monkey_C_Command_Line_Setup.html`.
- On Linux `bin/connectiq` starts the graphical `bin/simulator`.
  `bin/monkeydo` wraps the Java loader and gives it the `bin/shell`
  transport executable. `shell` is a helper for the running simulator.
  The checked CLI guide and launcher document no native headless flag.
  The scripts run the graphical simulator in an Xvfb X11 display when
  `DISPLAY` is unset, and use an X11 screenshot of its window. This has
  yet to be verified end to end. Sources are `bin/connectiq`, `bin/monkeydo`,
  `bin/shell`, `bin/simulator`, and the command-line guide above.
- The documented phone injection is Android Debug Bridge with the separately
  distributed Mobile SDK and the simulator's Connection menu. The local
  `monkeydo` interface has no dictionary injection option. See
  `doc/docs/Core_Topics/Communicating_with_Mobile_Apps.html`,
  `doc/docs/Core_Topics/Mobile_SDK_for_Android.html`, and `bin/monkeydo`.
- Run No Evil is simulator-only. `(:test)` functions take a `Test.Logger`
  and return Boolean. Build with `monkeyc -t`, start the simulator, and run
  `monkeydo app.prg DEVICE -t`. See `doc/docs/Core_Topics/Unit_Testing.html`,
  `doc/Toybox/Test.html`, `doc/Toybox/Test/Logger.html`, `bin/monkeyc`,
  and `bin/monkeydo`.
- Sideload a signed device-specific PRG into `GARMIN/APPS` using USB. See
  `doc/docs/Connect_IQ_Basics/Your_First_App.html` and the signing section
  in `doc/docs/Reference_Guides/Monkey_C_Command_Line_Setup.html`.

The local device profiles are missing. Inspection of `bin/simulator` with
`ldd` also found unresolved glibc, libstdc++, WebKitGTK, libsoup,
JavaScriptCoreGTK, and libjpeg dependencies on the development host.

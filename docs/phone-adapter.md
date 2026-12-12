# GlucoPhone Android adapter

Implemented: `GarminBridge` in glucowatch-extra (d8e5aa1), shipped in GlucoPhone full-v0.1.29. It sends
each fresh snapshot to both app IDs below on every connected watch and passes the watch's requests and
acknowledgements to the phone's watch-link session. Not yet run against a watch (RM6).

Implement the Garmin transport alongside the existing Wear OS link. Use
[watch link v1](WATCH_LINK.md) and keep the binary RFCOMM transport on its
own version. Put the adapter, Garmin UI, and closed Connect IQ Mobile SDK
dependency in the **full** distribution. Keep the dependency and symbols out
of F-Droid build inputs and any tagged tree where its scanner rejects closed
SDKs. The Android repository's `AGENTS.md` governs that packaging.

## Devices and apps

| Target | App UUID | Use |
| --- | --- | --- |
| Gluco Garmin | `677e1631-f1ad-41d0-87d6-edd9d44ac1dd` | Watch app and its glance |
| Gluco Garmin Field | `477e5c9d-d742-40d7-badd-d3082b587505` | Optional activity data field |

Keep these IDs in sync with [the watch manifest](../manifest.xml) and
[the field manifest](../manifest-field.xml).

1. Obtain the Connect IQ instance in wireless mode with `ConnectIQ.getInstance`
   and `IQConnectType.WIRELESS`. Call
   `initialize(context, showInstallPrompt, ConnectIQListener)`. Wait for
   `onSdkReady()`. Handle `onInitializationError()` with the Garmin Connect
   Mobile install or upgrade state and `onSdkShutDown()` by clearing
   readiness.
2. Use `getKnownDevices()` to list watches already paired in Garmin Connect
   Mobile and `getConnectedDevices()` or `getStatus(device)` to check the
   connection. Let the user opt in and choose a device. Register
   `registerForDeviceEvents(device, listener)` for the chosen watch.
3. Call `getApplicationInfo(uuid, device, listener)` for the selected app IDs.
   Use the returned `IQApp` and handle `onApplicationNotInstalled()`. Ask
   the user to open the full watch app and select **Use phone data**. The SDK
   also documents `openApplication(device, app, listener)` to prompt the user.
   For the field, add it to an activity screen on the watch.
4. Call `registerForAppEvents(device, app, listener)` for each installed
   destination you enabled. The callback
   `onMessageReceived(device, app, List<Object>, status)` supplies a list
   of delivered objects. On `SUCCESS` inspect each dictionary. Verify
   `v`, `type`, fields and source against the enabled device and app.
   Unregister app and device events when the integration is disabled or its
   service stops. Keep one registration per destination.

These calls and callbacks come from SDK 9.3.1's
`doc/docs/Core_Topics/Mobile_SDK_for_Android.html`. Use the declarations in
the separately supplied Android Mobile SDK artifact for imports and
overload signatures.

## Snapshot flow

- Build the message from GlucoPhone's cached source and forecast state.
  Use the latest actual observation time, integer mg/dL and trend ordinal.
  Use a stable opaque source ID for an account/source combination. Change it
  if that identity changes. Send a snapshot with the new source even if its
  reading is absent. Map phone Demo to `source_state: "demo"`.
- Make the first snapshot on connection or reconnect, on a watch request,
  and when the selected reading, forecast, alarm, setting, or source state
  changes. Serialize each destination independently. Set
  `sent_ms = max(now, lastSentMs + 1)` and persist it per destination so a
  restart does not cause the watch to discard new data. Coalesce pending sends
  to the newest valid snapshot. Carry over relevant ack receipts.
- Use the user's unit and target, and send a forecast only for its actual
  base observation. Honor the requested horizon, up to 30 minutes from
  this watch implementation. Sort strictly by time, drop invalid points
  and omit the forecast if its first valid point falls after the first ten
  minutes. A `model_result` may carry a separate scalar output.
- Derive the alarm from the phone's alert rules and preferences. Include
  the kind, level, issue time and matching base. Keep the event ID stable
  across transmissions and never reuse it. Retire a superseded or cleared
  event. If the user configured a repeat, the phone decides when to issue a
  fresh event ID. The watch does not evaluate alert thresholds.
- Watch `request` messages advertise capabilities. The watch app asks on
  opening live mode and when the user requests an update. The field asks when
  loaded in the activity runtime. Use those capabilities to gate optional
  traffic. Both currently advertise no sensor or generic button upload. The
  full app supports `alarm_ack`. The field displays alarms.
- Persist an `alarm_ack` by its `source` and `alarm_id`. Apply duplicates
  idempotently and return the ID in `ack_ids` even if the alarm already
  cleared or the selected source changed. If that ID is still active, set
  `alarm.acknowledged` in the same snapshot. Keep a bounded recent receipt
  ledger and include up to eight IDs per snapshot. Prioritize a receipt for
  the most recently repeated ack so retries can drain. The watch retries while
  open, at roughly one attempt per minute when queued. A Mobile SDK send
  status alone does not clear its acknowledgement queue.

## Payload size and timing

Use `sendMessage(device, app, payload, IQSendMessageListener)`. Pass one
Java `Map<String, Object>` as the payload, with nested maps and lists, and
`Long` for epoch milliseconds. Use a single dictionary, matching
`PhoneAppMessage.data` on the watch. Encode the JSON sample as Java values
before sending. Watch and phone must preserve the types through the SDK.
Check the returned status in `onMessageStatus()`.

Start with a compact JSON budget of **2,048 bytes**. This is the advertised
project limit. Keep the reading and settings first, then an active alarm and
ack receipts. Drop forecast points from the end until one remains, then drop
the scalar model result, then the forecast. Skip the send if the remaining
snapshot exceeds the smaller logical budget. Apply the same order if the native
SDK requires a smaller payload. Test each firmware's native serializer with
worst-case nested maps and stale data. The local SDK does not give a numeric
native message or mailbox limit.

Keep one send in flight per app ID. As adapter defaults, allow two seconds
between sends to the same watch, then back off failed attempts by 15, 30 and
60 seconds while connected. Stop retries when disconnected and resume with the
latest state on reconnection. These are project pacing defaults. There is no
documented Garmin delivery deadline. A send success and an applied snapshot
are distinct events. Background reception and system glance redraw may occur
at different times. Never update `reading.t_ms` during retry.

## Simulator message test

This is the SDK's Android Debug Bridge route. It needs a small Android test
sender using the Mobile SDK's tethered / ADB edition. It does not need
production GlucoPhone data.

1. Start `connectiq` and load the watch PRG with
   `monkeydo bin/gluco-DEVICE.prg DEVICE`. Choose **Use phone data** in the
   watch app.
2. Attach the Android device over USB with debugging enabled. Run
   `adb forward tcp:7381 tcp:7381`. Reissue it after reconnecting.
3. In the test sender choose `IQConnectType.TETHERED` as shown in the Android
   guide. The cross-platform guide shows the older
   `IQCommProtocol.ADB_SIMULATOR` name and optional `setAdbPort()`. Use
   the names from the installed Mobile SDK edition. Initialize it, start
   **Connection → Start** in the simulator (Ctrl+F1), and resolve the app.
4. Send an object like this, constructing `now` once from
   `System.currentTimeMillis()` and `t = now - 120000` as Java longs.

   ```text
   { v: 1, type: "snapshot", sent_ms: now, source: "synthetic-1",
     source_state: "ok", reading: { t_ms: t, mgdl: 126, trend: 3 },
     settings: { unit: "mmol/L", low_mgdl: 70, high_mgdl: 180 },
     forecast: { base_ms: t, horizon_min: 15, model: "synthetic",
                 points: [ { t_ms: t + 300000, mgdl: 133.5 },
                           { t_ms: t + 900000, mgdl: 147 } ] } }
   ```

5. Expect a reading of 7.0 mmol/L and a rising arrow. Send a new snapshot
   with `source_state: "error"` and no reading to check cache aging. Close
   the app and send another snapshot to check the background mailbox and
   glance. Test alarm ack and reconnect before using live glucose data.

The SDK documents tethering in
`doc/docs/Core_Topics/Communicating_with_Mobile_Apps.html` and
`doc/docs/Core_Topics/Mobile_SDK_for_Android.html`. This injection path has
yet to be exercised here.

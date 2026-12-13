# Gluco Garmin

A Connect IQ watch app and glance for the glucose reading, trend, age,
forecast, and alarm state from GlucoPhone on Android. A separate data field
shows the reading and age in a running activity. The watch app starts by
waiting for the phone; its menu (Select) offers a labelled Demo mode with
synthetic readings, which works without an account, a phone, or a network.

**Status** — The app and the data field compile for all six targets with the
Connect IQ SDK 9.3.1, and the SDK tests pass on the simulator for each of them. Nothing
has run on a watch yet. GlucoPhone's phone side ships in its full build from
full-v0.1.29 (Connect IQ Mobile SDK, both app IDs); the F-Droid build has none.
The open watch app can vibrate for an active alarm. The glance and data field
display alarm state where it fits.

Not a medical device.

## Screenshots

Simulator captures with the built-in demo or a synthetic phone message, so every value is synthetic. More devices and surfaces follow in
[docs/images/screenshots](docs/images/screenshots/README.md).

All on a fēnix 7 (260 × 260, the smallest target):

| Glance, demo | Full app, demo |
|---|---|
| ![Gluco Garmin's glance on a fēnix 7 in the simulator: 7.0 mmol/L with a rising arrow, 6 min old, demo, no alarm, and a small forecast graph](docs/images/screenshots/fenix7-glance.jpg) | ![Gluco Garmin's full app on a fēnix 7 in the simulator: Glucose / Demo, 7.0 mmol/L with a rising arrow, 3 min old, a dashed grey forecast between dotted target lines, Forecast +20 min, No alarm](docs/images/screenshots/fenix7-app.jpg) |
| **Data field, no phone yet** | **Data field, a synthetic high reading sent as a phone message** |
| ![Gluco Garmin Field as a full-screen data field on a fēnix 7 in the simulator, before any phone data: Waiting for phone](docs/images/screenshots/fenix7-field.jpg) | ![Gluco Garmin Field on a fēnix 7 in the simulator after a synthetic phone message: 10.5 mmol/L with a rising arrow in orange, 2 min old, Warning: High](docs/images/screenshots/fenix7-field-reading.jpg) |
| **Four fields (layout "4 Fields C"), the same reading** | |
| ![Gluco Garmin Field in all four slots of a four-field layout on a fēnix 7 in the simulator: the top quarters show 10.5 with a rising arrow, the bottom quarters 10.5 mmol/L and High! in orange](docs/images/screenshots/fenix7-field-four.jpg) | |

The other five targets: glance and full app in demo, and the data field with the same synthetic high reading:

| Target | Glance, demo | Full app, demo | Data field, synthetic high reading |
|---|---|---|---|
| fēnix 8 47 mm | ![Gluco Garmin's glance on a fēnix 8 47 mm in the simulator: 7.0 mmol/L rising, demo, no alarm, a small forecast graph](docs/images/screenshots/fenix847mm-glance.jpg) | ![Gluco Garmin's full app on a fēnix 8 47 mm in the simulator: Glucose / Demo, 7.0 mmol/L, forecast +20 min, no alarm](docs/images/screenshots/fenix847mm-app.jpg) | ![Gluco Garmin Field on a fēnix 8 47 mm in the simulator: 10.5 mmol/L rising, 2 min, Warning: High](docs/images/screenshots/fenix847mm-field-reading.jpg) |
| Forerunner 265 | ![Gluco Garmin's glance on a Forerunner 265 in the simulator: 7.0 mmol/L rising, demo, no alarm, a small forecast graph](docs/images/screenshots/fr265-glance.jpg) | ![Gluco Garmin's full app on a Forerunner 265 in the simulator: Glucose / Demo, 7.0 mmol/L, forecast +20 min, no alarm](docs/images/screenshots/fr265-app.jpg) | ![Gluco Garmin Field on a Forerunner 265 in the simulator: 10.5 mmol/L rising, 2 min, Warning: High](docs/images/screenshots/fr265-field-reading.jpg) |
| Forerunner 965 | ![Gluco Garmin's glance on a Forerunner 965 in the simulator: 7.0 mmol/L rising, demo, no alarm, a small forecast graph](docs/images/screenshots/fr965-glance.jpg) | ![Gluco Garmin's full app on a Forerunner 965 in the simulator: Glucose / Demo, 7.0 mmol/L, forecast +20 min, no alarm](docs/images/screenshots/fr965-app.jpg) | ![Gluco Garmin Field on a Forerunner 965 in the simulator: 10.5 mmol/L rising, 2 min, Warning: High](docs/images/screenshots/fr965-field-reading.jpg) |
| Venu 3 | ![Gluco Garmin's glance on a Venu 3 in the simulator: 7.0 mmol/L rising, demo, no alarm, a small forecast graph](docs/images/screenshots/venu3-glance.jpg) | ![Gluco Garmin's full app on a Venu 3 in the simulator after a synthetic phone message: Glucose, 10.5 mmol/L rising in orange, 2 min, forecast +20 min, Warning: High, Select: ack](docs/images/screenshots/venu3-app.jpg) | ![Gluco Garmin Field on a Venu 3 in the simulator: 10.5 mmol/L rising, 2 min, Warning: High](docs/images/screenshots/venu3-field-reading.jpg) |
| vívoactive 5 | ![Gluco Garmin's glance on a vívoactive 5 in the simulator: 7.0 mmol/L rising, demo, no alarm, a small forecast graph](docs/images/screenshots/vivoactive5-glance.jpg) | ![Gluco Garmin's full app on a vívoactive 5 in the simulator after a synthetic phone message: Glucose, 10.5 mmol/L rising in orange, 2 min, forecast +20 min, Warning: High, Select: ack](docs/images/screenshots/vivoactive5-app.jpg) | ![Gluco Garmin Field on a vívoactive 5 in the simulator: 10.5 mmol/L rising, 2 min, Warning: High](docs/images/screenshots/vivoactive5-field-reading.jpg) |

A high alarm after it was acknowledged, in the full app on a Forerunner 265. Before RM5 this line read
"Warning: High (Acknowledged)" and ran past both edges of the round screen; it now steps down to the
longest label that fits:

| Full app, acknowledged high alarm |
|---|
| ![Gluco Garmin's full app on a Forerunner 265 in the simulator after a synthetic phone message: Glucose, 10.5 mmol/L in orange with a rising arrow, 2 min old, forecast +20 min, Warning High (Ack) in orange](docs/images/screenshots/fr265-app-alarm-acked.jpg) |

## Build on Linux

1. Install Connect IQ SDK 9.3.1 and a Java runtime (Garmin's command-line guide
   specifies Java 11 or later). In Garmin SDK Manager, sign in with a Garmin
   account and download the target devices. The Linux profiles go in
   `~/.Garmin/ConnectIQ/Devices`. Update the watch firmware to support
   Connect IQ API 5.0 or later.
2. Generate a developer key outside the repository. Keep the DER file private
   and use the same key for upgrades.

   ```bash
   umask 077
   mkdir -p "$HOME/.config/gluco-garmin"
   openssl genrsa -out "$HOME/.config/gluco-garmin/developer_key.pem" 4096
   openssl pkcs8 -topk8 -inform PEM -outform DER -nocrypt \
     -in "$HOME/.config/gluco-garmin/developer_key.pem" \
     -out "$HOME/.config/gluco-garmin/developer_key.der"
   ```

3. Set the SDK directory to the directory containing `bin/monkeyc`. Build
   one device or all targets.

   ```bash
   export CIQ_SDK=/path/to/connectiq-sdk
   export CIQ_KEY="$HOME/.config/gluco-garmin/developer_key.der"
   export CIQ_DEVICE=fr265
   ./scripts/build.sh
   ./scripts/build.sh "$CIQ_SDK" "$CIQ_KEY" all
   ```

   The outputs are `bin/gluco-DEVICE.prg` and
   `bin/gluco-field-DEVICE.prg`. Target IDs are `fenix7`, `fenix847mm`,
   `fr265`, `fr965`, `venu3`, and `vivoactive5`.

## Test and capture

Run on a Linux system that can launch the SDK simulator. Install `xwininfo`
(x11-utils) and GNU `timeout`. Where the host's C library is older than the
simulator needs, set `CIQ_IMAGE` to an Apptainer image that has Java, Xvfb,
`xvfb-run`, `xauth`, `xwininfo` and ImageMagick; the scripts then run inside it. The
screenshot script also needs ImageMagick. With no
`DISPLAY`, install Xvfb, `xvfb-run`, and `xauth`. Close any open Connect IQ
simulator first.

```bash
./scripts/test.sh
./scripts/sim.sh
```

The test script uses `test.jungle` to build with `monkeyc -t` and runs the
suite with `monkeydo -t`. It checks every shared valid and invalid message and
replays every step of `state.json`. It loads message vectors one at a time
and loads the state replay as a single resource. The watch and field build
files omit both the fixtures and the test source. The second script opens the
built watch app, captures the simulator window to `bin/gluco-DEVICE.jpg`, and
exits. On a fresh simulator install the watch app shows "Waiting for phone". Committed
captures, and how they were made, are in
[docs/images/screenshots](docs/images/screenshots/README.md). Each script
accepts `--help`.

When device profiles are available, build both release projects and run the test
suite on `fenix7`, the smallest target at 260 × 260. Inspect the watch app,
glance, and smallest activity field for clipped unit, age, and alarm text.
Check forecast layout in the app and glance. On hardware, check that native
Mobile SDK dictionaries preserve millisecond Longs and that foreground and
background deliveries preserve snapshot order and alarm receipts across source
switches and restarts, and that an alarm acknowledged and then left with the app
closed reaches the phone once its next snapshot arrives (the background service
resends it). Record simulator and hardware results separately.

For an interactive session, start `"$CIQ_SDK/bin/connectiq"` and run
`"$CIQ_SDK/bin/monkeydo" "bin/gluco-${CIQ_DEVICE}.prg" "$CIQ_DEVICE"` in
another terminal. The
[phone adapter guide](docs/phone-adapter.md#simulator-message-test) describes
how to inject a synthetic phone snapshot over the SDK's Android Debug Bridge
transport.

## Sync the watch-link spec

After the Android spec change has been reviewed, run this against the local
Android checkout. The script runs Python through uv and checks the version heading
against `SPEC_VERSION` before updating the copy.

```bash
./scripts/sync_spec.sh /path/to/glucowatch
```

This copies the spec and synthetic JSON vectors, then regenerates the resource
index and test catalog. The JSON is unchanged. SDK 9.3.1 preserves the vector
millisecond integers as `Lang.Long`. Decimal resources can be rounded to
`Lang.Float`. See [Garmin facts](docs/garmin-facts.md#json-vector-resources).

## Install on your watch

Connect the watch by USB. Copy the device-specific watch app PRG to
`GARMIN/APPS` on the watch, then safely eject or disconnect it. Use a short
filename such as `GLUCO.PRG` if needed. Open **Gluco Garmin** once from the app
list and use the watch's glance settings to add it. To try the data field,
sideload its PRG as well, then add **Gluco Garmin Field** to an activity's data
screens. Give the two PRGs different names.

## Connect a phone

Once the adapter is built, pair the watch in Garmin Connect on Android,
select the device in GlucoPhone's Garmin setup, and open the watch app.
Press Select or open the app menu, then choose **Use phone data**. The app
can request a refresh from that menu. Use Select when prompted to acknowledge
an alarm. The app keeps the last snapshot on the watch and greys the value
once it is older than ten minutes.

The phone adapter requires Garmin's closed Connect IQ Mobile SDK and Garmin
Connect Mobile. The adapter belongs only in GlucoPhone's **full** build.
The F-Droid build must exclude the adapter and SDK. The
[adapter brief](docs/phone-adapter.md) covers the phone work.

[Watch link v1](docs/WATCH_LINK.md) defines the contract.
[Garmin facts](docs/garmin-facts.md) records the local SDK evidence.
Licensed under [Apache-2.0](LICENSE).

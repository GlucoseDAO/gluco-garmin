# Gluco Garmin

A Connect IQ watch app and glance for the glucose reading, trend, age,
forecast, and alarm state from GlucoPhone on Android. A separate data field
shows the reading and age in a running activity. The watch app starts in
labelled Demo mode with synthetic readings. Demo works without an account,
a phone, or a network.

**Status:** Source and tests are written. The project has yet to be compiled
or run on a simulator or watch. GlucoPhone's Garmin adapter still needs to
be implemented. The open watch app can vibrate for an active alarm. The
glance and data field display alarm state where it fits.

Not a medical device.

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

Run on a Linux system that can launch the SDK simulator. Install `xdotool`
and GNU `timeout`. The screenshot script also needs ImageMagick. With no
`DISPLAY`, install Xvfb, `xvfb-run`, and `xauth`. Close any open Connect IQ
simulator first.

```bash
./scripts/test.sh
./scripts/sim.sh
```

The test script compiles the watch project with `monkeyc -t` and runs it
with `monkeydo -t`. The second script opens the built watch app, captures the
simulator window to `bin/gluco-DEVICE.png`, and exits. On a fresh simulator
install the watch app displays Demo. Each script accepts `--help`.

For an interactive session, start `"$CIQ_SDK/bin/connectiq"` and run
`"$CIQ_SDK/bin/monkeydo" "bin/gluco-${CIQ_DEVICE}.prg" "$CIQ_DEVICE"` in
another terminal. The
[phone adapter guide](docs/phone-adapter.md#simulator-message-test) describes
how to inject a synthetic phone snapshot over the SDK's Android Debug Bridge
transport.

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

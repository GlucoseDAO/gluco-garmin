# Simulator screenshots

Captured from the Connect IQ SDK 9.3.1 simulator with the app's built-in demo, so every value in them is
synthetic. File names are `<device>-<surface>.jpg`, where the surface is `glance`, `app` or `field`.

| File | Device | Surface | State |
|---|---|---|---|
| `fenix7-glance.jpg` | fēnix 7 (260 × 260, the smallest target) | glance | demo reading, 6 min old, no alarm |
| `fenix7-app.jpg` | fēnix 7 | full app | demo reading, 5 min old, forecast +20 min between the target lines, no alarm |
| `fenix7-field.jpg` | fēnix 7 | data field, full screen | no phone data yet: Waiting for phone (the field has no demo) |
| `fenix7-field-reading.jpg` | fēnix 7 | data field, full screen | `snapshot-high.json` sent as a phone message: 190 mg/dL, 2 min old, high warning |
| `fenix847mm-app.jpg`, `fenix847mm-field-reading.jpg` | fēnix 8 47 mm | full app; data field | demo; `snapshot-high.json` |
| `fr265-app.jpg`, `fr265-field-reading.jpg` | Forerunner 265 | full app; data field | demo; `snapshot-high.json` |
| `fr965-app.jpg`, `fr965-field-reading.jpg` | Forerunner 965 | full app; data field | demo; `snapshot-high.json` |
| `venu3-app.jpg`, `venu3-field-reading.jpg` | Venu 3 | full app; data field | demo; `snapshot-high.json` |
| `vivoactive5-app.jpg`, `vivoactive5-field-reading.jpg` | vívoactive 5 | full app; data field | demo; `snapshot-high.json` |

`snapshot-high.json` is a synthetic watch-link snapshot. Its times are written as `@NOW@` and
`@NOW+-SECONDS@` and are filled in at capture time, so the reading is fresh when it arrives.

## Making them

On a host whose C library is too old for the simulator, as on a RHEL 9 cluster, run the scripts inside an
Apptainer image built from Ubuntu 24.04 with `openjdk-21-jre-headless xvfb xauth x11-utils xdotool imagemagick
libwebkit2gtk-4.1-0 libsoup-3.0-0 libjpeg-turbo8 libgtk-3-0 libusb-1.0-0`. Point `CIQ_IMAGE` at it and leave
`DISPLAY` unset:

```bash
export CIQ_SDK=/path/to/connectiq-sdk CIQ_KEY=/path/to/developer_key.der CIQ_IMAGE=/path/to/ciq.sif
./scripts/build.sh "$CIQ_SDK" "$CIQ_KEY" fenix7
CIQ_GLANCE=1 ./scripts/sim.sh "$CIQ_SDK" fenix7 bin/gluco-fenix7.prg docs/images/screenshots/fenix7-glance.jpg
CIQ_GLANCE=0 ./scripts/sim.sh "$CIQ_SDK" fenix7 bin/gluco-fenix7.prg docs/images/screenshots/fenix7-app.jpg
CIQ_DISMISS=1 ./scripts/sim.sh "$CIQ_SDK" fenix7 bin/gluco-field-fenix7.prg docs/images/screenshots/fenix7-field.jpg
CIQ_DISMISS=1 CIQ_MESSAGE=docs/images/screenshots/snapshot-high.json \
    ./scripts/sim.sh "$CIQ_SDK" fenix7 bin/gluco-field-fenix7.prg docs/images/screenshots/fenix7-field-reading.jpg
```

`CIQ_DISMISS=1` presses Return before the capture. This closes the simulator's dialog "There is no data
connection", which appears over the screen as soon as a PRG sends to the phone (the data field does on
load); a first capture showed only a black band there. `CIQ_MESSAGE=FILE` sends FILE through the simulator's Simulation > Phone App Message, which is the
same delivery path the app uses for phone messages. It is driven with `xdotool`: the menu sits at fixed
positions, and the dialog is found by its title. `CIQ_GLANCE=1` makes the simulator open the glance and `CIQ_GLANCE=0` the full app; this is the
simulator's Glance Launch Mode, which is kept in `~/.Garmin/ConnectIQ/simulator.ini`. `sim.sh` starts the simulator under Xvfb, loads the PRG and captures the simulator window. On a host with
a recent C library and a display, leave `CIQ_IMAGE` unset.

# Simulator screenshots

Captured from the Connect IQ SDK 9.3.1 simulator with the app's built-in demo, so every value in them is
synthetic. File names are `<device>-<surface>.jpg`, where the surface is `glance`, `app` or `field`.

| File | Device | Surface | State |
|---|---|---|---|
| `fenix7-glance.jpg` | fēnix 7 (260 × 260, the smallest target) | glance | demo reading, 6 min old, no alarm |
| `fenix7-app.jpg` | fēnix 7 | full app | demo reading, 5 min old, forecast +20 min between the target lines, no alarm |
| `fenix7-field.jpg` | fēnix 7 | data field, full screen | no phone data yet: Waiting for phone (the field has no demo) |
| `fenix7-field-reading.jpg` | fēnix 7 | data field, full screen | `snapshot-high.json` sent as a phone message: 190 mg/dL, 2 min old, high warning |
| `fenix847mm-glance.jpg`, `fenix847mm-app.jpg`, `fenix847mm-field-reading.jpg` | fēnix 8 47 mm | glance; full app; data field | demo; demo; `snapshot-high.json` |
| `fr265-glance.jpg`, `fr265-app.jpg`, `fr265-field-reading.jpg` | Forerunner 265 | glance; full app; data field | demo; demo; `snapshot-high.json` |
| `fr965-glance.jpg`, `fr965-app.jpg`, `fr965-field-reading.jpg` | Forerunner 965 | glance; full app; data field | demo; demo; `snapshot-high.json` |
| `venu3-glance.jpg`, `venu3-app.jpg`, `venu3-field-reading.jpg` | Venu 3 | glance; full app; data field | demo; demo; `snapshot-high.json` |
| `vivoactive5-glance.jpg`, `vivoactive5-app.jpg`, `vivoactive5-field-reading.jpg` | vívoactive 5 | glance; full app; data field | demo; demo; `snapshot-high.json` |
| `fr265-app-alarm-acked.jpg` | Forerunner 265 | full app | `snapshot-high.json`, then acknowledged with Select: Warning High (Ack), the label stepped down to fit (RM5) |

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
positions, and the dialog is found by its title. `CIQ_KEYS="KEY ..."` presses xdotool keys before the message and `CIQ_AFTER` after it,
`CIQ_KEY_DELAY` seconds apart (3); Return is the select button. `CIQ_FRESH=1` clears the simulator's stored
state for every app (its `sys.nfm` and the PRG's data files), so the app starts waiting for phone data with
no alarm (since RM11). The full app's demo captures go through the menu on a button watch:

```bash
CIQ_KEY_DELAY=6 CIQ_FRESH=1 CIQ_GLANCE=0 CIQ_KEYS="Return Return Return Down Return" \
    ./scripts/sim.sh "$CIQ_SDK" fenix7 bin/gluco-fenix7.prg docs/images/screenshots/fenix7-app.jpg
```

Two Returns close the dialogs, the third opens the menu, and Down and Return pick "Start demo". On the Venu 3
and vívoactive 5 the menu opens but a key does not pick an item, which takes a tap, so their app captures
show the synthetic phone message instead (`CIQ_KEYS="Return Return" CIQ_MESSAGE=docs/images/screenshots/snapshot-high.json`).
The data field in a multi-field layout goes through the simulator's Data Fields > Layout menu, which fills
every slot with the field: `CIQ_CLICKS` clicks window points, or presses `key:NAME`, after the message, and
`CIQ_SCREEN=1` captures the whole screen instead of the window (the menu opens in a window of its own):

```bash
CIQ_FRESH=1 CIQ_DISMISS=1 CIQ_MESSAGE=docs/images/screenshots/snapshot-high.json \
    CIQ_CLICKS="250,12 key:Down key:Right 440,212" \
    ./scripts/sim.sh "$CIQ_SDK" fenix7 bin/gluco-field-fenix7.prg docs/images/screenshots/fenix7-field-four.jpg
```

Data Fields sits at 250,12 in the window; Down and Right open its Layout list, whose entries sit 25 px apart
from "2 Fields" at 440,62 ("3 Fields A" 87, "B" 112, "C" 137, "4 Fields A" 162, "B" 187, "C" 212, "5 Fields"
237, "6 Fields" 262). The acknowledged alarm is taken on a button watch with:

```bash
CIQ_KEY_DELAY=6 CIQ_FRESH=1 CIQ_GLANCE=0 CIQ_KEYS="Return Return" CIQ_MESSAGE=docs/images/screenshots/snapshot-high.json \
    CIQ_AFTER="Return Return" ./scripts/sim.sh "$CIQ_SDK" fr265 bin/gluco-fr265.prg docs/images/screenshots/fr265-app-alarm-acked.jpg
```

The two Returns before the message close the simulator's "no data connection" dialogs; after it, the two
Returns close a dialog and acknowledge (Return is Select). With 3 s between keys the capture could come before the redraw. On
the Venu 3 the same command shows the alarm ("Warning: High", "Select: ack") but Return does not acknowledge
it and a dialog stays over the middle, so the touch watches have no alarm capture (RM15). `CIQ_GLANCE=1` makes the simulator open the glance and `CIQ_GLANCE=0` the full app; this is the
simulator's Glance Launch Mode, which is kept in `~/.Garmin/ConnectIQ/simulator.ini`. `sim.sh` starts the simulator under Xvfb, loads the PRG and captures the simulator window. On a host with
a recent C library and a display, leave `CIQ_IMAGE` unset.

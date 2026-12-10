# Simulator screenshots

Captured from the Connect IQ SDK 9.3.1 simulator with the app's built-in demo, so every value in them is
synthetic. File names are `<device>-<surface>.jpg`, where the surface is `glance`, `app` or `field`.

| File | Device | Surface | State |
|---|---|---|---|
| `fenix7-glance.jpg` | fēnix 7 (260 × 260, the smallest target) | glance | demo reading, 2 min old, no alarm |

Still to come: the full app on fenix7, which needs a key press in the simulator, and the data field, which
drew a blank band in its first capture (roadmap RM5), then the other five targets.

## Making them

On a host whose C library is too old for the simulator, as on a RHEL 9 cluster, run the scripts inside an
Apptainer image built from Ubuntu 24.04 with `openjdk-21-jre-headless xvfb xauth x11-utils imagemagick
libwebkit2gtk-4.1-0 libsoup-3.0-0 libjpeg-turbo8 libgtk-3-0 libusb-1.0-0`. Point `CIQ_IMAGE` at it and leave
`DISPLAY` unset:

```bash
export CIQ_SDK=/path/to/connectiq-sdk CIQ_KEY=/path/to/developer_key.der CIQ_IMAGE=/path/to/ciq.sif
./scripts/build.sh "$CIQ_SDK" "$CIQ_KEY" fenix7
./scripts/sim.sh "$CIQ_SDK" fenix7 bin/gluco-fenix7.prg docs/images/screenshots/fenix7-glance.jpg
```

`sim.sh` starts the simulator under Xvfb, loads the PRG and captures the simulator window. On a host with
a recent C library and a display, leave `CIQ_IMAGE` unset.

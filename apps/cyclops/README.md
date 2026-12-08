# cyclops — Falcon Perception camera app (QNX GUI)

`cyclops` is the graphical sibling of `xman`: a **camera** app that usually runs [Falcon-Perception-0.6B](https://huggingface.co/tiiuae/Falcon-Perception) **detection only** on live camera frames and takes actions.

## Pipeline

```
real camera (external_camera / USB UVC) ─┐
                                          ├─▶ QNX Sensor Framework ─▶ libcam ─▶ cyclops ─▶ Screen window (boxes + prompt)
virtual camera (file_camera raw MOV) ────┘                                  └─▶ agents/falcon.zig (Q5_K_M GGUF)
```

- Frames arrive only through the **QNX Camera Library** (`libcam`). Real cameras and the demo's virtual camera are consumed identically — the difference is the sensor-config
  unit type.
- The **virtual camera** is a `file_camera` sensor unit playing an uncompressed `640x360 @ 24fps` raw `argb` MOV (see `install/sensor_qemu_cyclops.conf`), so no on-target codec is needed.

## Decoupled inference

Inference (~1 fps at 640x360 on a decent system) is slower than the camera (24 fps), so detection runs on one frame at a time (`--infer-every N`) and the last boxes are held across the intervening frames — smooth 24 fps video with boxes refreshing about once per second.

## Build & run

```bash
# 1. GGUF (local, no download): ./python/venv/bin/python python/convert_falcon_gguf.py
# 2. build
./scripts/build.sh --app cyclops            # links with -lcam -lscreen, bakes the GGUF
# 3. deploy + home-screen icon (guest desktop must be up)
./apps/cyclops/install/install.sh
# 4. click the Cyclops video icon in the VNC desktop, or:
ssh -i ~/.qnx/qnx-env/key/qemu-key -p 2222 root@127.0.0.1
/data/qnxgui/cyclops --unit 2 --query car
```

## Status / validation needed on device

- `-lcam` must resolve from the container's SDP; `libcam.so` ships in the desktop SDP.
  If the link fails, add the desktop lib path.
- The `sensor` service startup with the custom conf is platform-specific (see
  `install/install.sh`).
- `camera_open` unit numbers: the virtual `file_camera` is unit 2 in the QEMU conf;
  USB cameras are unit 5 per the QNX workshop.
- Parity: `python/falcon_run.py` is the reference; `python/fixtures/` holds the frames.

# st - Simple Terminal  

st is a lightweight terminal emulator that aims to be simple and efficient.  

## Building Instructions 

### Building with QNX 8.0 SDP
#### Prerequisites

You need to have a local QNX SDP to build this project. To start, get a [QNX 8.0 license](https://www.qnx.com/products/everywhere/) and follow the offical instructions to install QNX 8.0 to your host machine.

Ensure cairo, freetype2, fontconfig and zlib are installed in your SDP.
You can do this from the QNX ports repository:
- https://github.com/qnx-ports/build-files/tree/main/ports/

#### Building Steps

```bash
# Clone repo
git clone https://gitlab.com/qnx/sample-apps/simple-terminal.git && cd simple-terminal

# Source the QNX environment
source <QNX-DIRECTORY>/qnxsdp-env.sh

# Build
make PLATFORM=<platform>
```
Notes:
- Set the MY_STAGE variable to add a staging directory for installation

#### Deployment

1. Copy binary to target:
```bash
scp qnx/build/nto/aarch64/le/st qnxuser@<target_IP>:~/bin
```
2. Launch:
```bash
./st
```

### Building with QNX Self-Hosted
#### Prerequisites
Ensure the necessary requirements are installed
```bash
sudo apk add cairo-dev freetype-dev fontconfig-dev qnx-zlib
```
#### Building Steps
Run the following to build st.
```bash
make
```
Install st with
```bash
sudo make install
```

### Building on Linux
#### Prerequisites
Ensure the necessary requirements are installed:
- cairo,
- freetype
- fontconfig
- zlib

#### Building Steps
Run the following to build st.
```bash
make
```
Install st with
```bash
sudo make install
```
See `README` for more information.

# Credits
Based on Aurélien APTEL <aurelien dot aptel at gmail dot com> bt source code.

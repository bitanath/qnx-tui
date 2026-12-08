---
license: other
license_name: qnx-documentation-derived
pretty_name: qnx-utilities
task_categories:
- text-generation
language:
- en
tags:
- qnx
- command-line
- sft
- conversational
size_categories:
- 1K<n<10K
configs:
- config_name: default
  data_files:
  - split: train
    path: qnx_utilities.jsonl
  - split: eval
    path: qnx_utilities_eval.jsonl
---

# qnx-utilities

Instruction/answer pairs for the `xman` QNX 8.0 command assistant, in two styles in the same dataset (one `messages` schema, split into train/eval):

- **ask** — a plain-language question -> a short explanation and a final `command:` line (`xman --ask`). Includes configuration files (viewed with `cat <path>`). QNX-specific utilities are tagged "(QNX-specific; does not generalize to Linux)".
- **action** — an ACTION plus log lines -> `command:` or exactly `no action` (`xman --tail FILE --action "..."`); 12 rows.

- Format: Hugging Face conversational SFT (`messages`, roles system/user/assistant).
- Splits: 5788 train, 652 eval.

## Provenance

Derived from the QNX SDP 8.0 Utilities Reference (https://www.qnx.com/developers/docs/8.0/com.qnx.doc.neutrino.utilities/topic/about.html); action rows also use `/dev/slog2/<severity>` (slogger2). The QNX documentation is (C) BlackBerry Limited; this dataset stores derived instruction/answer pairs (utility descriptions and syntax), not full page reproductions.

**Explanations (QNX / Linux)**

| command | question | type |
| --- | --- | --- |
| xzdec | decompress an xz compressed file quickly | QNX |
| xzcat | what does xzcat do? | QNX |
| xz | extract contents from an xz file | QNX |
| wpa_supplicant-version | what is the wpa_supplicant-version for? | QNX |
| wpa_supplicant-version | check if wpa supplicant runs in daemon mode | QNX |
| wpa_supplicant-version | how do i run the wifi supplicant as a user? | QNX |
| wpa_supplicant-version | show me the version info for the wifi client tool | QNX |
| wpa_supplicant-version | how do i specify the driver parameter file | QNX |
| wpa_supplicant-version | how do i tell wpa_supplicant-version which interface to use | QNX |
| wpa_supplicant-version | how do i see the help for wpa supplicant version | QNX |
| wpa_supplicant-version | how do i set the global control interface for this wifi tool | QNX |
| wpa_supplicant-version | show me the wpa supplicant version and save output to a file | QNX |
| wpa_supplicant-version | how do i specify the config file for the wifi supplicant | QNX |
| wpa_supplicant-version | how do I set the bridge interface name for the wpa client? | QNX |
| wpa_supplicant-version | check how many processes wpa_supplicant runs | QNX |
| wpa_supplicant-version | how to run wpa supplicant in the background | QNX |
| wpa_supplicant-version | how do i specify the pid file for wpa supplicant version | QNX |
| wpa_supplicant-version | check version without loading config file | QNX |
| wpa_supplicant-version | how do i set the p2p device config file path | QNX |
| wpa_supplicant-version | how do i list the supported drivers for wpa supplicant version | QNX |
| wpa_supplicant-version | how do i disable eapol key log output for debugging | QNX |
| wpa_supplicant-version | how do i set the group for wpa supplicant | QNX |
| wpa_supplicant-version | check wpa supplicant version using the driver option | QNX |
| wpa_supplicant-version | how do i set the ctrl interface path for wpa supplicant version | QNX |
| wpa_supplicant-version | how do i run wpa supplicant version in background | QNX |
| wpa_passphrase-version | help me with wpa_passphrase-version command | QNX |
| wpa_cli-version | what is wpa_cli-version command? | QNX |
| wpa_cli-version | how do i set the timeout for wpa_cli commands | QNX |
| wpa_cli-version | how to set the client socket path | QNX |
| wpa_cli-version | check wifi status using sockets in a custom directory | QNX |
| wpa_cli-version | how do i target a specific wifi interface with wpa cli | QNX |
| wpa_cli-version | show me the help for wpa cli | QNX |
| wpa_cli-version | how do i set the global ctrl socket path | QNX |
| wpa_cli-version | how do i set the pid file location for wpa cli | QNX |
| wpa_cli-version | set the ping interval for wpa_cli | QNX |
| wpa_cli-version | can i run wpa cli in the background | QNX |
| wipe | what does the wipe command do? | QNX |
| wipe | wipe the drive but skip cache coherency checks | QNX |
| wipe | show me verbose output when wiping | QNX |
| wipe | wipe the drive and unmount it automatically | QNX |
| wipe | test wiping the disk without actually erasing anything | QNX |
| wipe | wipe free space with 1024 byte unit size | QNX |
| wipe | wipe that drive using the insecure method | QNX |
| wipe | how do i wipe just the free space on the drive | QNX |
| wipe | list the wipe units for the target | QNX |
| wipe | how to use direct io for wiping | QNX |
| wipe | how to wipe media asynchronously | QNX |
| wdtkick | what does wdtkick do? | QNX |
| wdtkick | how do i make wdtkick show details | QNX |
| wdtkick | what is the register width for the watchdog timer kicker | QNX |
| wdtkick | how do i set the address for the watchdog timer | QNX |
| wdtkick | how do i set a write value for the watchdog timer | QNX |
| waitfor | what does waitfor actually do? | QNX |
| vpctl | what does vpctl actually do? | QNX |
| vmstat | what does vmstat do on qnx? | QNX |
| vmstat | show zeroed memory stats with vmstat | QNX |
| vmstat | how do i pause the vmstat output for 2 seconds | QNX |
| vmstat | show me the list of processes using vmstat | QNX |
| valgrind | how to use valgrind for debugging | QNX |
| usemsg | explain usemsg syntax | QNX |
| usemsg | show me verbose output for usemsg | QNX |
| usemsg | how do i get utc date when checking usage? | QNX |
| usemsg | how to import id values from a file into the executable | QNX |
| usemsg | how to use c source for usage messages | QNX |
| use | what does the use command do? | QNX |
| use | how do i check the source version of a binary | QNX |
| use | show usage messages for all running processes | QNX |
| use | how do i see the compile args for a binary | QNX |
| use | how do i check the build properties for a binary | QNX |
| use | how do i extract raw usage info for usemsg | QNX |
| usb | what does the usb command do? | QNX |
| usb | show details for only device 1 on the bus | QNX |
| usb | show usb devices on bus 1 | QNX |
| usb | show me the audio descriptors for my usb setup | QNX |
| usb | show me the vendor unique usb descriptors please | QNX |
| usb | how do i query a specific usb manager | QNX |
| usb | can i get live usb data from the device | QNX |
| uptime | explain how to use uptime | QNX |
| unxz | recover files stored as xz | QNX |
| unlink | what does unlink do? | QNX |
| umount | tell me about umount please | QNX |
| umount | how do i see what umount is doing step by step | QNX |
| umount | can you force unmount this path even if its busy? | QNX |
| umount | how to do a typed unmount on qnx | QNX |
| ulink_ctrl | what does ulink_ctrl do? | QNX |
| ulink_ctrl | how do i specify the usb manager name for ulink ctrl | QNX |
| uesh | what is uesh? | QNX |
| ubus_ctrl | help me with ubus_ctrl | QNX |
| ubus_ctrl | how to wait 10 seconds for usb bus state | QNX |
| ubus_ctrl | how do i query a specific usb manager name with ubus_ctrl | QNX |
| traceroute6 | what does traceroute6 do? | QNX |
| traceroute6 | how can i change the wait time for traceroute6 | QNX |
| traceroute6 | how do i set traffic class for ipv6 routing | QNX |
| traceroute6 | how do i pick a specific ipv6 source address for tracing | QNX |
| traceroute6 | how do i use the r flag for traceroute6 | QNX |
| traceroute6 | how do i set the number of probes per hop for ipv6 tracing | QNX |
| traceroute6 | how do i use traceroute6 with the -p flag | QNX |
| traceroute6 | trace ipv6 route without resolving names | QNX |
| traceroute6 | how do i cap the hop limit for ipv6 traces | QNX |
| traceroute6 | how do i enable looper mode for traceroute6 | QNX |
| traceroute6 | how do i force the route through a specific gateway | QNX |
| traceroute6 | how do i start tracing from the first hop | QNX |
| traceroute6 | how do i turn on debugging for traceroute6 | QNX |
| traceroute6 | how to trace route with ascii output | QNX |
| traceroute6 | how do i trace the ipv6 route using udp packets | QNX |
| traceroute6 | trace ipv6 route using tcp | QNX |
| traceroute6 | how do i pick a specific source for the trace | QNX |
| traceroute6 | how do i disable reverse dns lookups with traceroute6? | QNX |
| traceroute6 | how to use traceroute6 with the I flag | QNX |
| traceroute6 | how do i use the as_server flag with traceroute6 | QNX |
| traceroute | what does traceroute actually do? | QNX |
| traceroute | add a pause between probes when tracing a route | QNX |
| traceroute | how do i see the extended route info with traceroute | QNX |
| traceroute | how do i set a custom wait time for traceroute | QNX |
| traceroute | show verbose output while tracing the route to the server | QNX |
| traceroute | how do i set the type of service for traceroute | QNX |
| traceroute | how do i pick which ip to send from | QNX |
| traceroute | how do i use raw sockets with traceroute | QNX |
| traceroute | how do i change the number of probes for traceroute | QNX |
| traceroute | how do i change the port number for traceroute | QNX |
| traceroute | how do i limit the max ttl for traceroute | QNX |
| traceroute | how do i force the route through a specific gateway | QNX |
| traceroute | how do i start tracing from the fifth hop | QNX |
| traceroute | how do i use the e flag with traceroute | QNX |
| traceroute | how do i run traceroute with debug enabled | QNX |
| traceroute | can i show address resolution while tracing the route | QNX |
| traceroute | how do i trace a route using a specific source address | QNX |
| traceroute | how do i trace using a specific protocol | QNX |
| traceroute | how do i set the max ttl for traceroute | QNX |
| traceroute | how do i use the -I flag with traceroute | QNX |
| traceroute | how do i force traceroute to use the default route | QNX |
| traceroute | how do I enable extended tracing with traceroute? | QNX |
| traceroute | how do i show dns names in route | QNX |
| traceroute | how do i use the as server flag with traceroute | QNX |
| traceprinter | what is the traceprinter command? | QNX |
| traceprinter | show me the detailed trace info please | QNX |
| traceprinter | how do i change the output format for the trace printer | QNX |
| traceprinter | how do i save traceprinter output to a file | QNX |
| traceprinter | show trace without newlines | QNX |
| traceprinter | how do i print a specific trace file | QNX |
| tracelogger | what does tracelogger actually do? | QNX |
| tracelogger | how do i log wide events with tracelogger | QNX |
| tracelogger | log events in receive order without sorting by timestamp | QNX |
| tracelogger | how do i limit the tracing duration to 10 seconds | QNX |
| tracelogger | how to use ring mode for event logging | QNX |
| tracelogger | how do i set the physical memory address for the buffers | QNX |
| tracelogger | how do i limit the buffer count for tracelogger? | QNX |
| tracelogger | how do i set the number of kernel buffers per cpu to 16 | QNX |
| tracelogger | how do i run tracelogger in daemon mode | QNX |
| tracelogger | how do i run tracelogger in continuous mode | QNX |
| tracelogger | how do i set the max dynamic buffers for tracing | QNX |
| tracelogger | log security events with tracelogger | QNX |
| tracelogger | how do i cap the log size in tracelogger | QNX |
| tracelogger | reuse the previous kernel event buffers | QNX |
| tracelogger | how to keep kernel buffers in shared memory for later reuse | QNX |
| tracelogger | log kernel events to shared memory instead of a file | QNX |
| tracelogger | filter out interrupt events from the trace log | QNX |
| tracelogger | how do i enable events in daemon mode | QNX |
| tracelogger | how to enable periodic flushing of kernel events | QNX |
| tracelogger | how do i add a tag to the trace log | QNX |
| top | help me with the top command | QNX |
| top | how do i see 25 threads with top | QNX |
| top | run top at priority 50 | QNX |
| top | show top output stacked for my dumb terminal | QNX |
| timestamp | help me with the timestamp syntax | QNX |
| timestamp | i need to mark when the system started | QNX |
| timestamp | i want to note when the process finished | QNX |
| termdef | what does termdef do? | QNX |
| termdef | how to run a custom command after setting terminal type | QNX |
| termdef | set terminal type without init sequences | QNX |
| sysctl | what does sysctl actually do? | QNX |
| sysctl | check the socket manager status | QNX |
| sysctl | show socket manager state as hex | QNX |
| sysctl | can i just list the socket manager variables without values | QNX |
| sysctl | how do i check sysctl quietly without extra info | QNX |
| sysctl | show raw socket manager state without formatting | QNX |
| sysctl | how do i check a sysctl value without the name | QNX |
| sysctl | show me the socket manager state in hex | QNX |
| sysctl | show me the help for sysctl | QNX |
| sysctl | how do i save the current socket settings to a file? | QNX |
| sysctl | how do i ignore missing variables in sysctl | QNX |
| sysctl | can i see the definition of this sysctl variable? | QNX |
| sysctl | how do i print raw binary data from sysctl | QNX |
| sysctl | how to list available sysctl names | QNX |
| sysctl | what version is this sysctl utility | QNX |
| sysctl | how do i test the sysctl read speed | QNX |
| sysctl | how do i list the socket manager variables without showing their values | QNX |
| sysctl | how do i set the buffer size for sysctl | QNX |
| sshd | how do i set the umask for sshd | QNX |
| sshd | how can i pass a specific option to sshd | QNX |
| sshd | how do i specify a custom host key for the ssh daemon | QNX |
| sshd | how do i make the ssh daemon write its log to a specific file | QNX |
| sshd | how do i specify a connection spec for sshd | QNX |
| sshd | test ssh configuration files | QNX |
| sshd | check ssh daemon version | QNX |
| ssh-keysign | explain the ssh-keysign command | QNX |
| ssh-keyscan | what does ssh-keyscan do? | QNX |
| ssh-keyscan | add known hosts entries | QNX |
| ssh-keyscan | how do i use the -O option with ssh-keyscan | QNX |
| ssh-agent | help me with ssh-agent | QNX |
| ssh-agent | start ssh agent and print shell variables | QNX |
| ssh-agent | how do i make ssh-agent stay in the background | QNX |
| ssh-agent | how do i set a specific option for the ssh agent | QNX |
| ssh-add | help me use ssh-add | QNX |
| ssh-add | how to read from standard input only | QNX |
| ssh-add | how do i see verbose output when adding keys | QNX |
| ssh-add | how do i run ssh-add quietly without output | QNX |
| ssh-add | how do i kill the keys in the agent | QNX |
| ssh-add | how do i add a destination constraint to my ssh key | QNX |
| ssh-add | how do i clear the keys after adding them | QNX |
| ssh-add | how do i remove all keys from the agent | QNX |
| ssh-add | how do i specify a provider for ssh keys | QNX |
| ssh-add | how do i use the host key file option | QNX |
| ssh-add | how do i use sha256 fingerprints with ssh add | QNX |
| spatch | what does spatch do in qnx? | QNX |
| spatch | pause before starting spatch please | QNX |
| spatch | let me just look at the disk block without changing anything | QNX |
| sockstat | what does sockstat do exactly? | QNX |
| sockstat | see tcp sockets that are open | QNX |
| sntp | help me with sntp | QNX |
| sntp | how do i set the timeout for the sntp utility | QNX |
| sntp | how do i check the reference time with sntp | QNX |
| sntp | how do i set the ntp version for sntp | QNX |
| sntp | how do i set the delay for sntp | QNX |
| sntp | how to debug sntp | QNX |
| sntp | how do i clear the client state with sntp | QNX |
| sntp | how do i set the auth key number | QNX |
| sntp | how do i force sntp to step the clock instead of slewing | QNX |
| sntp | how do i set the kod file for sntp | QNX |
| sntp | how do i set the bc timeout for sntp | QNX |
| slogger2 | help me with slogger2 | QNX |
| slogger2 | how do i stop the logger from adding trace events | QNX |
| slogger2 | start the logger using monotonic time | QNX |
| slogger2 | how to make slogger2 try physical memory backing only on request | QNX |
| slogger2 | let me override buffer sizes per client for debugging | QNX |
| slog2info | what does slog2info do? | QNX |
| slog2info | show me the hidden skip buffer logs | QNX |
| slog2info | show me the thread ids in the system logs | QNX |
| slog2info | show system logs with numeric severity levels | QNX |
| slog2info | show me the logs from the last reset | QNX |
| slog2info | how do i split multiline logs into separate lines | QNX |
| slog2info | how do i get info on a specific buffer set | QNX |
| slog2info | how do i specify the directory for static log snapshots | QNX |
| slog2info | show system log messages by bitset | QNX |
| slog2info | show the system logs with colors | QNX |
| slog2info | how do i watch new logs live without old ones | QNX |
| slmctl | tell me about slmctl syntax | QNX |
| slmctl | how do i target a different subsystem path with slmctl | QNX |
| slm | what is the slm command for? | QNX |
| slm | how to stop a specific module when slm exits | QNX |
| slm | how do i make slm more verbose | QNX |
| slm | set the polling interval to 250 for my slm config | QNX |
| slm | stop slm from restarting crashed apps | QNX |
| slm | how do i lower the server thread priority | QNX |
| slm | how to change the slm control access point | QNX |
| slm | make slm wait 2 seconds before restarting failed components | QNX |
| slm | how do i let slm take over processes already running | QNX |
| slm | how do i see slm errors in the console | QNX |
| slm | how do i set the total wait time for slm | QNX |
| slm | how do i set the recovery attempt frequency for slm | QNX |
| slm | how to change where slm looks for executables | QNX |
| slm | how to make slm always use debug args | QNX |
| slay | what is the way to kill a daemon? | QNX |
| slay | kill a process but show me what is happening | QNX |
| slay | how do i resume a stopped process with slay | QNX |
| slay | kill a process only if it's on the main terminal | QNX |
| slay | send signal 9 to the process | QNX |
| slay | check details before killing a process | QNX |
| slay | just list the process ids for the hung app | QNX |
| slay | how do i send a signal to a specific thread id | QNX |
| slay | kill process but keep its children running | QNX |
| slay | how do i use slay quietly | QNX |
| shutdown | help me with the shutdown command | QNX |
| shutdown | can you do a warm reboot if possible | QNX |
| shutdown | shut down with verbose output please | QNX |
| shutdown | shut down the system quietly please | QNX |
| shutdown | shut down the system using the kill switch option | QNX |
| shutdown | shut down the system fast please | QNX |
| shutdown | how do i kill the newest processes first during shutdown | QNX |
| showmount | what does showmount do? | QNX |
| showmount | show me the nfs exports for this server | QNX |
| showmount | show me the mount directories instead of host names | QNX |
| sftp-server | what is sftp-server? | QNX |
| sftp-server | how do i get help for sftp-server | QNX |
| sftp-server | how do i stop sftp server from resolving hostnames | QNX |
| sftp | tell me the basics of sftp | QNX |
| sftp | how do i specify a custom sftp server command | QNX |
| sftp | how do i pass specific ssh options to sftp | QNX |
| sftp | limit the sftp bandwidth usage | QNX |
| sftp | how to specify an identity file for sftp | QNX |
| sftp | how do i set the cipher for sftp | QNX |
| sftp | how do i pass specific sftp options to the server | QNX |
| sftp | how do i specify a custom ssh program for sftp | QNX |
| sftp | how do i limit the number of concurrent requests in sftp | QNX |
| sftp | how do i specify a custom port for sftp | QNX |
| sftp | how to jump through another host when using sftp | QNX |
| sftp | how do i use a custom config file with sftp | QNX |
| sftp | how do i specify the sftp server command directly | QNX |
| sftp | how do i change the buffer size for sftp transfers | QNX |
| setkey | help me add a new ipsec entry | QNX |
| setkey | how do i use the -t flag with setkey | QNX |
| setkey | show me the list of current ipsec policies | QNX |
| setkey | how do i see the help for setkey | QNX |
| setkey | show me the group keys for ipsec | QNX |
| setfacl | how do i use setfacl for a specific file | QNX |
| setfacl | how do i remove entries from an acl file | QNX |
| setconf | what does setconf actually do? | QNX |
| server-monitor | help me with server-monitor command | QNX |
| server-monitor | how to set the pulse pool size to 500 | QNX |
| server-monitor | run server monitor in foreground | QNX |
| server-monitor | run server monitor as a different user | QNX |
| sendnto | what does sendnto do? | QNX |
| sendnto | how do i send a raw file with sendnto | QNX |
| sendnto | how do i hide the download progress bar when sending image | QNX |
| sendnto | how do i get echo for each data record when sending an image | QNX |
| sendnto | how to wait for a response before closing sendnto | QNX |
| sendnto | how do i see the download progress when sending the image | QNX |
| sendnto | how do i use the gdb protocol with sendnto | QNX |
| sendnto | how do i set the baud rate for sendnto | QNX |
| sendnto | how do i set the gdb pc register when sending an image | QNX |
| secpolpush | how to use secpolpush | QNX |
| secpolmonitor | help me with secpolmonitor | QNX |
| secpolmonitor | show unregistered signal events while monitoring security | QNX |
| secpolmonitor | show me all repeated ability checks | QNX |
| secpolmonitor | how to save secpolmonitor output to a file | QNX |
| secpolmonitor | how to include unnamed processes when monitoring security | QNX |
| secpolmonitor | how do i see abilities used later in the process | QNX |
| secpolmonitor | how do i filter security monitor output by process name | QNX |
| secpolmonitor | how to combine security events from same process names | QNX |
| secpolmonitor | monitor security checks treating dynamic abilities as subranges | QNX |
| secpolgenerate | generate policy allowing unrestricted behavior for dev | QNX |
| secpolgenerate | how to save the state file for secpolgenerate | QNX |
| secpolgenerate | how to make state file human readable instead of numeric ids | QNX |
| secpolgenerate | how do i log security errors to slog2 buffer | QNX |
| secpolgenerate | how do i flush trace events every second with secpolgenerate | QNX |
| secpolgenerate | how do i load settings from a config file with secpolgenerate | QNX |
| secpolgenerate | how do i use the zero_id option with secpolgenerate | QNX |
| secpolgenerate | generate a new security policy from scratch | QNX |
| secpolgenerate | how do i set the max error logs for secpolgenerate | QNX |
| secpolgenerate | what is secpolgenerate used for? | QNX |
| secpolcompile | help me run secpolcompile | QNX |
| secpolcompile | compile policy with a specific id | QNX |
| secpolcompile | compile a mutable security policy | QNX |
| secpolcompile | build the security policy event file instead of binary | QNX |
| secpol | what does secpol do? | QNX |
| secpol | quiet down the output please | QNX |
| secpol | show type ids as numbers | QNX |
| secpol | show me the blob list in the policy | QNX |
| script | explain the script command | QNX |
| script | how do i append to the typescript file instead of overwriting it | QNX |
| scp | securely copy a directory to another box | QNX |
| scp | how do i pass a specific ssh option to the secure copy command | QNX |
| scp | how to limit bandwidth for scp transfer | QNX |
| scp | how to use a specific identity file for scp | QNX |
| scp | copy files using a specific encryption cipher | QNX |
| scp | how do i pass a custom sftp option when copying files | QNX |
| scp | how do i specify a custom ssh program for copying files | QNX |
| scp | how do i specify a custom port when using scp | QNX |
| scp | how to copy files through a jump host with scp | QNX |
| scp | how do i use a custom ssh config file with scp | QNX |
| scp | how to specify a custom sftp server path for scp | QNX |
| rustc | what does rust do? | QNX |
| rtadvd | explain the rtadvd command | QNX |
| rtadvd | how do i start the router daemon in single instance mode | QNX |
| rtadvd | how do i run rtadvd in foreground mode | QNX |
| rtadvd | how do i specify the multicast interface for rtadvd | QNX |
| rtadvd | how do i run the router ad daemon in foreground | QNX |
| rsrcdb_query | what does rsrcdb_query do? | QNX |
| rpcinfo | check if that host is reachable via tcp | QNX |
| rpcinfo | help me use rpcinfo | QNX |
| rpcinfo | check rpc service on specific port | QNX |
| rpcinfo | how do i unregister an rpc service | QNX |
| rpcinfo | broadcast rpc call to see who responds | QNX |
| rpcbind | what is portmap for? | QNX |
| route | explain the route command | QNX |
| route | inspect the routing path | QNX |
| route | how do i see verbose routing info | QNX |
| route | how do i set the routing table target | QNX |
| route | how do i check routing quietly | QNX |
| resource_seed | tell me about resource_seed | QNX |
| readelf_variant | help me with readelf | QNX |
| ranlib_variant | what does ranlib do? | QNX |
| ranlib | how do i list the archive index with ranlib | QNX |
| random | what does random do in qnx? | QNX |
| random | how to use devr-virtio.so | QNX |
| random | add file path entropy to random | QNX |
| random | how do i see the help for the random command | QNX |
| random | how to run random as a non-root user | QNX |
| random | start random service with startup delay | QNX |
| quotactl | help me with quotactl | QNX |
| qtdctl | what does qtdctl do? | QNX |
| qlicense | deactivate a license locally | QNX |
| qlicense | check current license status | QNX |
| qcrypto | what does qcrypto do? | QNX |
| qcrypto | show me the version of qcrypto | QNX |
| qcrypto | how do i see the help for qcrypto | QNX |
| qconn | what does qconn do? | QNX |
| qconn | what version is qconn running right now | QNX |
| qconn | start qconn without disabling aslr | QNX |
| qchecksec | what does qchecksec do? | QNX |
| python3 | read code from standard input | QNX |
| python | run python code from a string | QNX |
| ptpd2 | start ptp service with device flag | QNX |
| ptpd2 | how do i disable specific ptp features | QNX |
| ptpd2 | how do i specify unicast ip addresses for ptpd2 | QNX |
| ptpd2 | how do i set the interface index for ptpd2 | QNX |
| ptpd2 | how do i set the stats file path for ptpd2 | QNX |
| ptpd2 | initialize ptp service with options | QNX |
| ptpd2 | how do i set the egress filter for ptpd2 | QNX |
| ptpd2 | how do i set the debug level for ptpd2 | QNX |
| ptpd2 | how do i set the config file location for ptpd2 | QNX |
| ptpd2 | how do i set the X option in ptpd2 | QNX |
| ptpd2 | how do i specify the stats file path for ptpd2 | QNX |
| ptpd2 | how do i set the runtime directory for the ptp daemon | QNX |
| ptpd2 | how do i set the jitter for the ptp daemon | QNX |
| pted | what is pted? | QNX |
| pted | align my partitions to multiples of 16 blocks | QNX |
| procnto* | what is procnto star? | QNX |
| procnto* | how do i disable the x option for the microkernel boot | QNX |
| procnto* | how do i set the watchdog timeout for procnto | QNX |
| procnto* | check the version of the qnx microkernel | QNX |
| procnto* | how do i disable the procnto option | QNX |
| procnto* | how do i set the umask for procnto? | QNX |
| procnto* | how do i check the procnto help info | QNX |
| procnto* | set the default umask for new files when starting procnto | QNX |
| ppp | help me with the ppp command | QNX |
| ppp | can i run ppp on a specific unit number | QNX |
| ppp | how do i check the target for ppp | QNX |
| ppp | run ppp quietly please | QNX |
| ppp | how to use the o option with ppp | QNX |
| ppp | how do i run ppp in no mode? | QNX |
| ppp | how do i run ppp in mode | QNX |
| ppp | how do i run ppp in interactive mode | QNX |
| ppp | how do i run ppp with the e flag | QNX |
| ppp | how do I run ppp with debug mode | QNX |
| ppp | just show me the ppp version number | QNX |
| plainrsa-gen | what does plainrsa-gen do? | QNX |
| pipe | what does pipe actually do? | QNX |
| pipe | run pipe manager in foreground mode | QNX |
| pipe | sync posix attributes to host with pipe | QNX |
| pidin | help me with pidin | QNX |
| pidin | how do i check just one process with pidin | QNX |
| pidin | run pidin with a specific priority | QNX |
| pidin | keep showing process data until it errors out | QNX |
| pidin | show me the help for pidin | QNX |
| pidin | show process info using compact format codes | QNX |
| pidin | set a 5 second delay for pidin loop mode | QNX |
| pidin | how do i check a specific process family with pidin | QNX |
| pidin | show memory region details with custom format | QNX |
| pidin | show process list with custom format codes | QNX |
| pfctl | help me with pfctl | QNX |
| pfctl | how to enable zone detection with pfctl | QNX |
| pfctl | how do I adjust the log level for packet filtering | QNX |
| pfctl | how do i run pfctl in verbose mode | QNX |
| pfctl | how do i manage specific tables with pfctl | QNX |
| pfctl | how do i reset the packet filter counters | QNX |
| pfctl | how do i run pfctl quietly without any output | QNX |
| pfctl | how do i specify the device for pfctl | QNX |
| pfctl | how do i change the output level with pfctl | QNX |
| pfctl | how do i show the state of the state table | QNX |
| pfctl | how do i filter by gateway label | QNX |
| pfctl | how do i check pf status on a specific interface | QNX |
| pfctl | show me the help for pfctl | QNX |
| pfctl | how do i print the global pf config | QNX |
| pfctl | enable the packet filter | QNX |
| pfctl | how do i list the addresses in a pf table | QNX |
| pfctl | how do i reload the packet filter rules without restarting | QNX |
| pfctl | how do i show the packet filter config | QNX |
| pfctl | show me the packet filter state table | QNX |
| pfctl | how do i load the config without applying it | QNX |
| pfctl | how do i detach the packet filter | QNX |
| pfctl | how to clear all state entries in the packet filter | QNX |
| pfctl | how do i clear the state table with pfctl | QNX |
| pfctl | how do i show all active pf rules | QNX |
| pdebug | what does pdebug do exactly? | QNX |
| pdebug | how do i make pdebug talk more | QNX |
| pdebug | how do i allow lazy binding when debugging? | QNX |
| pdebug | how do i echo stdin back to the host with pdebug | QNX |
| pdebug | run pdebug without disabling aslr please | QNX |
| pci-server | what does pci-server do? | QNX |
| pci-server | how do i configure pci devices with the server | QNX |
| on | what does the on command do? | QNX |
| on | start a job in its own process group | QNX |
| on | how do i hold a process for debugging | QNX |
| on | how do i detach a process from its parent using on | QNX |
| on | how do i disable memory randomization when running a script | QNX |
| on | how do i wait for a device with a timeout | QNX |
| on | how do i run a command using a specific security policy type | QNX |
| on | how do i clear all env vars before running a script | QNX |
| ntpq | inspect ntp configuration details | QNX |
| ntpq | verify time server connectivity | QNX |
| ntpdate | what does ntpdate do? | QNX |
| ntpdate | how do i set a custom timeout for ntpdate | QNX |
| ntpdate | how do i adjust the number of samples for ntpdate | QNX |
| ntpdate | how to set the ntp version for ntpdate | QNX |
| ntpdate | how do i specify a custom keyfile for ntpdate | QNX |
| ntpdate | how do i set authdelay when syncing time | QNX |
| ntpdate | how do i specify the key id for ntpdate auth | QNX |
| ntpd | what does the ntpd command do? | QNX |
| ntpd | how to set the number of interfaces for ntpd | QNX |
| ntpd | how do i set the key for ntpd | QNX |
| ntpd | how do i set the stats directory for the ntp daemon | QNX |
| ntpd | how do i set the key file for ntpd | QNX |
| ntpd | how do i set the jail directory for ntpd | QNX |
| ntpd | how do i set the interface update interval for ntpd | QNX |
| ntpd | how do i set the priority for the ntp daemon | QNX |
| ntpd | how do i tell ntpd which interface to use | QNX |
| ntp-keygen | what does ntp-keygen do? | QNX |
| ntp-keygen | how do i generate ntp keys for a specific host | QNX |
| ntp-keygen | how to set the second password when generating keys | QNX |
| ntp-keygen | how do i set the first password for ntp key generation | QNX |
| ntp-keygen | how do i set the validity days for the key | QNX |
| ntp-keygen | generate ntp keys with encryption enabled | QNX |
| ntp-keygen | how do i debug the ntp key generation process | QNX |
| ntp-keygen | how do i set the modulus size when generating keys | QNX |
| ntp-keygen | how do i set the number of keys for ntp-keygen? | QNX |
| ntp-keygen | how do i use the T flag with ntp-keygen | QNX |
| ntp-keygen | how do i use the -P flag with ntp-keygen | QNX |
| ntp-keygen | how do i mark the key as invalid when generating ntp keys? | QNX |
| ntp-keygen | how do i use the -I flag with ntp-keygen | QNX |
| ntp-keygen | how do i run ntp keygen with the H flag | QNX |
| ntp-keygen | how do i generate keys with ntp-keygen | QNX |
| ntp-keygen | how do i specify a cipher for ntp key generation | QNX |
| nfsd | start mount protocol version three | QNX |
| nfsd | start nfsd with a larger xid cache | QNX |
| nfsd | start nfs using udp only please | QNX |
| nfsd | can i make nfs use both tcp and udp? | QNX |
| nfsd | how do I make nfsd flush its cache every 10 seconds | QNX |
| nfsd | how do i run nfsd on a custom port without rpcbind | QNX |
| nfsd | how do i set the file handle cache size for nfs | QNX |
| nfsd | can i set the open file cache size to 32 for nfsd | QNX |
| nfsd | how do i point nfsd to a different exports file | QNX |
| nfsd | check my exports file for syntax errors before starting the nfs server | QNX |
| nfsd | how do i set the file handle cache hash size for nfs | QNX |
| nfsd | how to clear the nfsd subdirs and mntdtab files | QNX |
| nfsd | how do i run nfsd in debug mode | QNX |
| nfsd | how do i set the buffer size to 4096 for nfsd | QNX |
| nfsd | initiate nfsd background process | QNX |
| nfsd | configure nfs server daemon | QNX |
| newgrp | help me with the newgrp command | QNX |
| newgrp | how do i switch groups and reset my environment like a fresh login? | QNX |
| mqueue | help me with mqueue command | QNX |
| mount_ifs | what does mount_ifs actually do? | QNX |
| mount_ifs | mount the ifs image with parallel decompression | QNX |
| mount | what does mount do? | QNX |
| mount | mount this disk as read write please | QNX |
| mount | how do i make mount output more verbose | QNX |
| mount | how do i remount the current system | QNX |
| mount | how do i mount a drive as read only | QNX |
| mount | how do i set mount options with the mount command | QNX |
| mount | show me the current mount flags | QNX |
| mount | how do i list children of a special device | QNX |
| mount | how to mount without checking fstab file | QNX |
| mount | how do i mount everything in my fstab file right now | QNX |
| mods-vdevpeer-net.so | how to mount net driver with specific prefix | QNX |
| mods-usb.so | how do i load the usb module with a specific device driver | QNX |
| mods-phy_fdt.so | load the ethernet fdt phy module with a specific driver | QNX |
| mods-pci.so | how do i load the pci module for network drivers | QNX |
| mods-fdt.so | how do i load the fdt module for a specific driver | QNX |
| mkxfs | help me with mkxfs command | QNX |
| mkshadow | help me with mkshadow | QNX |
| mkshadow | how do i see more details when making shadow entries | QNX |
| mkshadow | how to write shadow data to a specific path | QNX |
| mkshadow | how do i prompt for a password when making a shadow entry | QNX |
| mkrec | what does mkrec actually do? | QNX |
| mkrec | how do i set the rom size limit? | QNX |
| mkrec | how do i suppress the reset vector record with mkrec | QNX |
| mkrec | how do i set the hex offset for the image | QNX |
| mkrec | how do i set the line length for mkrec output to 16 bytes | QNX |
| mkrec | how do i output intel hex format with mkrec? | QNX |
| mkrec | align the next file to a specific boundary when converting | QNX |
| mkqnx6fsimg | what does mkqnx6fsimg do? | QNX |
| mkqnx6fsimg | make a qnx6 image using the target root dir | QNX |
| mkqnx6fsimg | how to apply patching instructions to the fs image build | QNX |
| mkqnx6fsimg | where do the build artifacts go? | QNX |
| mkqnx6fsimg | how to add a line before reading the buildfile | QNX |
| mkqnx6fsimg | how do i build a qnx image with hard links | QNX |
| mkqnx6fsimg | how to list files in the image with hashes | QNX |
| mkqnx6fsimg | warn me if i miss any intermediate folders in the build | QNX |
| mkqnx6fsimg | how do i fail if dirs are missing in buildfile | QNX |
| mkqnx6fsimg | build qnx6 image using 6.6.0 profile | QNX |
| mkqnx6fs | what does mkqnx6fs actually do? | QNX |
| mkqnx6fs | how do i make the fs expand to fit the partition | QNX |
| mkqnx6fs | how do i name the volume when formatting a qnx6 drive | QNX |
| mkqnx6fs | make a new power-safe disk with a specific uuid | QNX |
| mkqnx6fs | reserve 5 percent of space for temporary operations | QNX |
| mkqnx6fs | how to format a partition without the confirmation prompt | QNX |
| mkqnx6fs | how do i enable inode integrity checks on a new qnx6 filesystem | QNX |
| mkqnx6fs | set logical blocks for new filesystem | QNX |
| mkqnx6fs | how do i set the inode count for a new qnx6 filesystem | QNX |
| mkqnx6fs | set allocation groups to 8 when formatting my disk | QNX |
| mkqnx6fs | how do i set the block size to 8k when formatting? | QNX |
| mkqnx6fs | make a power safe filesystem for a desktop system | QNX |
| mkqnx6fs | set root dir permissions to 755 on the new fs-qnx6 volume | QNX |
| mkqnx6fs | how do i format a drive with silent boot options | QNX |
| mkqnx6fs | how to use crc32 checksum for inodes | QNX |
| mkqnx6fs | just install the boot loader on this partition | QNX |
| mkimage | what does mkimage do? | QNX |
| mkifs | tell me about the mkifs tool | QNX |
| mkifs | how do i make the build output more detailed | QNX |
| mkifs | how to keep a specific section when building ifs | QNX |
| mkifs | how do i point mkifs to a custom root directory for binaries | QNX |
| mkifs | how to apply patches to my qnx image build | QNX |
| mkifs | where do i put the build artifacts for mkifs? | QNX |
| mkifs | how do i add inline input lines before the buildfile starts | QNX |
| mkifs | how do i add a suffix to generated symbol files | QNX |
| mki | what does mki do exactly? | QNX |
| mkfatfsimg | help me with mkfatfsimg | QNX |
| mkfatfsimg | how do i set the rootdir for mkfatfsimg | QNX |
| mkfatfsimg | how do i apply patches when building a fat image | QNX |
| mkfatfsimg | save build artifacts to a different folder | QNX |
| mkfatfsimg | how to set global attributes when only using a directory | QNX |
| mkfatfsimg | how to warn about missing intermediate directories | QNX |
| mkfatfsimg | stop undeclared directories from causing errors | QNX |
| mkefs | build fs with mkxfs | QNX |
| mkefs | how do i set the root directory for mkefs | QNX |
| mkefs | how to apply patch instructions with mkefs | QNX |
| mkefs | how to put build artifacts in a specific folder | QNX |
| mkefs | how do i run a line before the buildfile starts | QNX |
| mkefs | show me warnings for missing dirs | QNX |
| mkefs | make mkefs fail on undeclared directories | QNX |
| mkdosfs | tell me about mkdosfs | QNX |
| mkdosfs | format a dos partition with a specific size | QNX |
| mkdosfs | how do i format a dos partition using mkdosfs | QNX |
| mkdosfs | how do i set the media descriptor byte when formatting dos | QNX |
| mkdosfs | how to make lost dir while formatting dos | QNX |
| mkdosfs | how do i set the number of hidden sectors when formatting a dos disk | QNX |
| mkdosfs | how do i set the number of fat tables to four | QNX |
| mkdosfs | how do i set the root dir entries to 100 | QNX |
| mkdosfs | how do i set the cluster size when formatting a dos drive | QNX |
| mkdosfs | format a partition with a specific sector size | QNX |
| mkdosfs | how do i set the oem label when formatting a fat drive | QNX |
| mkdosfs | how to stop mirroring the fat table on a fat32 drive | QNX |
| mkdosfs | how to set a volume label when formatting dos | QNX |
| mkdosfs | how do i set a custom volume id when formatting dos | QNX |
| mkdosfs | how do i set the minimum default cluster size when formatting dos | QNX |
| mkbuild | what does mkbuild do? | QNX |
| mkasmoff | help me with mkasmoff command | QNX |
| mdnsd | what does mdnsd actually do? | QNX |
| mdnsd | run mdnsd as a specific user | QNX |
| mdnsd | how to run mdnsd with the e flag | QNX |
| mdnsd | run mdnsd in debug mode | QNX |
| mdnsd | how do i run mdnsd with debug mode | QNX |
| mdnsd | start the dns daemon in background mode | QNX |
| lzmainfo | what is in my lzma file header? | QNX |
| lzmadec | tell me about the lzmadec command | QNX |
| lzcat | i want to pack files as lzma | QNX |
| login | what is login for? | QNX |
| ln-w | what does ln-w do? | QNX |
| ln | what does ln do? | QNX |
| ln | link this file treating the target as a normal file | QNX |
| ldd | help me run ldd | QNX |
| kpipe | what is kpipe used for? | QNX |
| kdumper | what is kdumper? | QNX |
| kdumper | how do i tell kdumper to write the dump to a specific device | QNX |
| kdumper | how do i make kdumper talk more? | QNX |
| kdumper | how do i increase the kprintf ring buffer size | QNX |
| kdumper | try to invoke the kernel debugger before dumping | QNX |
| kdumper | compress the kernel dump file when saving it | QNX |
| kdumper | force the kernel dump to be 64-bit elf | QNX |
| kdumper | dump user memory along with the kernel | QNX |
| kdserver | what is the kdserver tool for? | QNX |
| jls | tell me more about the jls utility | QNX |
| jls | show me the status of all jails | QNX |
| jls | show me the help for jls | QNX |
| jls | show detailed info about the current jails | QNX |
| jls | show me the jail names please | QNX |
| jexec | what is the way to run in jail? | QNX |
| jexec | how do i run a command as a specific user inside a jail | QNX |
| jexec | how do i run a command with a login shell in a jail | QNX |
| jexec | how do i run a command as a specific user in a jail | QNX |
| isendrecv | what does isendrecv actually do? | QNX |
| isendrecv | how do i use a ten bit address with isendrecv | QNX |
| isendrecv | send data without stopping the i2c bus | QNX |
| isend | what is isend for? | QNX |
| isend | how do i send data with a ten bit address | QNX |
| isend | send i2c data without stopping the bus | QNX |
| iperf3 | monitor network data rates | QNX |
| iperf2 | test network capacity on port 5001 | QNX |
| ip6addrctl | what is the ip6addrctl command for? | QNX |
| io-usb-otg | what is the command to run usb otg? | QNX |
| io-usb-otg | start the usb otg server with verbose output | QNX |
| io-usb-otg | how do i enable smmuman for the usb otg server | QNX |
| io-usb-otg | how do i set usb enumeration retries to 5 | QNX |
| io-usb-otg | load a usb driver but keep it stopped | QNX |
| io-usb-otg | how do i lower the enumeration thread priority for usb otg | QNX |
| io-usb-otg | load the driver for high speed usb | QNX |
| io-usb-otg | load the uhci usb controller driver | QNX |
| io-usb-otg | i need devu-hcd-ohci.so | QNX |
| io-usb-otg | configure the ehci interface for io-usb-otg | QNX |
| io-usb-otg | start usb otg server without auto selecting device config | QNX |
| io-usb-otg | what version is the usb otg server running | QNX |
| io-usb-otg | set the usbmgr thread priority to 15 | QNX |
| io-usb-otg | how do i set the usb control transfer timeout | QNX |
| io-usb-otg | how do i run the usb server as a normal user | QNX |
| io-usb-otg | start the usb otg server without io privilege | QNX |
| io-usb-otg | how do i change the transaction timeout thread priority | QNX |
| io-usb-otg | how to start usb otg server without auto configuring devices | QNX |
| io-sock | what does io-sock do? | QNX |
| io-sock | setup vdevpeer-net driver for guest | QNX |
| io-sock | load the module for usb bus devices | QNX |
| io-sock | make my rtl8156b detectable | QNX |
| io-sock | make my usb ethernet work | QNX |
| io-sock | initialize ax88179 usb ethernet device | QNX |
| io-sock | activate ax88x7x ethernet | QNX |
| io-sock | configure rndis driver for usb | QNX |
| io-sock | mount usb ethernet interface | QNX |
| io-sock | pass driver options to the phy loader | QNX |
| io-sock | connect my pci peripherals to the system | QNX |
| io-sock | what does devs-rt.so do? | QNX |
| io-sock | how to attach realtek 811x to io-sock | QNX |
| io-sock | mount the virtio network device | QNX |
| io-sock | i need to set up vmxnet3 ethernet | QNX |
| io-sock | enable pcie based synaptics wlan | QNX |
| io-sock | load driver for intel 700 nic | QNX |
| io-sock | connect intel 10gb network card | QNX |
| io-sock | i need the driver for my intel i225 pcie card | QNX |
| io-sock | setup qnx intel nic | QNX |
| io-sock | configure driver options for fdt bus | QNX |
| io-sock | need module for fdt based ethernet phy | QNX |
| io-sock | configure gigabit ethernet on rpi4 | QNX |
| io-sock | what is devs-ffec.so for? | QNX |
| io-sock | what does devs-dwceqos.so do? | QNX |
| io-sock | configure dwc ethernet with fdt | QNX |
| io-sock | configure ethernet for ti am62 | QNX |
| io-sock | activate the gigabit ethernet hardware | QNX |
| io-sock | i want to configure virtual ethernet | QNX |
| io-hid | what does io-hid do for hids? | QNX |
| io-hid | i need a driver for usb keyboards | QNX |
| io-hid | help me with devh-ps2ser.so | QNX |
| indent | how to use indent | QNX |
| ifwatchd | what does ifwatchd do? | QNX |
| ifwatchd | how do i run ifwatchd in verbose debug mode | QNX |
| ifwatchd | make ifwatchd stop logging non-error messages please | QNX |
| ifwatchd | how do i stop ifwatchd from running up scripts on startup | QNX |
| ifwatchd | how do i see the ifwatchd help text | QNX |
| ifwatchd | how do i make ifwatchd daemonize for ham | QNX |
| ifmcstat | what does ifmcstat do? | QNX |
| ifmcstat | how do i use the K flag with ifmcstat | QNX |
| if_up | what does if_up do? | QNX |
| if_up | just check if the network card is there without configuring it | QNX |
| if_up | how do i set the millisecond wait time | QNX |
| if_up | wait for the physical link to be up | QNX |
| if_up | wait for ipv6 but skip link local addresses | QNX |
| hostname | how do i use the hostname command | QNX |
| hostname | show me the short hostname without the domain | QNX |
| hostapd_cli-version | what does hostapd_cli-version actually do? | QNX |
| hostapd_cli-version | check hostapd version using custom socket directory | QNX |
| hostapd_cli-version | check hostapd version using custom socket path | QNX |
| hostapd_cli-version | how do i tell hostapd cli which interface to listen on? | QNX |
| hostapd_cli-version | how do i see help for hostapd cli | QNX |
| hostapd_cli-version | run hostapd cli in daemon mode with an action file | QNX |
| hostapd_cli-version | hostapd_cli version with custom pid file location | QNX |
| hostapd_cli-version | how do i change the ping interval for the hostapd client | QNX |
| hostapd_cli-version | run the hostapd cli client as a background daemon | QNX |
| hostapd-version | tell me about hostapd-version | QNX |
| hostapd-version | how do i add timestamps to the debug output for hostapd | QNX |
| hostapd-version | how to tell hostapd which wireless interfaces to use | QNX |
| hostapd-version | how do i see the help for hostapd-version | QNX |
| hostapd-version | how do i set the global control interface socket path | QNX |
| hostapd-version | how do i redirect hostapd output to a file | QNX |
| hostapd-version | how do i set a custom entropy file for hostapd | QNX |
| hostapd-version | turn on debug mode for hostapd version check | QNX |
| hostapd-version | set slog2 buffer pages to 20 for hostapd | QNX |
| hostapd-version | how do i set the pid file location for hostapd | QNX |
| hostapd-version | how do i see keys in hostapd debug logs | QNX |
| hostapd-version | how do i set the global control interface group name | QNX |
| hostapd-version | how do i run hostapd in the background | QNX |
| hogs | what does hogs do? | QNX |
| hogs | make hogs wait 10 seconds between updates | QNX |
| hogs | how do i run hogs with a specific priority | QNX |
| hogs | show processes with shared memory usage included | QNX |
| hogs | how do i make the process names wider in hogs | QNX |
| hogs | show me cpu hogs for just two updates | QNX |
| hogs | sort hogs output by memory usage instead of cpu | QNX |
| hidview | what does hidview do? | QNX |
| hidview | show me the raw report descriptor info for hid devices | QNX |
| hidview | show info for just that specific device node | QNX |
| hidview | show me the raw data from my hid devices | QNX |
| hidview | how do i query a specific hid server with hidview | QNX |
| hidview | show raw hid data without blocking others | QNX |
| hamctrl | tell me about hamctrl | QNX |
| hamctrl | how do i stop the high availability manager | QNX |
| hamctrl | how do i use the -r flag with hamctrl | QNX |
| hamctrl | check the ham process port | QNX |
| hamctrl | help me with hamctrl | QNX |
| hamctrl | stop the high availability manager | QNX |
| hamctrl | suspend the heartbeat for the high availability manager | QNX |
| hamctrl | stop the ham using the target flag | QNX |
| hamctrl | start the high availability manager heartbeat | QNX |
| ham | what is the ham utility? | QNX |
| ham | how do i see the help for ham | QNX |
| ham | how do i stop ham from being too chatty | QNX |
| getfacl | what does getfacl do? | QNX |
| getfacl | how do i get the acl without the header info? | QNX |
| genmac-random | what does genmac-random do? | QNX |
| genmac-random | how do i toggle the lower bit for my mac | QNX |
| fullpath | what does fullpath do? | QNX |
| fsysinfo | what does fsysinfo do? | QNX |
| fsysinfo | show disk stats then reset them | QNX |
| fsysinfo | check the io-blk and filesystem versions please | QNX |
| fsysinfo | check disk stats without metadata counts | QNX |
| fsysinfo | loop fsysinfo every second | QNX |
| fsysinfo | how to reset the filesystem stats without printing them | QNX |
| fsevmgr | what does fsevmgr do? | QNX |
| fsevmgr | how do i limit the total number of filesystem watches | QNX |
| fsevmgr | make fsevmgr log more details | QNX |
| fsevmgr | how do i set the client event queue size | QNX |
| fsevmgr | limit concurrent clients to 100 | QNX |
| fsencrypt | how to remove a directory and its files with fsencrypt | QNX |
| fsencrypt | what is the best way to encrypt a volume? | QNX |
| fsencrypt | how do i set a secondary key for fsencrypt | QNX |
| fsencrypt | how do i shift the key offset in fsencrypt | QNX |
| fsencrypt | how do i set the secondary value when encrypting this fs | QNX |
| fsencrypt | how to apply encryption changes to the whole directory tree | QNX |
| fs-qtd.so | configure trusted disk security | QNX |
| fs-nfs3 | what does fs-nfs3 do? | QNX |
| fs-ext2.so | connect to an ext2 partition | QNX |
| fs-ext2.so | use linux ext2 driver | QNX |
| fs-ext2.so | read contents of ext2 volume | QNX |
| fs-ext2.so | load ext2 filesystem module | QNX |
| fs-dos.so | load the dos filesystem driver | QNX |
| flex | tell me about flex | QNX |
| flex | how to stop flex from showing warnings | QNX |
| flex | show me the flex scanner stats | QNX |
| flex | how do i print the scanner to standard output | QNX |
| flex | how to stop flex from echoing unmatched text | QNX |
| flex | give me the performance report for flex | QNX |
| flex | how to run flex with the do nothing posix flag | QNX |
| flex | how do i make flex fully compatible with old lex | QNX |
| flex | make my scanner ignore case differences | QNX |
| flex | show me the help for flex | QNX |
| flex | make a fast large scanner with flex | QNX |
| flex | turn on debug mode in my scanner | QNX |
| flex | run flex with the posix do-nothing flag | QNX |
| flex | how do i generate backing up info for lex | QNX |
| flex | what version of flex is installed | QNX |
| flex | run flex in trace mode | QNX |
| flex | generate scanner without line directives | QNX |
| flex | how do i make the scanner interactive | QNX |
| flex | use fast scanner representation with flex | QNX |
| flex | how do i stop flex from compressing the scanner tables | QNX |
| flex | generate a batch mode scanner with flex | QNX |
| flashctl | explain the flashctl options to me | QNX |
| flashctl | how do i zero out the flash partition | QNX |
| flashctl | how do i use the x flag with flashctl | QNX |
| flashctl | how do i unmount a flash partition using flashctl | QNX |
| flashctl | how do i set the sector size with flashctl | QNX |
| flashctl | reset the flash filesystem state | QNX |
| flashctl | how do i mount the flash partition | QNX |
| flashctl | how do i get info on the flash partition | QNX |
| flashctl | can you format the flash partition for me | QNX |
| flashctl | how do i erase the flash partition with flashctl | QNX |
| flashctl | how do i set the flashctl c flag | QNX |
| flashctl | how do i set the flags for flashctl | QNX |
| flashctl | how do i unmount flash without umount | QNX |
| flashctl | how do i list flash partitions with flashctl | QNX |
| flashctl | how do i force flashctl to do something specific | QNX |
| flashctl | what does the A flag do in flashctl | QNX |
| fesh | what does the fesh command do? | QNX |
| fesh | how do i run fesh in restricted mode | QNX |
| fdisk | help me with fdisk | QNX |
| esh | how to use esh | QNX |
| errno | what does the errno command do? | QNX |
| elfnote | what does elfnote do? | QNX |
| dvfsmgr | what does dvfsmgr do? | QNX |
| dvfs_client | check driver voltage settings | QNX |
| dumpifs | what is the dumpifs command? | QNX |
| dumpifs | skip header checks when dumping this image | QNX |
| dumpifs | show me verbose details when dumping the image filesystem | QNX |
| dumpifs | how do i save an uncompressed copy of the image | QNX |
| dumpifs | can i see the md5 checksums of the files in this image | QNX |
| dumpifs | how do i pull out a specific file from the image | QNX |
| dumpifs | how do i extract files to their basenames from an image | QNX |
| dumpifs | how do i print the ifs content list to screen | QNX |
| dumper | what does dumper do exactly? | QNX |
| dumper | start dumper with max compression for core files | QNX |
| dumper | make dumper core files readable by everyone | QNX |
| dumper | start dumper with verbose output | QNX |
| dumper | make dumper add timestamps to core dumps | QNX |
| dumper | how to dump only the crashing thread stack | QNX |
| dumper | how to limit the max core dump size for dumper | QNX |
| dumper | how to set permissions for the dumper proc file | QNX |
| dumper | how do i save sequential core dumps with dumper | QNX |
| dumper | how to start dumper without dumping memory | QNX |
| dumper | make dumper fallback to secondary link map method | QNX |
| dumper | run dumper following soft links for dumps | QNX |
| dumper | how to save core dumps in a specific folder | QNX |
| dumper | start dumper with backtrace logging enabled | QNX |
| dumper | how to let apps trigger core dumps via proc | QNX |
| dumper | how to run dumper as a specific non-root user | QNX |
| dumper | run dumper without shared memory dumps | QNX |
| dumper | dump physical memory mappings with dumper | QNX |
| dumper | how to keep only the last 5 core dumps | QNX |
| dumper | how do i set the slog buffer pages for dumper | QNX |
| dumper | how to include the process id in the core filename | QNX |
| dumper | skip dumping memory if it gets too big | QNX |
| dumper | how do i run dumper at fixed priority | QNX |
| dumper | how do i limit the dump file list size | QNX |
| dumpefs | what does dumpefs do? | QNX |
| dumpefs | check how much space my embedded filesystem is using | QNX |
| driver | what is fs-squash.so for? | QNX |
| driver | manage rollback versions for updates | QNX |
| driver | what is fs-qnx6.so for? | QNX |
| driver | help me with fs-qcfs.so | QNX |
| driver | what is the camera driver syntax? | QNX |
| driver | what does io-blk.so do? | QNX |
| driver | want to mount a udf drive on qnx | QNX |
| driver | mount an optical disc | QNX |
| driver | what does fs-ext2.so do? | QNX |
| driver | configure dos disk options | QNX |
| driver | connect to my physical hard drive | QNX |
| driver | what is cam-cdrom.so for? | QNX |
| dns-sd | explain dns-sd options | QNX |
| dns-sd | test multicast dns connectivity | QNX |
| dloader | what does dloader do? | QNX |
| dloader | can i see verbose output while installing the bootloader | QNX |
| dloader | how to set bios drive number for dloader | QNX |
| dloader | how to use dloader for a floppy disk | QNX |
| diskimage | how to change the read write block size for diskimage | QNX |
| diskimage | how do i see the help for diskimage | QNX |
| diskimage | what does diskimage do? | QNX |
| diskimage | zero out the empty parts of the disk image | QNX |
| diskimage | how do i get more verbose output from diskimage | QNX |
| diskimage | how do i stop padding the disk image to full size | QNX |
| diskimage | how do i skip modifying power safe filesystems | QNX |
| diskimage | make a gpt disk image instead of mbr | QNX |
| diskimage | how to make a sparse copy with diskimage | QNX |
| diskimage | how do you set a custom bootstrap file for the mbr? | QNX |
| diskimage | how to modify all power safe filesystems in disk image | QNX |
| diskimage | how do i set partition count for gpt disk image | QNX |
| devu-umass_client-block | what is devu-umass_client-block for? | QNX |
| devu-umass_client-block | wait longer for usb stack to load | QNX |
| devu-umass_client-block | show me the mass storage class errors on the usb stick | QNX |
| devu-umass_client-block | get usb hard drives working | QNX |
| devu-umass_client-block | configure usb storage on qnx | QNX |
| devu-umass_client-block | enable usb flash drive support | QNX |
| devu-umass_client-block | how do i change the event priority for the usb mass storage driver | QNX |
| devu-umass_client-block | how to set the logical unit options for the usb mass storage driver | QNX |
| devu-umass_client-block | run umass client as a regular user not root | QNX |
| devu-hcd-xhci.so | initialize the xhci usb controller | QNX |
| devu-hcd-uhci.so | start the uhci host controller interface | QNX |
| devs-vtnet_pci.so | how do i use the o option for vtnet | QNX |
| devs-vtnet_mmio.so | how do i set the interface name for vtnet | QNX |
| devs-vmx.so | how to start the vmx driver with a specific option | QNX |
| devs-urndis.so | how do i load the usb rndis driver with specific options | QNX |
| devs-ure.so | how do i load the realtek usb ethernet driver with specific options | QNX |
| devs-smsc.so | how do i pass options to the smsc driver | QNX |
| devs-rt.so | how do i set options for the realtek driver | QNX |
| devs-re.so | how do i pass an option to the re driver | QNX |
| devs-qwdi_syn_dhd_pcie-version.so | what are the options for the synaptics dhd pcie driver | QNX |
| devs-ixl.so | how do i load the intel ethernet driver with specific options | QNX |
| devs-ix.so | how do i use the target option for the intel 10gb driver | QNX |
| devs-igc.so | how do i set options for the igc driver | QNX |
| devs-genet.so | how do i run the genet driver with a specific option | QNX |
| devs-ffec.so | how do i set options for the ffec driver | QNX |
| devs-em.so | how to set the interface name for the intel ethernet driver | QNX |
| devs-dwceqos.so | how do i start the dwceqos driver with a specific option | QNX |
| devs-dwc.so | how do i add an option to the dwc ethernet driver | QNX |
| devs-cpsw-processor.so | how do i use the o option with this driver | QNX |
| devs-cgem.so | what option do i use for devs-cgem | QNX |
| devs-cdce.so | how do i tell the cdce driver to use this specific option | QNX |
| devs-axge.so | how do i specify options for the axge driver | QNX |
| devs-axe.so | how do i pass options to the axe driver | QNX |
| devinfo | what does devinfo actually do? | QNX |
| devinfo | show raw socket info without resolving names | QNX |
| devi-hid | what does devi-hid do? | QNX |
| devctl | tell me about devctl | QNX |
| devcrypto | what is devcrypto for? | QNX |
| devcrypto | start the crypto accelerator without daemonizing | QNX |
| devc-virtio | what does devc-virtio do? | QNX |
| devc-virtio | start the virtio console driver with the -L flag | QNX |
| devc-serusb_dcd | tell me about devc-serusb_dcd | QNX |
| devc-serusb_dcd | how do i enable debug mode for the usb serial driver | QNX |
| devc-serusb | help me out with devc-serusb | QNX |
| devc-serusb | how do i start the usb serial driver in test mode | QNX |
| devc-serusb | how do i pass specific device args to the usb serial driver | QNX |
| devc-serpci | what is devc-serpci for? | QNX |
| devc-serpci | how do i enable tracing for the serial pci driver | QNX |
| devc-serpci | start the serial pci driver with the -a flag | QNX |
| devc-serpci | run serial pci driver in background | QNX |
| devc-serpci | enable serial pci hardware support | QNX |
| devc-ser8250 | what does devc-ser8250 do? | QNX |
| devc-ser8250 | start serial manager in terminal mode | QNX |
| devc-ser8250 | how do i check tty with devc-ser8250 | QNX |
| devc-ser8250 | how to enable serial port | QNX |
| devc-pty | help me with devc-pty | QNX |
| devc-pty | run devc-pty in background | QNX |
| devc-con | set up vga display driver | QNX |
| devb-virtio | configure block options for virtio | QNX |
| devb-virtio | what does devb-virtio actually do? | QNX |
| devb-ustor | what is devb-ustor? | QNX |
| devb-umass | tell me about devb-umass | QNX |
| devb-ufs | what does devb-ufs do? | QNX |
| devb-sdmmc-variant | tell me about devb-sdmmc options | QNX |
| devb-ram | create a temporary ram filesystem | QNX |
| devb-ram | configure disk options for ram | QNX |
| devb-ram | tell me about devb-ram | QNX |
| devb-ram | start the block device for ram | QNX |
| devb-ram | load a virtual ram disk | QNX |
| devb-nvme | what does devb-nvme do? | QNX |
| devb-loopback | what does the pseudo block driver do? | QNX |
| devb-eide | what does devb-eide do? | QNX |
| devb-eide | linking ata storage to the kernel | QNX |
| devb-cnd | map compressed media to blocks | QNX |
| devb-cnd | load a condensed image block device | QNX |
| devb-cnd | use compressed block devices | QNX |
| devb-cnd | enable block access to cnd images | QNX |
| devb-cnd | what is devb-cnd used for? | QNX |
| devb-cnd | initialize a cnd block driver | QNX |
| devb-ahci | what does devb-ahci do for sata? | QNX |
| devb-ahci | enable sata interfaces for my os | QNX |
| dcheck | explain the dcheck utility | QNX |
| dcheck | how to do a nondestructive check on a disk | QNX |
| dcheck | check disk with random head movement | QNX |
| dcheck | check the disk quietly without progress | QNX |
| dcheck | check disk but ask me first | QNX |
| dcheck | how do i loop the disk check pausing for input | QNX |
| dcheck | how to start checking disk blocks from a specific number | QNX |
| dcheck | how to limit dcheck to 500 blocks on a disk | QNX |
| dcheck | verify writes after reading the disk | QNX |
| dcheck | run a fixed number of disk checks | QNX |
| dcheck | run dcheck in a non-interactive loop on my disk | QNX |
| dcheck | how to limit blocks read at once with dcheck | QNX |
| coreinfo | what does coreinfo show me? | QNX |
| coreinfo | give me the verbose output for the core file | QNX |
| coreinfo | show me the thread info for a core dump | QNX |
| coreinfo | show me system info from the core dump | QNX |
| coreinfo | show me the memory map for the core file | QNX |
| coreinfo | show me the link map for that core file | QNX |
| coreinfo | show process info from a core dump | QNX |
| confstr | what is the confstr command for? | QNX |
| cndfs | revert a condensed filesystem | QNX |
| chkqnx6fs | what does chkqnx6fs do? | QNX |
| chkqnx6fs | expand the filesystem to fit the partition size | QNX |
| chkqnx6fs | check the fs without any warnings | QNX |
| chkqnx6fs | how do i make the filesystem check more verbose | QNX |
| chkqnx6fs | show me the superblock header info for the disk | QNX |
| chkqnx6fs | repair damaged superblock on unmounted drive | QNX |
| chkqnx6fs | how to make chkqnx6fs fail immediately if it finds a warning | QNX |
| chkqnx6fs | show me superblock 0 details for the disk | QNX |
| chkdosfs | help me with chkdosfs | QNX |
| chkdosfs | how to change exit codes for chkdosfs results | QNX |
| chkdosfs | check dos drive without fixing anything | QNX |
| chkdosfs | check if my dos filenames are valid | QNX |
| chattr | how to use chattr on a file | QNX |
| canctl | send a raw can message for testing | QNX |
| canctl | write a can test message with mid and data | QNX |
| canctl | help me set can error counters | QNX |
| canctl | set the timestamp on the can device | QNX |
| canctl | show me the stats for the can device | QNX |
| canctl | read one extended can message from the device | QNX |
| canctl | set the transmit priority on the can device | QNX |
| canctl | run canctl in nonblocking mode please | QNX |
| canctl | how to set the message id on my can device | QNX |
| canctl | set the can message filter | QNX |
| canctl | show me the error details for the can device | QNX |
| canctl | show me the debug info for the can device | QNX |
| canctl | how do i use canctl in blocking mode | QNX |
| canctl | what is the current timestamp on my can device | QNX |
| canctl | how do i continuously read extended can messages with a delay | QNX |
| canctl | how do i get the transmit priority for a can mailbox | QNX |
| canctl | how do i check the message id on a can receive mailbox | QNX |
| canctl | show me the current message filter settings for the can device | QNX |
| c++filt_variant | help me use c++filt | QNX |
| bzip2recover | what does bzip2recover actually do? | QNX |
| arp | remove arp entries by hostname | QNX |
| arp | show me the arp table | QNX |
| addvariant | what does addvariant do for me? | QNX |
| addvariant | help me squash the directory levels in my empty source folder | QNX |
| addvariant | add variant for nto aarch64 and auto check it in | QNX |
| addvariant | how do i set the scm type for addvariant | QNX |
| ability | what does ability do? | QNX |
|  | edit usage instructions in qnx | QNX |
| zcat | tell me about zcat options | Linux |
| zcat | how to use zcat | Linux |
| zcat | how do i check the help for zcat | Linux |
| zcat | force zcat to read from the terminal | Linux |
| zcat | how do i check the version of zcat | Linux |
| zcat | show me the license info for zcat | Linux |
| yes | help me with the yes command | Linux |
| xxd | help me out with xxd | Linux |
| xxd | how to skip to a specific offset in xxd | Linux |
| xxd | how do i turn a hexdump back into a binary file | Linux |
| xxd | give me a plain hexdump of the file | Linux |
| xxd | how do i add an offset to the hexdump display | Linux |
| xxd | show only the first 10 bytes of the file | Linux |
| xxd | how do i get c header output from xxd | Linux |
| xxd | how do i group bytes in xxd output | Linux |
| xxd | hexdump this file in little endian mode please | Linux |
| xxd | show 8 bytes per line of a file | Linux |
| xargs | what is xargs used for? | Linux |
| xargs | what is xargs used for? | Linux |
| xargs | show me the commands xargs runs | Linux |
| xargs | how to stop xargs from running if there is no input | Linux |
| xargs | make xargs ask me before running each command | Linux |
| xargs | how to let xargs read from tty instead of null | Linux |
| xargs | how to run a command for each input line | Linux |
| xargs | how do i run parallel processes with xargs | Linux |
| xargs | how to stop xargs at a specific end marker | Linux |
| which | how to use which | Linux |
| which | how to use which | Linux |
| which | how do i search for shared objects instead of path | Linux |
| which | show long details for a command | Linux |
| which | find all instances of my command in path | Linux |
| which | show me every instance of that command in path | Linux |
| which | show long details for a command with link info | Linux |
| wc | what does wc do? | Linux |
| wc | how do i check the max line length of a file | Linux |
| view | what does view do? | Linux |
| vi | what does vi do? | Linux |
| uuidgen | what does uuidgen do? | Linux |
| uuencode | help me use uuencode | Linux |
| uudecode | what does uudecode do? | Linux |
| unix2dos | help me with unix2dos | Linux |
| uniq | explain the uniq command | Linux |
| uniq | how to use null delimiters with uniq | Linux |
| uniq | how to ignore first two fields when checking unique lines | Linux |
| uname | how to use uname options | Linux |
| uname | help me with uname | Linux |
| uname | how do i check the system name using the compatibility flag | Linux |
| uname | how do I see all the system info at once | Linux |
| uname | how do i rename my host node | Linux |
| umask | what is the umask syntax? | Linux |
| umask | show me the file mask in symbolic format | Linux |
| umask | show me the umask in octal | Linux |
| tty | what does tty do? | Linux |
| truncate | what does truncate actually do? | Linux |
| true | what does true do on qnx? | Linux |
| tr | swap digits with symbols | Linux |
| tr | what does tr actually do? | Linux |
| tr | how to truncate set one to match set two length | Linux |
| tr | how do i edit a file in place with tr | Linux |
| tr | remove newlines and tabs from input | Linux |
| tr | delete control characters from file | Linux |
| tr | how do i invert the character set in tr | Linux |
| tr | how to translate everything except digits? tr command | Linux |
| tr | replace whitespace with underscores | Linux |
| touch | explain the touch utility | Linux |
| touch | what does touch do? | Linux |
| touch | how do i set a file's time using the t option | Linux |
| touch | how do i sync file times to another file's timestamp | Linux |
| touch | how do i see the help for touch | Linux |
| touch | how do i set a file's time to a specific date string | Linux |
| touch | how do i touch files without creating missing ones | Linux |
| timeout | what does timeout do? | Linux |
| timeout | run timeout verbosely please | Linux |
| timeout | how do i force kill if it hangs after the first signal | Linux |
| time | what does time do in qnx? | Linux |
| tic | tell me about the tic compiler | Linux |
| tic | show me stats for the terminal info compiler | Linux |
| tic | how do i force resolve use entries in terminfo source | Linux |
| tic | how do i change where tic saves the compiled files | Linux |
| tic | how to format complex strings nicely | Linux |
| tic | how do i compile only specific terminal entries with tic | Linux |
| tic | compile terminal info keeping comments | Linux |
| tic | compile terminal info without size limits | Linux |
| tic | how do i stop smart defaults when compiling terminfo | Linux |
| tic | how do i get the full source form for my terminal file | Linux |
| test | what does test actually do? | Linux |
| test | how do i check if a file descriptor has data ready | Linux |
| test | how to check if a file has size | Linux |
| test | check if a path is a named pipe | Linux |
| test | how do i check if a file is sticky using test | Linux |
| test | can i check if a file is group owned | Linux |
| test | check if a directory exists | Linux |
| test | how do i check if a path is a socket | Linux |
| test | check if that path is a symlink quickly | Linux |
| test | check if two strings are equal | Linux |
| tee | help me with tee | Linux |
| tee | help me understand the tee command | Linux |
| tee | how do i stop tee from dying when i hit ctrl c | Linux |
| tar | what is tar used for? | Linux |
| tar | how to ignore owner permissions when untarring | Linux |
| tar | how do i extract tar contents to stdout | Linux |
| tar | how do i extract the contents of a tarball | Linux |
| tar | list tar contents with verbose output | Linux |
| tar | sort directories when using tar | Linux |
| tar | how to keep old files when extracting tar | Linux |
| tar | tar archive but follow symbolic links instead of storing them | Linux |
| tar | how do i gzip my tar archive | Linux |
| tar | how do i ignore file timestamps when archiving | Linux |
| tar | how do i compress a tar file with bzip2 | Linux |
| tar | how do i exclude files listed in a text file from my tar archive | Linux |
| tar | how do i save the tar output to a specific file | Linux |
| tar | how do i make a new archive file | Linux |
| tar | how do i tell tar to read the file list from a specific text file | Linux |
| tar | can i record sparse files when tarring? | Linux |
| tar | how do i compress a tar file with xz | Linux |
| tar | how to filter tar through a custom compression program | Linux |
| tar | how do i change directory before running tar | Linux |
| tail | what does tail actually do? | Linux |
| tail | what does tail actually do? | Linux |
| tail | how do i watch a file update in real time | Linux |
| tail | how long does tail wait between checking for new data | Linux |
| tail | how do i reverse the order of the lines | Linux |
| tail | show me the last 5 lines of the log | Linux |
| tail | how do i tail files with the m flag | Linux |
| tail | show last 5 lines using the old line flag | Linux |
| tail | how do i use the tail command with the e flag | Linux |
| tail | show me the last 100 bytes of the log please | Linux |
| tail | show the last few bytes of the log | Linux |
| tail | how do i keep tracking a file that might get recreated | Linux |
| sync | explain the sync utility | Linux |
| stty | tell me about stty | Linux |
| stty | how do i get the terminal settings in a format i can use later | Linux |
| strip_variant | what does strip actually do? | Linux |
| strings_variants | what does the strings tool do? | Linux |
| strings | what is the correct way to run strings? | Linux |
| strings | show me offsets in hex for a binary | Linux |
| strings | how do i see the offsets in strings | Linux |
| strings | how do i make strings only show longer text | Linux |
| strings | how do i see which file each string comes from | Linux |
| stat | what does stat do again? | Linux |
| stat | how do i show just the filename and size with stat | Linux |
| stat | show file status but follow symlinks | Linux |
| split | tell me about split | Linux |
| split | how do i make the file suffix longer when splitting? | Linux |
| sort | what does sort do? | Linux |
| sort | how do i sort null terminated lines with sort | Linux |
| sort | how do i sort hex values in a list | Linux |
| sort | sort lines using a comma as the field separator | Linux |
| sort | how do i save the sorted output to a file | Linux |
| sort | how to sort ignoring nonprinting characters | Linux |
| sort | sort these numbers as general numeric values | Linux |
| sort | sort text using dictionary order rules | Linux |
| sort | check if my text file is already sorted | Linux |
| sort | check if my file is already sorted | Linux |
| sleep | what does the sleep command do? | Linux |
| sleep | what is sleep in qnx? | Linux |
| sleep | delay the process by one minute | Linux |
| size_variant | what is size for? | Linux |
| sha1sum | what does sha1sum do? | Linux |
| sha1sum | how do i check hashes silently without printing anything | Linux |
| sh | start shell in silent mode | Linux |
| sh | run shell with specific options | Linux |
| seq | how to use seq | Linux |
| sed | help me use sed for editing | Linux |
| sed | help me use sed for text | Linux |
| sed | how do i use sed with null delimiters | Linux |
| sed | how to make sed unbuffered for live log tailing | Linux |
| sed | how do i process log files separately with sed | Linux |
| sed | how do i use sed to treat files separately | Linux |
| sed | how do i use extended regex with sed | Linux |
| sed | how do i use extended regex syntax with sed | Linux |
| sed | how do i hide the default output with sed | Linux |
| sed | how do i use sed to only print lines i explicitly match without default output | Linux |
| sed | how do i set the line wrap length for sed | Linux |
| sed | how do i use posix extended regex mode with sed | Linux |
| rmdir | tell me about rmdir | Linux |
| rmdir | what does rmdir do? | Linux |
| rm | what does rm do? | Linux |
| rm | tell me about rm | Linux |
| rm | show me what is being deleted when i use rm | Linux |
| rm | how do i recursively delete a folder tree | Linux |
| rm | how do i limit recursive delete depth | Linux |
| rm | how do i confirm before deleting stuff | Linux |
| rm | how do i make rm ask me before deleting things | Linux |
| rm | delete files but keep the folder structure | Linux |
| renice | what does renice do exactly? | Linux |
| realpath | what does realpath do? | Linux |
| realpath | how do i get null separated output from realpath | Linux |
| realpath | how to make realpath stay quiet about errors | Linux |
| realpath | show where this path would be even if it is missing | Linux |
| realpath | how do i check if a path actually exists | Linux |
| realpath | how do i show a path relative to a specific directory | Linux |
| realpath | show the physical path without resolving symlinks | Linux |
| realpath | how do i resolve parent dirs before symlinks | Linux |
| readlink | what is readlink for? | Linux |
| readlink | how do i get null separated output from readlink | Linux |
| readlink | show link target but hide any error messages | Linux |
| readlink | how do i get readlink without a newline | Linux |
| readlink | show where a path would resolve even if missing | Linux |
| readlink | get canonical path for existing file | Linux |
| pwd | what does pwd do? | Linux |
| pwd | show me the path from the environment variable instead | Linux |
| pwd | what is my present working directory? | Linux |
| ps | what does the ps command do? | Linux |
| ps | how do i use the alternate namelist option for ps | Linux |
| ps | show me the long listing of all processes | Linux |
| ps | list processes for a specific session | Linux |
| ps | list all processes on the system | Linux |
| ps | show all processes except session leaders | Linux |
| ps | show me processes running as a specific real user id | Linux |
| ps | show processes for group 1000 | Linux |
| ps | show all processes with environment variables | Linux |
| printf | what is printf used for? | Linux |
| printf | how to escape characters in output | Linux |
| printenv | what does printenv do? | Linux |
| patch | what does patch do? | Linux |
| patch | can i see the verbose output when applying a patch | Linux |
| patch | how do i tell patch to ignore diff type | Linux |
| patch | how do i make patch quiet unless it errors | Linux |
| patch | how do i strip path depth with patch | Linux |
| patch | apply patch ignoring whitespace differences | Linux |
| patch | how do i reverse the patch changes | Linux |
| patch | patch with a fuzz factor of 3 | Linux |
| paste | help me with paste | Linux |
| passwd | what does passwd do? | Linux |
| passwd | hey can you unlock my account password for me | Linux |
| passwd | how do i disable an account after inactivity | Linux |
| passwd | force me to change my password next time i log in | Linux |
| od | what is od used for? | Linux |
| od | help me with od command | Linux |
| od | show verbose output of file bytes | Linux |
| od | show file in unsigned int | Linux |
| od | show me the file content as 2-byte doubles | Linux |
| od | show binary bytes of a file | Linux |
| od | show me raw bytes of a file | Linux |
| objdump_variant | inspect the sections of an object file | Linux |
| objcopy_variant | tell me about objcopy | Linux |
| objcopy | copy the raw data from one file to another | Linux |
| nohup | what does nohup do? | Linux |
| nm_variant | tell me about nm | Linux |
| nm | compare symbols between two objects | Linux |
| nl | what is nl for? | Linux |
| nl | how do i make the line numbers wider in nl | Linux |
| nl | start numbering lines at fifty for this file | Linux |
| nl | how do i add a dash between line numbers and text | Linux |
| nl | count only the last blank line in a series | Linux |
| nl | how do i number all lines even if empty | Linux |
| nl | how do i use extended regex for line numbering | Linux |
| nice | how to use the nice command | Linux |
| nice | how do i use the y option with nice | Linux |
| nice | how to check nice version without running a program | Linux |
| nice | how do i use the target flag with nice | Linux |
| nice | how do i use the s flag with nice | Linux |
| nice | how do i run a command with real-time priority using nice | Linux |
| nice | run this with the old priority flag | Linux |
| nice | how do i change the priority offset when running a task | Linux |
| nice | run a background task with lower priority using nice | Linux |
| nice | run a job with high priority using nice | Linux |
| nice | run a task with the -e flag | Linux |
| mv | tell me about mv | Linux |
| mv | help me with mv command | Linux |
| mv | how to atomically swap two directories using mv | Linux |
| mv | move files but show me what is happening please | Linux |
| mv | how do i move files to a specific directory | Linux |
| mv | move files but don't overwrite existing ones | Linux |
| mv | move files but ask before overwriting anything | Linux |
| mv | move files and show very verbose output | Linux |
| mv | how do i rename a file without creating a new directory | Linux |
| mv | how to move a file and delete the existing destination first | Linux |
| more | what is the syntax for more? | Linux |
| mktemp | explain how mktemp works | Linux |
| mktemp | how do i make a temp file in the default temp dir | Linux |
| mktemp | how do i stop mktemp from yelling at me | Linux |
| mktemp | how do i make a temp file in a specific folder | Linux |
| mkfifo | what does mkfifo actually do? | Linux |
| mkdir | what does mkdir do? | Linux |
| mkdir | what is the command for new dirs? | Linux |
| mkdir | how do i see the output when creating dirs | Linux |
| mkdir | how do i make a new folder with custom read write permissions | Linux |
| melt | what does melt do? | Linux |
| melt | how do i decompress a file with melt | Linux |
| melt | how do i see verbose output for melt | Linux |
| melt | how to force melt to overwrite frozen files | Linux |
| melt | how do i melt a file to standard output | Linux |
| melt | how do i check the version of melt | Linux |
| md5sum | what does md5sum do? | Linux |
| md5sum | how do i silently check if hashes match | Linux |
| make | how to use make | Linux |
| make | show me the current directory when running make | Linux |
| make | what version of make am i running | Linux |
| make | just update the timestamps without rebuilding | Linux |
| make | run make silently without echoing recipes | Linux |
| make | stop make from using built-in implicit rules | Linux |
| make | can you show me the full make data base | Linux |
| make | how do i stop make from rebuilding everything | Linux |
| make | just show me the make commands without running them | Linux |
| make | run make but limit it if load gets too high | Linux |
| make | how do i list all jobs running at once | Linux |
| make | run make but ignore any errors that pop up | Linux |
| make | how do i see the help for make | Linux |
| make | use environment variables instead of makefile macros | Linux |
| make | show me debug info for the build | Linux |
| make | pretend the file is brand new for make | Linux |
| make | turn off keep going for make | Linux |
| make | disable the built-in variable settings for me | Linux |
| make | rebuild everything but trust symlink times instead of targets | Linux |
| make | search this dir for makefiles please | Linux |
| make | run make in the build folder without changing my current directory | Linux |
| m4 | what does m4 do? | Linux |
| ls | explain how ls works on qnx | Linux |
| ls | what does ls do? | Linux |
| ls | how do i list files horizontally in columns | Linux |
| ls | can i set the column width for ls output | Linux |
| ls | how do i see versions in the list | Linux |
| ls | list files sorted by when they were last accessed | Linux |
| ls | show files sorted by modification time | Linux |
| ls | show me file sizes in blocks | Linux |
| ls | show me files in reverse order | Linux |
| ls | how do i replace weird filename chars with question marks | Linux |
| ls | how to show a slash after directories in ls | Linux |
| ls | list files without showing the group column | Linux |
| ls | how do i list files without showing their sizes | Linux |
| ls | how do i list files with commas between them | Linux |
| ls | show file sizes in human readable format | Linux |
| ls | list files with 1024 byte block size | Linux |
| ls | show me the serial numbers for files | Linux |
| ls | how do i see the header above the columns? | Linux |
| ls | list files without the owner column | Linux |
| ls | how do i list files without sorting or details | Linux |
| ls | show me the directory itself not its contents | Linux |
| ls | how do i list the directory itself instead of its contents | Linux |
| ls | sort files by status change time | Linux |
| ls | list files with escape sequences for special chars | Linux |
| ls | show security context for files | Linux |
| ls | how do i list files sorted by extension | Linux |
| ls | list files without sorting them | Linux |
| ls | list files sorted by size | Linux |
| ls | show file names without escaping characters | Linux |
| ls | list files following symbolic links | Linux |
| ls | list files but follow command line links | Linux |
| ls | show me the files with type indicators | Linux |
| ls | list files with detailed info | Linux |
| ls | list files in vertical columns | Linux |
| ls | show all files except the parent directory entries | Linux |
| logout | what is the logout command for? | Linux |
| logname | what is my current user name? | Linux |
| ln | tell me about ln usage | Linux |
| ln | how do i see what files are being linked | Linux |
| ln | how do i move a file to a specific directory using ln | Linux |
| ln | how do i make a relative symlink with ln? | Linux |
| ln | how do i link to a symlink target directly without following it | Linux |
| ln | how do i force overwrite an existing link | Linux |
| ln | how do i link a file treating the target as a file | Linux |
| ln | how do i use the P flag with ln | Linux |
| link | what does the link command do? | Linux |
| less | how to set status line position | Linux |
| less | how do i set custom tab stops in less | Linux |
| less | how do i jump to a tag in the file | Linux |
| less | how do i search for a pattern while paging a file | Linux |
| less | how do i specify a custom keybinding file for less | Linux |
| less | how do i align the search match to the middle of the screen | Linux |
| less | how do i change the number of scrollback lines in less | Linux |
| less | how to set the scrollback buffer size in less | Linux |
| less | how do i tell less to use a custom termcap | Linux |
| less | how do i change the prompt in less | Linux |
| less | help me use the less command | Linux |
| ld_variant | what does the ld linker do? | Linux |
| ksh | help me run ksh | Linux |
| kill | send a hangup signal to a pid | Linux |
| kill | what signals can i send | Linux |
| join | tell me about join | Linux |
| join | show me the lines that did not match in the second file | Linux |
| join | how do i use tab as the field separator in join | Linux |
| join | how to join files using field 2 from both | Linux |
| join | how to fill missing fields with a default string when joining files | Linux |
| join | how do i see all lines from the first file when joining? | Linux |
| install | what does the install command do? | Linux |
| install | how do i strip symbols when installing files | Linux |
| install | how do i copy files keeping their timestamps | Linux |
| install | how do i install files and make the parent directories for me? | Linux |
| infocmp | what does infocmp do? | Linux |
| infocmp | show terminal info but make lines 80 chars wide | Linux |
| infocmp | show verbose output for infocmp | Linux |
| infocmp | show me the terminal source with use entries | Linux |
| infocmp | sort the terminfo output by termcap names | Linux |
| infocmp | how do i ignore padding specs when dumping terminal info | Linux |
| infocmp | show me caps in neither terminal | Linux |
| infocmp | just show me the terminfo names | Linux |
| infocmp | check the init and reset stuff for my terminal | Linux |
| infocmp | how do i get the terminal info as a c initializer | Linux |
| infocmp | show me the different terminal capabilities | Linux |
| infocmp | show common capabilities for current terminal | Linux |
| infocmp | what version of infocmp is installed | Linux |
| infocmp | print full terminfo without size limits | Linux |
| infocmp | show only the svr1 terminfo capabilities | Linux |
| infocmp | show terminal caps with long c names | Linux |
| infocmp | compare two terminfo files | Linux |
| infocmp | show current terminal in termcap form | Linux |
| infocmp | show terminal info in termcap format | Linux |
| infocmp | how to format complex strings one per line | Linux |
| id | what does id do? | Linux |
| id | how do i see my real id instead of effective | Linux |
| id | show me my group names instead of numbers | Linux |
| hexdump | explain the hexdump command | Linux |
| hexdump | how do i show hex bytes of a file | Linux |
| hexdump | dump some data with verbose output please | Linux |
| hexdump | how do i skip the first 10 bytes before dumping? | Linux |
| hexdump | show me the octal dump of the data | Linux |
| hexdump | how do i limit hexdump output to 10 bytes | Linux |
| hexdump | show me the file in two-byte decimal | Linux |
| hexdump | show me the file as characters please | Linux |
| hexdump | how to see octal bytes with hexdump | Linux |
| hexdump | can you show that file in canonical hex format | Linux |
| head | what does head do on qnx? | Linux |
| head | what does head do? | Linux |
| head | how do i force file headers to show up | Linux |
| head | how do i use the u flag with head | Linux |
| head | how do i use head with the r flag | Linux |
| head | how to hide file headers when using head | Linux |
| head | how do i limit output to megabytes with head | Linux |
| head | how do i check the first few lines of a file | Linux |
| head | head file with e option | Linux |
| head | how do i use the b flag with head | Linux |
| hd | what does the hd command do? | Linux |
| hd | how do i dump a file in hex | Linux |
| hd | show me the verbose hex dump | Linux |
| hd | how do i skip the first 10 bytes of a file | Linux |
| hd | show me the octal dump of the data | Linux |
| hd | show only the first 10 bytes of the hex dump | Linux |
| hd | show me the decimal view of the data | Linux |
| hd | how do i view files as characters | Linux |
| hd | show me the hex dump with decimal offsets | Linux |
| gzip | what does gzip do? | Linux |
| gzip | how do i check if my gzipped files are okay | Linux |
| gzip | how do i pipe compressed output to stdout with gzip | Linux |
| gunzip | what does gunzip do? | Linux |
| gunzip | what does the gunzip command actually do? | Linux |
| gunzip | how do i check the version of gunzip | Linux |
| gunzip | can i check if my gzip file is still good without extracting it? | Linux |
| gunzip | how do i recursively uncompress all files in a folder | Linux |
| gunzip | how to uncompress without any output messages | Linux |
| gunzip | how do i decompress without keeping names | Linux |
| gunzip | how do i list the details of my compressed files | Linux |
| gunzip | decompress files but keep the originals | Linux |
| gunzip | how do i see the gunzip help | Linux |
| gunzip | how do i force overwrite existing files when decompressing | Linux |
| gunzip | how do i decompress a file to standard output | Linux |
| gunzip | how do i check the version of the gunzip utility | Linux |
| gunzip | how to restore original timestamps when uncompressing files | Linux |
| gunzip | how do i list the original file sizes before decompressing | Linux |
| groups | what is the groups tool for? | Linux |
| grep | help me with grep | Linux |
| grep | what does host grep actually do? | Linux |
| grep | how do i grep null terminated data | Linux |
| grep | how do i match whole lines only | Linux |
| grep | how do i grep for a whole word only | Linux |
| grep | show me lines that do not match this pattern | Linux |
| grep | can you hide errors when files are missing? | Linux |
| grep | quietly check if pattern exists without printing results | Linux |
| grep | check if error is in logs without printing anything | Linux |
| grep | how do i print just the matching parts with grep | Linux |
| grep | search for pattern and show line numbers | Linux |
| grep | search logs without showing which file matched | Linux |
| grep | how to load multiple patterns from a file with grep | Linux |
| grep | how do i specify a pattern with grep | Linux |
| grep | how do i search for multiple patterns in one go | Linux |
| grep | show me the byte offset for matched lines | Linux |
| grep | how do i force grep to treat binary files as text | Linux |
| grep | how do i make grep output null terminated? | Linux |
| grep | how do i make grep skip specific file patterns | Linux |
| grep | find matches in subdirs and follow links | Linux |
| grep | find all files with that pattern recursively | Linux |
| grep | how do i grep only files matching a specific pattern | Linux |
| grep | which files are missing the specific text pattern | Linux |
| grep | how do i see the filename for every match | Linux |
| grep | how do i use grep for fixed string matching | Linux |
| grep | show me a few lines before the match please | Linux |
| grep | show a few lines after the match please | Linux |
| getconf | tell me about getconf | Linux |
| gdbserver | what is gdbserver on qnx? | Linux |
| gdb_variant | what does gdb do? | Linux |
| gdb | attach to a running process id | Linux |
| gcov_variant | tell me about gcov | Linux |
| gcov | what version of gcov is installed | Linux |
| gcov | how do i keep full paths in gcov output files | Linux |
| gcov | how do i specify the directory for gcov data files | Linux |
| gcov | just show me the coverage stats without saving files | Linux |
| gcov | how do i get long filenames for gcov output | Linux |
| gcov | show me the help options for gcov | Linux |
| gcov | show branch counts as numbers not percentages | Linux |
| gcc_variant | help me with g++ | Linux |
| gawk | tell me about gawk | Linux |
| gawk | how do i run an awk script from a file | Linux |
| gawk | run gawk in compatibility mode | Linux |
| fuser | what does fuser actually do? | Linux |
| fuser | who owns the processes using my open files | Linux |
| fuser | check if a file is open silently | Linux |
| fuser | check if specific files are open on a block device | Linux |
| fuser | check processes using the mounted filesystem | Linux |
| freeze | what does freeze do exactly? | Linux |
| freeze | show me the compression stats while freezing | Linux |
| freeze | force compress a file without asking me first | Linux |
| freeze | uncompress to screen with bigger buffer | Linux |
| freeze | how to compress a file to stdout without touching it | Linux |
| freeze | what version is this freeze utility running? | Linux |
| fold | what does fold do exactly? | Linux |
| fold | fold text counting bytes not columns | Linux |
| fmt | what does fmt do? | Linux |
| find | find files that match a pattern | Linux |
| find | what is find? | Linux |
| find | how do i follow command line symlinks with find | Linux |
| file | what does the file command do? | Linux |
| file | how do i check file types without headers | Linux |
| file | how do i see file types without the names | Linux |
| file | how do i follow symlinks when checking file types | Linux |
| fgrep | what does fgrep actually do? | Linux |
| fgrep | what does fgrep do? | Linux |
| fgrep | how to treat input as null terminated lines | Linux |
| fgrep | how do i match whole lines only with fgrep | Linux |
| fgrep | how do i fgrep only full matching lines | Linux |
| fgrep | how do i print lines that do not match a specific string | Linux |
| fgrep | how do i invert the match results for fgrep | Linux |
| fgrep | how do i search without error messages | Linux |
| fgrep | search recursively with fgrep for a fixed pattern | Linux |
| fgrep | how to make fgrep stay quiet | Linux |
| fgrep | just tell me if the text is there | Linux |
| fgrep | how do i print only the matching parts with fgrep | Linux |
| fgrep | how do i see line numbers when searching for a string | Linux |
| fgrep | how do i see line numbers when searching text | Linux |
| fgrep | limit fgrep output to two lines of results only | Linux |
| fgrep | how do i just see the file names containing the string | Linux |
| fgrep | which files have that exact string | Linux |
| fgrep | how do i ignore case when using fgrep | Linux |
| fgrep | how do i search without caring about case sensitivity | Linux |
| fgrep | how do i hide the headers when using fgrep | Linux |
| fgrep | how do i search for patterns from a list file | Linux |
| fgrep | how do i search for a specific pattern using fgrep | Linux |
| fgrep | how many lines match that string in the log | Linux |
| fgrep | how do i just count the matches with fixed string grep | Linux |
| fgrep | how do i see where the match is in the file | Linux |
| fgrep | how do i use fgrep to null terminate output lines | Linux |
| fgrep | how do I skip small files with fgrep | Linux |
| fgrep | how do i use the M flag with fgrep | Linux |
| fgrep | how do i list files that do not contain a specific string with fgrep | Linux |
| fgrep | how do i show filenames when searching text | Linux |
| fgrep | show extended regex matches with fgrep | Linux |
| fgrep | how do i see context lines around matches | Linux |
| fgrep | how do i see lines before a match with fgrep | Linux |
| fgrep | show two lines after the match | Linux |
| fcat | what does fcat do? | Linux |
| false | what is the false command for? | Linux |
| expr | how to test if a variable is empty | Linux |
| expr | what does expr actually do? | Linux |
| expand | help me with expand please | Linux |
| expand | how do i set custom tab stops using expand | Linux |
| expand | how do i use the s flag with expand | Linux |
| expand | how do i list line numbers when expanding tabs | Linux |
| expand | how do i invert the tab conversion with expand | Linux |
| expand | can i use the b flag with expand | Linux |
| expand | can i use the a flag with expand | Linux |
| env | how to use env on the host | Linux |
| env | what is env target for? | Linux |
| elvis | what does elvis actually do? | Linux |
| elvis | how do i set the scroll amount in elvis | Linux |
| elvis | run a script from stdin in elvis | Linux |
| elvis | restart my elvis session after a crash | Linux |
| elvis | how do i log elvis messages to a file instead of stderr | Linux |
| elvis | open elvis in input mode for quick editing | Linux |
| elvis | how to tell elvis to use a specific session file | Linux |
| elvis | start elvis in ex command mode please | Linux |
| elvis | how do i run a command right when elvis opens | Linux |
| elvis | how do i open a file in binary mode with elvis | Linux |
| elvis | open files in separate windows with elvis | Linux |
| elvis | start elvis with more verbose output | Linux |
| elvis | start elvis in safer security mode | Linux |
| elvis | open elvis in read-only mode to prevent editing | Linux |
| elvis | how do i set the block size for elvis | Linux |
| egrep | what is egrep used for? | Linux |
| egrep | tell me about egrep | Linux |
| egrep | look for strings with erex | Linux |
| egrep | how do i make egrep treat nulls as line separators | Linux |
| egrep | match the whole line only | Linux |
| egrep | how do i match only whole words in a pattern | Linux |
| egrep | how do i exclude lines with egrep | Linux |
| egrep | how do i see lines that do not match my pattern | Linux |
| egrep | can you make egrep stay quiet during the search | Linux |
| egrep | how do i stop error messages when searching text | Linux |
| egrep | search for pattern in all folders | Linux |
| egrep | just tell me if that line is there | Linux |
| egrep | just check if the pattern exists without printing | Linux |
| egrep | just show me the matching parts of the text | Linux |
| egrep | show line numbers when searching text | Linux |
| egrep | how do i show line numbers when using egrep | Linux |
| egrep | show only the first two matches from log file | Linux |
| egrep | just show me which files have the match | Linux |
| egrep | just list files that have matching lines | Linux |
| egrep | egrep without showing filenames | Linux |
| egrep | how do i use egrep to read patterns from a file | Linux |
| egrep | how do i match patterns from a file | Linux |
| egrep | how many lines match this pattern | Linux |
| egrep | how do i just count the matching lines | Linux |
| egrep | show byte offsets for pattern matches | Linux |
| egrep | egrep binary files as text please | Linux |
| egrep | how do i print null terminated lines with egrep | Linux |
| egrep | how do i show the input but skip the matches | Linux |
| egrep | how do i match lines with the -M flag | Linux |
| egrep | which files do not have any matches | Linux |
| egrep | how to skip binary files when using egrep | Linux |
| egrep | how do i show filenames with egrep matches | Linux |
| egrep | how do i search for a fixed string with egrep | Linux |
| egrep | how do i use egrep with extended regex | Linux |
| egrep | how do i see context lines around matches | Linux |
| egrep | show one line before matches | Linux |
| egrep | show lines after the match with egrep | Linux |
| echo | what is echo for? | Linux |
| echo | what is the echo syntax? | Linux |
| echo | how do i print text without a newline at the end | Linux |
| echo | show a string without a newline | Linux |
| du | explain the flags for du | Linux |
| du | check disk usage but stay on the same filesystem | Linux |
| du | show disk usage in megabytes for current dir | Linux |
| du | du without deduplicating hard links | Linux |
| du | show me the total disk usage for my files | Linux |
| du | show disk usage in apparent bytes | Linux |
| du | show disk usage for every file in current dir | Linux |
| du | how do i use 512 byte blocks for du? | Linux |
| du | check disk usage following command line links | Linux |
| dos2unix | tell me about dos2unix | Linux |
| dirname | help me with the dirname command | Linux |
| dirname | what is dirname for? | Linux |
| diff | help me with the diff command | Linux |
| diff | compare files but show spaces instead of tabs | Linux |
| diff | how do i check if two files are actually the same | Linux |
| diff | recursively compare two directories | Linux |
| diff | how do i find the smallest set of changes between two files | Linux |
| diff | compare files but ignore whitespace differences | Linux |
| diff | how do i make tabs line up when diffing? | Linux |
| diff | how do i make diff start with a specific file in dirs | Linux |
| diff | compare files but treat missing ones as empty | Linux |
| diff | how to use a custom label in the diff header | Linux |
| diff | show diff with regex context matching | Linux |
| df | what does df do exactly? | Linux |
| df | show me just the mount points and types | Linux |
| df | check disk space in kilobytes please | Linux |
| df | show me all statvfs info for my disks | Linux |
| df | show disk usage with column headings | Linux |
| dd | what does dd do? | Linux |
| date | what does date do? | Linux |
| date | how do i tell date to use a custom set format | Linux |
| cut | what is the cut utility for? | Linux |
| cut | how to cut fields but skip lines without delimiters | Linux |
| cut | how do i cut bytes without splitting utf8 characters | Linux |
| cut | how to set a custom output separator when cutting fields | Linux |
| cut | extract fields using a regex delimiter | Linux |
| cut | cut fields without sorting the list | Linux |
| cut | how do i select unicode columns from a file | Linux |
| crontab | help me with crontab please | Linux |
| crontab | how do i view the crontab for a specific user | Linux |
| crontab | how do i delete my scheduled tasks | Linux |
| crontab | show me my scheduled cron jobs | Linux |
| crontab | how do i set a custom crontab directory | Linux |
| cron | run the cron daemon | Linux |
| cron | how do i run cron polling every minute for clock skew | Linux |
| cron | start cron service | Linux |
| crc32 | what does crc32 do? | Linux |
| cpio | tell me about cpio | Linux |
| cpio | how do i make cpio talk more when i use it | Linux |
| cpio | how do i copy files to a directory using cpio pass mode | Linux |
| cpio | how do i force cpio to overwrite old files while extracting | Linux |
| cpio | extract archive creating missing directories | Linux |
| cpio | how do i change the owner when extracting cpio files | Linux |
| cpio | how do i make cpio follow symlinks when archiving | Linux |
| cp | how to use cp | Linux |
| cp | copy files and show me what is happening | Linux |
| cp | how do i copy only if the new file is newer | Linux |
| cp | copy files to a specific target directory | Linux |
| cp | how do i make a symlink instead of copying files | Linux |
| cp | copy files recursively please | Linux |
| cp | how do i copy files without overwriting existing ones | Linux |
| cp | how do i hard link a file instead of copying it | Linux |
| cp | how do I copy files but ask before overwriting anything | Linux |
| cp | copy stuff but delete the destination if it's not writable | Linux |
| cp | how to copy files without following their symbolic links | Linux |
| cp | how do i force cp to treat the destination as a file | Linux |
| cp | how do i copy files without following symlinks | Linux |
| cp | copy files but follow all symbolic links instead of copying them as links | Linux |
| cp | how do i follow command line symlinks when copying? | Linux |
| cp | how to delete the destination file before copying | Linux |
| cp | copy files keeping their parent directories | Linux |
| comm | what is the syntax for comm? | Linux |
| cmp | what does cmp do? | Linux |
| clear | explain the clear command | Linux |
| cksum | what is the cksum utility for? | Linux |
| cksum | tell me about the cksum command | Linux |
| cksum | how do i use pre-inversion with cksum | Linux |
| cksum | how to run cksum without length in crc | Linux |
| cksum | how do i use little endian checksums | Linux |
| cksum | how do i skip post-inversion in cksum | Linux |
| cksum | show me the checksum in hex format | Linux |
| chown | what is chown for? | Linux |
| chown | how do I change ownership and see what happens | Linux |
| chown | how to change ownership without following symlinks | Linux |
| chown | how do i ignore errors when changing file ownership | Linux |
| chown | how do i keep chown from following symlinks when changing owners | Linux |
| chown | how to change ownership following symbolic links | Linux |
| chown | how do i use chown with the H flag | Linux |
| chmod | what does chmod do? | Linux |
| chmod | grant execute access to a script | Linux |
| chgrp | help me with the chgrp command | Linux |
| chgrp | change group verbosely so i can see what happens | Linux |
| chgrp | how to change group of the link itself not the target | Linux |
| chgrp | change group but ignore all errors | Linux |
| chgrp | change group recursively without following links | Linux |
| chgrp | how to change group recursively following all symlinks | Linux |
| chgrp | recursively change group following only command line symlinks | Linux |
| chemod | tell me about chemod | Linux |
| chemod | show verbose output when changing extended mode bits | Linux |
| chemod | clear the extended mode bits on a directory | Linux |
| cat | tell me about the cat command | Linux |
| cat | what is in the magic number configuration? | Linux |
| cat | how to view ssh protocol version | Linux |
| cat | display the sshd moduli configuration | Linux |
| cat | how to view the service name mappings | Linux |
| cat | how to view rtadvd configuration | Linux |
| cat | show rpc service details | Linux |
| cat | how do i read /etc/resolv.conf? | Linux |
| cat | what does /etc/protocols actually contain? | Linux |
| cat | show the network filtering configuration | Linux |
| cat | show me the lookup order for hosts | Linux |
| cat | can you show network name info? | Linux |
| cat | what is in /etc/hosts? | Linux |
| cat | open /etc/fstab please | Linux |
| cat | i want to add a new nfs share | Linux |
| cat | show me the hidden chars in the log | Linux |
| cat | how do i make cat copy one byte at a time | Linux |
| cat | how do i see tabs as caret i in files | Linux |
| cat | show me lines with dollar signs at the end | Linux |
| cal | help me with the cal command | Linux |
| cal | show calendar without highlighting today | Linux |
| bzcat | how to use bzcat | Linux |
| bunzip2 | what does bunzip2 do? | Linux |
| bunzip2 | decompress this file with verbose output | Linux |
| bunzip2 | how do i check if a bzip2 file is corrupted | Linux |
| bunzip2 | how to keep the original file after decompressing with bunzip2 | Linux |
| bunzip2 | how do i force decompression even if the file name is wrong | Linux |
| bunzip2 | how do i decompress a file to stdout | Linux |
| bison | how to use bison command | Linux |
| bc | what does bc do for me? | Linux |
| bc | run bc with warnings for non-posix extensions | Linux |
| bc | run bc in strict posix mode | Linux |
| bc | start bc without the version info | Linux |
| basename | what is the easiest way to get the filename? | Linux |
| basename | explain the basename command | Linux |
| basename | how do i get basenames for multiple files at once | Linux |
| base64 | help me with base64 please | Linux |
| base64 | decode this base64 but ignore the weird characters | Linux |
| ascii | what is ascii for? | Linux |
| as_variant | how to use the as command | Linux |
| ar_variant | tell me about ar | Linux |
| ar | list contents of a static lib | Linux |
| ar | view what is inside a library | Linux |
| ar | create a static library archive | Linux |
| ar | make a .a file from objects | Linux |
| ar | delete objects from a library | Linux |
| addr2line_variant | what does addr2line do? | Linux |
|  | how to get line count | Linux |

**Actions (watch the `slog2info` stream, run when the user action applies)**

| action | log lines | result command | outcome | how to run |
| --- | --- | --- | --- | --- |
| Notify on error | 10:00:00 boot: starting services<br>10:00:00 io: /dev/uart0 ready<br>10:00:01 io-sock: connection attempt to closed port 127.0.0.1:9<br>10:00:02 my_app: ERROR failed to open /etc/my_app.conf<br>10:00:03 cron: hourly job done<br>10:00:04 net: link up at 1000 Mb/s | echo "ALERT: ERROR detected in log" > /dev/slog2/error | triggers | slog2info -w -S \| xman --action "Notify on error" |
| Notify on error | 10:00:00 boot: starting services<br>10:00:01 my_app: service ready<br>10:00:02 my_app: listening on port 8080<br>10:00:03 cron: hourly job done<br>10:00:04 net: link up at 1000 Mb/s | no action | no action | slog2info -w -S \| xman --action "Notify on error" |
| Log warnings to slog | 10:00:00 boot: starting services<br>10:00:01 my_app: connected to peer<br>10:00:02 my_app: WARNING disk usage above 90%<br>10:00:03 my_app: continuing normally<br>10:00:04 cron: hourly job done | echo "WARNING: disk usage above 90%" > /dev/slog2/warning | triggers | slog2info -w -S \| xman --action "Log warnings to slog" |
| Broadcast a message to the system log | 10:00:00 boot: starting services<br>10:00:01 net: link up at 1000 Mb/s<br>10:00:05 my_app: checkpoint reached<br>10:00:06 my_app: resuming work<br>10:00:07 cron: hourly job done | echo "checkpoint reached" > /dev/slog2/info | triggers | slog2info -w -S \| xman --action "Broadcast a message to the system log" |
| Restart a server that stopped responding | 10:00:00 boot: starting services<br>10:00:59 monitor: periodic check<br>10:01:00 monitor: my_server missed an unblock pulse<br>10:01:01 monitor: retrying<br>10:01:02 cron: hourly job done | server-monitor 30 my_server on -d my_server | triggers | slog2info -w -S \| xman --action "Restart a server that stopped responding" |
| Kill a hung process | 10:00:00 boot: starting services<br>10:01:58 my_app: handled request 41<br>10:02:00 my_app: not responding<br>10:02:01 my_app: queue depth 128<br>10:02:02 cron: hourly job done | slay my_app | triggers | slog2info -w -S \| xman --action "Kill a hung process" |
| Capture a kernel trace to a file | 10:00:00 boot: starting services<br>10:02:59 my_app: request 12 in 3ms<br>10:03:00 my_app: latency spike detected<br>10:03:01 my_app: request 13 in 9ms<br>10:03:02 cron: hourly job done | tracelogger -s 10 -f /tmp/trace.kev | triggers | slog2info -w -S \| xman --action "Capture a kernel trace to a file" |
| Send a program's output to the system log | 10:00:00 boot: starting services<br>10:03:59 cron: idle<br>10:04:00 starting my_service<br>10:04:01 my_service: ready<br>10:04:02 net: link up at 1000 Mb/s | my_service >/dev/slog2/stdout 2>/dev/slog2/stderr | triggers | slog2info -w -S \| xman --action "Send a program's output to the system log" |
| Show the latest system log entries | 10:00:00 boot: starting services<br>10:04:59 cron: idle<br>10:05:00 need a status snapshot<br>10:05:01 net: link up at 1000 Mb/s<br>10:05:02 cron: hourly job done | slog2info | triggers | slog2info -w -S \| xman --action "Show the latest system log entries" |
| List the message queues | 10:00:00 boot: starting services<br>10:05:59 cron: idle<br>10:06:00 checking IPC state<br>10:06:01 net: link up at 1000 Mb/s<br>10:06:02 cron: hourly job done | mqueue | triggers | slog2info -w -S \| xman --action "List the message queues" |
| Notify me when the disk is full | 10:00:00 boot: starting services<br>10:06:59 cron: idle<br>10:07:00 df: /data 12G free<br>10:07:01 my_app: cache warmed<br>10:07:02 net: link up at 1000 Mb/s | no action | no action | slog2info -w -S \| xman --action "Notify me when the disk is full" |
| Notify me when the disk is full | 10:00:00 boot: starting services<br>10:06:59 cron: idle<br>10:07:00 df: /data 0G free, No space left on device<br>10:07:01 my_app: write failed<br>10:07:02 net: link up at 1000 Mb/s | echo "ALERT: /data is full" > /dev/slog2/error | triggers | slog2info -w -S \| xman --action "Notify me when the disk is full" |

# sysadmin-toolbox

A collection of Linux utility scripts for everyday system administration tasks, organised by category.

> **Please read the [DISCLAIMER](DISCLAIMER.md) before running any script.**
> Scripts are provided as-is, with no warranty. Always review a script and test it on a non-production system first.

## Contents

| Category | Script | Description |
|----------|--------|-------------|
| [`disk/`](disk/) | [`diskspace.sh`](disk/diskspace.sh) | Analyse storage usage: filesystems, inodes, largest directories and files, common space hogs, Docker and journal usage, and deleted-but-open files |

More scripts will be added over time.

## Repository structure

```
sysadmin-toolbox/
├── README.md        # This file
├── DISCLAIMER.md    # Warranty and liability notice
├── LICENSE          # MIT License
└── disk/            # Storage and filesystem tools
    └── diskspace.sh
```

Each category lives in its own folder (for example `disk/`, `network/`, `system/`, `security/`, `backup/`), created when its first script is added.

## Getting started

```bash
git clone https://github.com/mjpradeepraj/sysadmin-toolbox.git
cd sysadmin-toolbox
chmod +x disk/diskspace.sh
./disk/diskspace.sh -h
```

### Requirements

- A Linux system with Bash 4 or later
- Standard GNU tools (`df`, `du`, `find`, `awk`, `sort`)
- Optional: `lsof`, `journalctl` and `docker`, used for extra reports when present

## Script reference

### `disk/diskspace.sh`

Reports where disk space is going. It only reads and reports. It never deletes or changes anything, and the cleanup commands it prints at the end are suggestions only.

```bash
sudo ./disk/diskspace.sh                    # analyse /
./disk/diskspace.sh -p /home -n 20          # top 20 entries under /home
./disk/diskspace.sh -p /var -s 500 -d 2     # files over 500MB, 2 levels deep
```

| Flag | Meaning | Default |
|------|---------|---------|
| `-p` | Path to analyse | `/` |
| `-n` | Number of top entries to show | `10` |
| `-s` | Minimum file size in MB for the large-file list | `100` |
| `-d` | Directory depth for the breakdown | `1` |
| `-h` | Show help | |

Run with `sudo` for complete results on system directories. Scanning `/` can take a while on large disks.

## Conventions for new scripts

- Put each script in the folder for its category and make it executable.
- Start with `#!/usr/bin/env bash` and a header comment covering purpose, usage, and options.
- Include a `-h` option that prints usage.
- Prefer read-only behaviour. Any script that changes the system should say so clearly, ask for confirmation, or support a dry-run mode.
- Add a row to the Contents table above.

## Disclaimer

These scripts are provided **"as is"**, without warranty of any kind. You use them at your own risk. The author is not liable for data loss, system damage, downtime, or any other consequence of their use. Review every script and command before running it, especially with elevated privileges, and test on a non-production system first. See [DISCLAIMER.md](DISCLAIMER.md) for the full notice.

## AI-assisted creation

The scripts and documentation in this repository were created with the assistance of AI ([Claude](https://claude.ai), by Anthropic). AI-generated code and text can contain mistakes or make assumptions that don't hold on your system, so read and test everything before relying on it.

## License

Released under the [MIT License](LICENSE).

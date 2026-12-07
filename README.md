# cairn, the command-line tool of Cairn

Cairn shows a software team its cloud system: what runs, how it is connected, what is
exposed, what changed and what needs attention. It runs inside your own cloud. This
repository holds the releases of `cairn`, the tool you install on your computer to set
Cairn up and to use it from a terminal.

## Install

```sh
curl -fsSL https://get.cairnpilot.com | sh
```

The script downloads the release for your system (macOS or Linux, arm64 or x86_64),
checks that the list of checksums was signed with the Cairn Pilot release key, checks
the file against that list, and only then installs it to `/usr/local/bin` (or
`~/.local/bin`). You can read it first: [install.sh](install.sh).

A specific version, or another directory:

```sh
curl -fsSL https://get.cairnpilot.com | CAIRN_VERSION=0.1.0 CAIRN_INSTALL_DIR=$HOME/bin sh
```

## Check a download by hand

Each release has the archives, `checksums.txt` and `checksums.txt.sig`. With the public
key below saved as `release.pem`:

```sh
openssl dgst -sha256 -verify release.pem -signature checksums.txt.sig checksums.txt
shasum -a 256 -c checksums.txt --ignore-missing
```

```
-----BEGIN PUBLIC KEY-----
MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEy57asi8QXzrqRl93OJ/o0HBJrj5g
cKivKEPRx3Zxgh4oejQMtQ2r+hssaCpvTqySuL3LzLqgSJ8LYZa35r3RzA==
-----END PUBLIC KEY-----
```

## What the tool contains

Only the client. It talks to a Cairn server that you run, with a token of yours. It
holds no license key and no part of the Cairn server.

## License

Copyright (c) 2026 Cairn Pilot. All rights reserved. You may download and run this
tool to install and operate licensed copies of Cairn. It comes without warranty.

# Launchd Service Packaging

## Why Raw Plists Are Used

Service ports in this repository frequently need arguments or environment variables that the generated daemondo wrapper does not express cleanly. Their Portfiles install a raw launchd plist and still set:

```tcl
startupitem.create  no
startupitem.type    launchd
```

This preserves MacPorts startup-item behavior and notes while preventing wrapper generation. Representative ports are `www/collie/Portfile`, `devel/grok2api/Portfile`, `www/caddy-custom/Portfile`, `net/cdns/Portfile`, and the service-only ports under `net/`.

## Template Contract

Keep a port’s plist in its sibling `files/` directory, usually named `org.macports.<name>.plist`. Use explicit template tokens for values determined by MacPorts:

- `@@PREFIX@@` for `${prefix}`.
- `@@NAME@@` for `${name}` or `${subport}` as selected by the Portfile.
- `@@ORIG_NAME@@` when the installed executable/config directory differs from the port name.
- A purpose-specific token only when an entire XML fragment is conditional, such as `@@ENVIRONMENT@@` in `www/unblock-netease-music/files/org.macports.unblock-netease-music.plist`.

The Portfile must replace every token in the staged copy. Do not rewrite the source template in place. If one plist is shared by subports, install it under the subport-specific destination and substitute `${subport}` into the label/path, as in `devel/grok2api/Portfile`.

## Installation Layout

Follow the repeated raw-plist layout:

1. Install the plist at `${prefix}/etc/LaunchDaemons/org.macports.<port>/org.macports.<port>.plist`, staged below `${destroot}`.
2. Replace tokens with `reinplace` against `${destroot}${launchfile}`.
3. Create `${destroot}/Library/LaunchDaemons`.
4. Add a staged symlink whose target is the final `${prefix}/etc/LaunchDaemons/...` path.
5. Set the staged LaunchDaemons tree to `${install.user}:wheel` when the service requires that ownership.

`www/collie/Portfile` gives the clearest `launchdir`/`launchfile` form. `net/sing-box-ref1nd/Portfile` shows how to vary the destination by `${subport}` while reusing an original-name plist.

## Runtime Paths and State

Use `ProgramArguments` arrays rather than one shell command string. All packaged executable/config paths should derive from `@@PREFIX@@`; avoid fixed `/opt/local` paths. Keep labels under `org.macports.*`.

Ensure every plist working directory, log path, config path, and data path is created by packaging or activation:

- Install immutable example configs during `destroot`.
- Copy an example to the live config in `post-activate` only if absent.
- Create data/log directories conditionally or declare packaged empty directories in `destroot.keepdirs`.

`devel/grok2api/Portfile` protects existing secrets by copying `config.yaml.example` only on first activation. `www/collie/Portfile` declares data/log directories and the plist points its working directory at the matching data path.

Do not put user-specific secrets or login-session assumptions into a system LaunchDaemon. Document required operator customization in `notes`; Collie’s notes explicitly call out `HERDR_SOCKET_PATH` and `HOME` because launchd does not run as the login user.

## Validation

Most templates can be checked directly:

```sh
plutil -lint path/to/files/org.macports.name.plist
```

A template containing a token that stands for raw XML is not valid until rendered. For `@@ENVIRONMENT@@`, copy to a temporary file, replace that token with either an empty string or the intended `<key>...</key><string>...</string>` fragment, then run `plutil -lint` on the temporary file. String-valued tokens such as `@@PREFIX@@` do not by themselves prevent XML parsing.

After installation testing is explicitly appropriate, verify both MacPorts lifecycle behavior (`port load`/`port unload`) and the daemon’s own readiness/status path. Do not treat plist syntax alone as service verification.

# herdr-web-ui

MacPorts packaging for [devswha/herdr-web-ui](https://github.com/devswha/herdr-web-ui).

Vite builds `dist/`. The job runs `bun server/index.ts` through
`${prefix}/bin/herdr-web-ui`. That entry is unmanaged, so the in-app
update check never starts. Upgrade with `sudo port upgrade herdr-web-ui`.

```text
${prefix}/bin/herdr-web-ui
${prefix}/share/herdr-web-ui/
  package.json
  dist/
  server/
  shared/
  node_modules/
${prefix}/etc/herdr-web-ui/.env.example
${prefix}/var/lib/herdr-web-ui/
```

```sh
sudo port load herdr-web-ui
sudo port unload herdr-web-ui
```

    config  ${prefix}/etc/herdr-web-ui/.env
    state   ${prefix}/var/lib/herdr-web-ui

User agent: `~/.config/herdr-web-ui/.env` and `~/.local/state/herdr-web-ui`.
Copy `${prefix}/share/herdr-web-ui/local.macports.herdr-web-ui.plist` to
`~/Library/LaunchAgents` and replace `@@HOME@@`.

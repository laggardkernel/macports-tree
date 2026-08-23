# Reuse and PortGroup Guide

Use this guide before adding a helper procedure, copying a phase block, or extending a local PortGroup.

## Search Before Adding

Search by behavior, not only by the proposed identifier:

```sh
rg 'PortGroup|console_scripts|LaunchDaemons|post-activate|xinstall|reinplace' -g Portfile -g '*.tcl'
```

Inspect at least the existing local PortGroups under `_resources/port1.0/group/` and comparable Portfiles in other categories.

## Choose the Smallest Owner

- Keep behavior in a Portfile when it is specific to one upstream package, build layout, or runtime command.
- Put behavior in a local PortGroup when multiple current ports share a phase/default/install-layout contract.
- Put a static executable/config/plist beside one port in `files/` when it is that port’s runtime asset.
- Use a standard MacPorts PortGroup before creating a local replacement.

Examples:

- Python, Node, and Ruby isolated runtime layouts are shared PortGroups because they own repeatable build/destroot contracts.
- `lkutil 1.0` shares environment-wrapper generation.
- Collie’s wrapper remains `www/collie/files/collie` because its commands and environment are specific to Collie.
- Raw launchd installation is repeated, but each plist/runtime-state contract differs; preserve the explicit Portfile pattern unless a real shared API can cover existing consumers without speculative options.

## Avoid False Reuse

Similar-looking Tcl is not automatically one abstraction. Keep code separate when:

- `${name}`, `${subport}`, and `${orig_name}` semantics differ materially.
- One service owns mutable config while another only owns logs.
- A PortGroup would need flags used by only one consumer.
- The shared helper would hide MacPorts phase boundaries or staged/final path distinctions.

Do not add extension points for hypothetical future ports. The current local PortGroups expose only concrete paths, package inputs, and console-script lists needed by their consumers.

## Changing Existing Shared Code

1. List every consumer.
2. Identify public options, defaults, callbacks, phase overrides, and generated layout.
3. Preserve lazy evaluation; option reads can trigger defaults before the consuming Portfile finishes loading.
4. Keep old behavior by default unless every consumer is intentionally migrated.
5. Lint every consumer and run the full temporary index parse.
6. Update `.trellis/spec/portgroups/index.md` if consumers or responsibility change.

## Review Test

A reuse change is justified when the resulting owner is easier to understand than the duplicated concrete code, has at least two real consumers or one clearly standard protocol boundary, and does not require unrelated configurability. Otherwise, keep the implementation local.

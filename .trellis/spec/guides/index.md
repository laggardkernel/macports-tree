# Shared Port-Tree Guides

These guides apply across the repository’s Portfile, PortGroup, support-file, and maintenance layers.

| Guide | Use it when |
| --- | --- |
| [Cross-Layer Packaging Guide](./cross-layer-thinking-guide.md) | A change crosses source setup, build, staged install, activation, launchd, or runtime state |
| [Reuse and PortGroup Guide](./code-reuse-thinking-guide.md) | Similar Tcl or install behavior exists in multiple ports, or a new helper/PortGroup is proposed |

## Always Check

- Trace final installed paths separately from staged `${destroot}` paths.
- Search before changing a shared token, option, PortGroup, support-file name, runtime path, or revision.
- Review Portfile and `files/` changes together.
- Inspect linter output text and run a temporary full-tree index parse.
- Keep unrelated dirty work untouched.

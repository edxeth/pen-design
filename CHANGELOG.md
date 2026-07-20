# Changelog

All notable changes to `pencil-design` are documented here.

## [1.0.1] - 2026-07-20

### Fixed

- Broadened the Linux Desktop MCP resolver to search all AppImage mount roots, including Pen mounts.
- Added `Pen.app` and legacy `Pencil.app` locations to the macOS resolver.
- Updated resolver diagnostics to identify the pen.dev desktop app and its legacy name.

### Changed

- Made `pen.dev`, `@pen.dev/cli`, and `pen` the canonical product, package, and CLI names.
- Updated the skill references to use `docs.pen.dev` and the current `@pen.dev/cli` 0.3.0 package.
- Documented compatibility for the older `@pencil.dev/cli` package and `pencil` CLI alias.
- Preserved the `pencil-design` install name, `pencil` MCP server key, and `~/.pencil` configuration paths.

## [1.0.0] - 2026-06-25

- Initial release of the `pencil-design` skill for designing and editing `.pen` files through the Pencil MCP server.

[Unreleased]: https://github.com/edxeth/pencil-design/compare/v1.0.1...HEAD
[1.0.1]: https://github.com/edxeth/pencil-design/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/edxeth/pencil-design/releases/tag/v1.0.0

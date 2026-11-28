# Changelog

## 2026-11-29

### Added

- Immutable per-job parser contexts with compiler/RTL values, defines and
  include/search paths. Project indexing applies one context to every unit and
  include lookup while workers retain separate builder instances.
- Explicit target compiler/RTL values for conditional expressions, independent
  of the compiler used to build the parser. `InitDefinesForCompilerVersion` and a
  version-aware file `Run` overload select version-derived symbols without
  inventing platform, CPU or project settings.
- `pmStopAfterImplementationUses` for unit dependency discovery, alongside full
  and interface-only parsing. Existing Boolean `InterfaceOnly` calls remain valid.
- Protected virtual lexer creation and conditional-evaluation hooks, plus virtual
  AST child access and single-kind node lookup.
- `.vsdcache` exclusions for Delphi language-tooling caches.

### Fixed

- Strong type aliases retain their distinction from ordinary aliases through
  `anType = strong`, without removing existing declaration-kind metadata.
- Target compiler and RTL values remain consistent in lookahead snapshots.
  Selecting a target does not enable all older `VERxxx` symbols or mix mutually
  exclusive platform/CPU symbols. Invalid version inputs preserve valid state.
- Project-indexer compatibility with FPC through portable comparer classes and
  conditional weak attributes, path handling and safe case-insensitive key hashing.
  Parsed project units retain their source filename; repeated explicit unit paths
  and differently cased cyclic dependencies reuse the same cached unit.
- Project dependency discovery recognizes the builder's distinct program,
  library and package roots rather than requiring every root to be a unit node.

See [UPSTREAM.md](UPSTREAM.md#additional-community-integrations) for contribution
attribution, compatible adaptations and API details.

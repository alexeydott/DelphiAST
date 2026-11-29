# Changelog

## 2026-11-29

### Added

- Bounded exact token/name string reuse per parsing run, with opt-out and admission
  statistics. Managed AST strings remain valid independently of the pool.
- A Windows profiling command for retained AST heap, concurrent parsing peaks,
  clone cost and string payloads, using anonymous or explicitly configured local inputs.
- Optional portable AST scope/import snapshots with declaration identity, lexical
  nesting, visibility, ordered imports and available type/ancestor edges.
- Physical source spans and name selections with half-open UTF-16 offsets and
  positions, ordered include occurrences, preserved cloning and binary 1.0.2
  serialization. Optional XML range elements retain the default XML layout.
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

- Reused builders clear comments before parsing the next source.
- Released parser range/marker scratch storage after completion or failure,
  streamed ordered source segments, removed Delphi UTF-16 identity offset maps
  and shared private immutable source spans when cloning or assigning positions.
- Repeated include basenames in different directories no longer collide with
  cached unit paths during project dependency discovery.
- Source extents use consumed syntax rather than the lookahead cursor; include
  transitions and shared declaration groups preserve their physical boundaries.
  Source readers retain mixed line endings and the absence of a final newline.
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

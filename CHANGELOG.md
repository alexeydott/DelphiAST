# Changelog

## 2026-11-30 — Conditional context and remaining-input repairs

- Add copied, validated HIGH/LOW/SIZEOF result catalogs from the actual source
  compiler; context changes invalidate cached extraction. No layouts are guessed.
- Preserve FPC Int64 arithmetic/bitwise values and Boolean short circuiting; diagnose
  overflow and division by zero. Preserve SETC Boolean types, definition state,
  UNDEF/ClearDefines boundaries and UNDEFINED guards.
- Parse typed-constant linkage, specialized expressions, interleaved routine and
  bracket directives, and MacPas contextual parameter names, ellipses and cblock types.
- Repeat 36 unresolved/partial inputs: 7 full parses, 8 interface recoveries,
  21 explicit fallbacks; 87,623 aggregate AST records, 36 isolated SQLite/FTS checks
  and 45 successful searches. Across the earlier 65 inputs: 36 full, 8 partial,
  21 fallback, 99,382 aggregate records, with no lost earlier full positives.
- Pass 212 headless checks on Delphi Win32/Win64 and Windows FPC. Required
  dependency/private layout context and invalid/foreign/legacy inputs remain
  explicit limits; detailed source data and compiler evidence stay local.
- The delphi-lookup integration refreshes content hashes with format 14; the
  profiler also accepts verified intrinsic results. This is a focused follow-up.

## 2026-11-29 — FPC source features

### Added

- Opt-in FPC modes, bounded object macros and explicit compiler include values;
  physical UTF-16 provenance survives expansion, cloning and serialization.
- Generic/specialized and bitpacked types, constref, symbolic operators, legacy
  imports, routine/ABI qualifiers, variable sections and segmented memory forms.
- Nested comments, shift expressions, enum values, assembler clobber lists and
  MacPas conditional/scalar directives.
- Per-run declaration-presence scopes with caller-resolver fallback and cleanup
  across prototype/forward/external/local scopes, failure and builder reuse.
- Anonymous focused repeat: 41 of 65 inputs yield 41,403 AST records (29 full,
  12 interface recoveries); 24 explicit fallbacks remain. All 65 isolated indexes
  and 118 searches pass, plus 201 headless checks on three compiler hosts.

### Fixed

- Preserve macro replacement case/literals without rewriting source or fabricating
  physical name selections; bound recursion and expansion size.
- Restore enclosing routine state and use unqualified compiler routine names.
- Retain implementation extraction in finalization-only Delphi units.

## 2026-11-29

### Added

- Exact opt-in compiler profiles, copied integer conditional operands and compiler
  switch snapshots; virtual context application supports specialized scoped resolvers.
- Anonymous context validation: 76 inputs, 11 complete ASTs, 53,921 consumer records;
  isolated index/FTS checks and 32 valid searches pass. All 181 headless tests pass
  per Delphi Win32/Win64 and Windows FPC build; private source details stay local.

- Anonymous context triage for 774 unresolved inputs: 14 now produce AST symbols;
  760 remain classified by dialect, required context or input validity. A full
  72,304-input repeat completes without audit process crashes/timeouts or internal
  stack/assertion diagnostics. Consumer strict-include validation distinguishes
  missing dependencies from parser defects; the core callback contract is unchanged.
- Cross-host regression checks: 175 tests per Delphi Win32/Win64 and Windows FPC
  3.3.1 build, plus 2,544 deterministic grammar/mutation cases per Delphi/FPC build.

- Anonymized validation evidence for 72,304 unique Pascal source inputs
  (approximately 1.95 GB raw bytes) across six source suffixes. Private corpus
  details remain outside version control.
- A separate anonymous 100,000-element typed-constant memory comparison:
  approximately 34% lower peak working set and 36% lower sampled private bytes,
  with comparable parse/extraction time; SQL and native LSP metrics are separate.
- Explicit native declaration and statement fragment contexts, preserving original
  source ranges without synthetic module names or shifted coordinates.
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

- Evaluate IFOPT from actual option state instead of always choosing false;
  distinguish non-Boolean options from disabled and unknown states.
- Preserve conditional constants and option stacks in lookahead; apply active
  Boolean directives and PUSH/POP without leaking changes from inactive branches.
- Allow a supplied source compiler profile without implicit Delphi version defines.

- Keep `Reference` as a type identifier unless followed by `to`; treat predefined
  `AnsiString`/`UnicodeString` aliases as ordinary identifiers where allowed.
- Parse object instance `var` sections and `reintroduce` directives.
- Preserve inline enum/subrange variant-record tag types, name selections and
  cloned subtrees instead of treating every discriminator as a named type.
- Support newer FPC comparer signatures alongside stable versions, avoid the
  complex node-stack finalizer's FPC inliner failure, and use the byte-aware
  identifier path when compiling with FPC.
- Preserve UTF-8 bytes when reading source text and binary string metadata on
  Windows FPC; avoid implicit conversion through the active ANSI codepage.

- Treat `sealed` as a contextual identifier while retaining the class modifier;
  preserve complete implementation parsing at qualified member uses.
- Represent empty typed record initializers separately from empty expressions,
  retaining strict expression checks and leaving type compatibility to the compiler.
- Parse constants, nested types and class members in old-style objects, and preserve object
  method/property AST nodes, declaration-name selections and physical ranges.
- Preserve writable predefined-string casts, namespace-qualified string types
  and empty immediate anonymous-method calls under stricter syntax validation.
- Accept the compiler-supported `export` directive on class methods, preserving
  complete declaration and implementation parsing.
- Validate identifier tokens and reject missing expression operands with syntax
  errors instead of silently consuming punctuation or failing in AST construction.
- Validate character-code prefixes, empty grouped expressions and expression arity;
  report source syntax errors and release rejected temporary expression clones.
- Preserve empty postfix invocations, including immediately invoked anonymous
  methods, while rejecting empty grouped operands; iterate postfix selector chains.
- Handle empty actual parameter lists and bare default-property directives
  explicitly when validating expression boundaries.
- Keep legal empty control-flow bodies at statement boundaries while rejecting
  missing operands, and reject missing module headers before constructing an AST.
- Release completed source markers during parsing and transfer typed constant
  subtrees to their final owner without temporarily cloning large value tables.
- Preserve forward progress in silent lookahead probes while validating identifiers
  in reporting parsers.
- Traverse scope/import graphs iteratively, preserving lexical order and scope
  context for deep expression trees without recursive stack exhaustion.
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

The memory profiler consumes selected-context define policy, switch states and
integer operands as well, and diagnoses missing required includes instead of
measuring an AST with silently omitted dependencies.

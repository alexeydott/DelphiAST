# Upstream compatibility and attribution

This fork follows [RomanYankovsky/DelphiAST](https://github.com/RomanYankovsky/DelphiAST).
The initial integration starts at upstream `38402535ad6018b981f08920836aac99b554cb86`
and covers the public pull requests and fork heads reviewed on October 18, 2026.
The additional community integrations below use the fork snapshot taken on
November 28, 2026 (UTC).

The parser and cross-compiler headless suite incorporate the relevant source from
[jimmckeeth/DelphiAST](https://github.com/jimmckeeth/DelphiAST), revision
`e89ce1f93f6c01450d2eacacfb05bc0e1c0f3b19`. This includes work by JBontes,
Wosi, Uwe Raabe and luebbe, as well as the modern directive changes by Stefan Glienke.
Unrelated demos, allocator dependencies and planning documents were not imported.

## Pull request coverage

| Upstream PR | Integration |
| --- | --- |
| [350](https://github.com/RomanYankovsky/DelphiAST/pull/350) | Decimal CompilerVersion/RTLVersion operands are supported by the integrated expression evaluator; the PR's regression snippet is included. |
| [349](https://github.com/RomanYankovsky/DelphiAST/pull/349) | Lexer warning fixes, reconciled with the existing compiler guards. |
| [348](https://github.com/RomanYankovsky/DelphiAST/pull/348) | Procedural variants are represented by procedural type and anonymous-method nodes; the PR's snippet and structural assertions are included. |
| [346](https://github.com/RomanYankovsky/DelphiAST/pull/346) | Varargs, external/unsafe directives, managed-record defines, calling conventions and conditional parentheses through the integrated grammar. |
| [343](https://github.com/RomanYankovsky/DelphiAST/pull/343), [340](https://github.com/RomanYankovsky/DelphiAST/pull/340) | Anonymous/reference calling conventions and regression snippets. |
| [342](https://github.com/RomanYankovsky/DelphiAST/pull/342), [341](https://github.com/RomanYankovsky/DelphiAST/pull/341) | Record alignment expressions, including parenthesized constants and identifiers. |
| [337](https://github.com/RomanYankovsky/DelphiAST/pull/337) | Multiline string parsing fix. |
| [318](https://github.com/RomanYankovsky/DelphiAST/pull/318) | Adjacent generic closing bracket and assignment operator. |
| [316](https://github.com/RomanYankovsky/DelphiAST/pull/316) | WinApi calling convention. |
| [315](https://github.com/RomanYankovsky/DelphiAST/pull/315) | Unit/program/library/package roots; malformed and leading-directive handling additionally repaired. |
| [313](https://github.com/RomanYankovsky/DelphiAST/pull/313) | Shared file reads and encoding diagnostics. |
| [304](https://github.com/RomanYankovsky/DelphiAST/pull/304) | General variable references in for-in loops. |
| [268](https://github.com/RomanYankovsky/DelphiAST/pull/268) | Helpers on literals. |
| [231](https://github.com/RomanYankovsky/DelphiAST/pull/231) | Broad grammar/AST fixes through the maintained fork; attribute updates, removal and source coordinates additionally repaired. |
| [215](https://github.com/RomanYankovsky/DelphiAST/pull/215) | Class storage metadata, using the corrected De-Novo implementation strategy rather than the old section-wide flag. |
| [213](https://github.com/RomanYankovsky/DelphiAST/pull/213) | Structured generic method parameters under the method name node. |
| [165](https://github.com/RomanYankovsky/DelphiAST/pull/165) | Forward declarations, including the existing semicolon regression snippets. |

The [De-Novo-Research fork](https://github.com/De-Novo-Research/DelphiAST)
contributed the corrected class-var/class-const strategy (`1da8dac`), with tests
for multiple names, multiple declarations and subsequent instance fields.

PR 319's `extdecl` calling convention is also supported and regression-tested.
Older FPC/Lazarus PRs 319 and 312 overlap with the working cross-compiler suite;
demo-specific project changes and replacement compiler-configuration machinery
are not imported wholesale. PR 185's alternative comment-attachment API is not
introduced: existing comment collection remains available. PRs 172 and 173
(global string caches and bulk allocation) and PR 325 (FastMM dependency) are
not language features and remain excluded from the core parser.

Other reviewed fork changes that only merge upstream, alter demos or package
metadata, or introduce contradictory target-platform/compiler defines are not
part of this parser integration.

## Additional community integrations

The compatible additions below retain the existing parsing entry points and
binary AST layout. Source attribution identifies the original contribution;
adaptations keep the current parser's ownership, diagnostics and cross-compiler
behavior.

| Source | Integration |
| --- | --- |
| Uwe Raabe: [strong type aliases](https://github.com/UweRaabe/DelphiAST/commit/2da2324c14aa01a85436ab351fdd4c908548d2e9) | Strong aliases carry `anType = strong` while retaining the existing `anKind = type`; ordinary aliases are unchanged. |
| Uwe Raabe: [lexer factory](https://github.com/UweRaabe/DelphiAST/commit/82d8412ee7be18c9a11d2ea85d1ecf441ccfa411) and [conditional evaluator extension](https://github.com/UweRaabe/DelphiAST/commit/727d89303f165bcd1ff7f1e0ef3c918b1bc7c43d) | `CreateLexer` and `EvaluateConditionalExpression` are protected virtual extension points. |
| Fred Schetterer: [version-aware parsing](https://github.com/fschetterer/DelphiAST/commit/6d65cd219e729aac2c71fa4af0095ceaa2447033) | Adapted as explicit target compiler/RTL values and version defines, including lookahead snapshots. Unlike the source implementation, older compiler versions and incompatible platform symbols are not enabled together, and numeric version expressions use the selected target. |
| Wosi: [dependency-only parsing](https://github.com/Wosi/DelphiAST/commit/7d43ff2fd1818a385b2c6034b80efdc9e7d62ea5) | Added `pmStopAfterImplementationUses` without replacing the Boolean `InterfaceOnly` API or the existing file-based `Run` signature. |
| Wosi: [virtual AST access](https://github.com/Wosi/DelphiAST/commit/e73e3fe8b47eeed96d380c0852ea90de02dd3d68) | Child-array access and the single-kind `FindNode` overload can be specialized. Default node storage and ownership remain unchanged. |
| De-Novo-Research: [tooling cache exclusion](https://github.com/De-Novo-Research/DelphiAST/commit/957b52ba5ec8d91a9710b2ec50e2adf5724cf329) | `.vsdcache` directories are excluded from source control. |
| Rtrevisan20: [FPC project-indexer compatibility](https://github.com/Rtrevisan20/DelphiAST/commit/28d4ddeedcffaeeefba7b268fd2fc461ac994d63) | Removed anonymous-comparer and weak-attribute dependencies from the FPC path using named portable comparers, while retaining Delphi comparison behavior and the existing pinned dependencies. Project parsing also retains its source filename. |

The [MaxLogic multiline EOF correction](https://github.com/MaxLogic/DelphiAST/commit/d07a36411262e6230516b66178c9474ecfc7a467)
addresses a boundary already protected by this fork's scanner: a newline or quote
scan reaching the terminal NUL is not followed by an unconditional increment.
The Unicode character-helper changes in stephane128 and fschetterer are also
already represented by the compiler-guarded identifier implementation.

Additional project-indexer repairs provide FPC path classification and
case-insensitive hashing without relying on its ordinal comparer's uninitialized
hash service. Explicit unit paths use the same cache keys for lookup and insertion,
and dependency discovery handles distinct program, library and package roots.

### Explicit target compiler version

`Builder.InitDefinesForCompilerVersion(37.0)` clears existing conditional symbols
and selects that Delphi compiler version. It seeds the corresponding `VERxxx`
and version-derived language flags (`CONDITIONALEXPRESSIONS`, `UNICODE` and
`MANAGED_RECORD` where applicable). Delphi 2007 is the documented exception that
defines both `VER180` and `VER185`; other older `VERxxx` symbols are not enabled.

This API deliberately does not guess platform, CPU, application type or project
symbols. Add the required symbols from the actual target configuration after
initialization, for example:

```pascal
Builder.InitDefinesForCompilerVersion(37.0);
Builder.AddDefine('MSWINDOWS');
Builder.AddDefine('WIN64');
Builder.AddDefine('CPUX64');
```

`CompilerVersion` and `RTLVersion` expressions use the selected values, including
in lookahead. `Builder.Lexer.Lexer.TargetRTLVersion` can be set separately when
the target RTL differs. The version-aware file overload is
`Run(FileName, InterfaceOnly, IncludeHandler, ACompilerVersion, OnHandleString)`;
the callback remains optional, and a zero version keeps host-compiler behavior.
The instance initializer requires a positive finite version with at most one
decimal place. Existing `Run` overloads and `InitDefinesDefinedByCompiler` retain
their host-compiler behavior.

### Dependency parsing and extension APIs

For unit dependency discovery, set
`Builder.ParseMode := pmStopAfterImplementationUses` before running the builder.
This returns interface declarations and both uses clauses without parsing
implementation declarations or bodies. The result is intentionally partial.
`pmFull` is the default, and `pmInterfaceOnly` matches the existing
`InterfaceOnly := True` behavior. Assigning `InterfaceOnly := False` selects
`pmFull`. Programs, libraries and packages retain their existing parsing behavior.

The lexer factory and conditional evaluator hooks permit specialized lexers
without replacing parser source. Custom lookahead behavior remains the
specialized parser/lexer's responsibility. AST access overrides must preserve
the default child ownership contract; they do not introduce shared ownership.

## Community changes not imported verbatim

The community comparison covered all advertised branches of 50 available public
external forks, ordered by GitHub `pushed_at` at the snapshot above. This fork was
the comparison baseline. `8OxAL/DelphiAST` was unavailable through both its Git
URL and repository-ID API lookup, so the next available fork, `Wosi/DelphiAST`,
was included instead. No unavailable source is claimed reviewed.

"Not imported verbatim" includes already-covered fixes and contributions whose
useful parts were adapted. It does not mean every remaining idea is unsuitable.

| Contribution | Current disposition and reason | Value for indexing and navigation |
| --- | --- | --- |
| LabutinPA: [end coordinates on every node](https://github.com/LabutinPA/DelphiAST/commit/6dce98682facce1bf5c701371f93ac7140027612) | Deferred. It adds base-node end fields and fills them when popping the parser stack, using the current lexer position. The new base fields shadow the existing compound-node fields, are not carried through cloning or binary serialization, and a current lexer position may already refer to the next token or a different include source. Existing compound-node ranges remain supported. | High: adapt complete physical source spans for declaration selection, exact snippets and containment queries. Define boundary and include semantics first. |
| erwin-mouthaan and gmnevton: [symbol-table prototype](https://github.com/erwin-mouthaan/DelphiAST/commit/ccf4f76d317b6200bb2a7f5560a126be2a049f74) | Deferred as an implementation. It processes XML through MSXML/COM and couples symbols to DOM nodes. Its scope, imports, value-type and ancestor links are useful concepts, but this is not a complete Delphi compiler model. | High: adapt the scope/import graph directly from AST nodes as an optional portable layer for ranking candidates and explaining ambiguity. |
| Wosi and AmesianX: [attribute string interning](https://github.com/Wosi/DelphiAST/commit/74dff48b38260301c06bd60e692f3aeddfc7b6a2), [lexer token interning](https://github.com/Wosi/DelphiAST/commit/c5cbe01d5ac0d8fe3214acc54256fb466c3680b3) and [cache lifetime management](https://github.com/Wosi/DelphiAST/commit/c37d9a34874e5a120ac1341d1ed88195a63d813d) | Deferred. These replace owned attribute/value strings with IDs into a process-wide singleton. Cache lifetime then spans lexer, builder and surviving ASTs; the ordinary reference counter and dictionaries are shared mutable state without a parallel-job isolation contract. | Conditional: profile retained strings and allocation costs, then consider bounded per-job interning that preserves managed-string ownership and independent AST lifetimes. |
| AmesianX and Wosi: [string-cache enumerator leak fix](https://github.com/AmesianX/DelphiAST/commit/ac06f7563c8eeea76b2b378ad0e12b3e9285ac73) | Not applicable to the current tree: the affected `TStringCacheDictionary<TKey>.TKeyStringEnumerator` class is absent. This fixes the alternative cache implementation, not an unpatched current enumerator. | Retain its ownership lesson if a cache-backed enumerator is introduced; it supplies no standalone fix for the present AST. |
| grahamegrieve: [compiler configuration and Lazarus packaging](https://github.com/grahamegrieve/DelphiAST/commit/f60e03c6be59595050906f44a1f2d266277e7d68) | Partially represented by the current FPC support, calling conventions and explicit target-version APIs. Its global `DelphiParserConfig` object and replacement define initialization were not imported; mutable global target state would couple independent parsing jobs. | High: adapt the configuration concept into a per-job target context supplied by the consumer's selected project, platform and IDE. Lazarus package metadata can remain an optional packaging concern. |
| fschetterer: [original target-define synthesis](https://github.com/fschetterer/DelphiAST/commit/6d65cd219e729aac2c71fa4af0095ceaa2447033) | Replaced by the compatible target-version implementation above. The original cumulative `VERxxx` symbols and contradictory CPU/platform combinations are not retained. | Already adapted in part. Complete the consumer-side target context instead of restoring incompatible symbol synthesis. |
| Wosi: [original partial-parse API](https://github.com/Wosi/DelphiAST/commit/7d43ff2fd1818a385b2c6034b80efdc9e7d62ea5) | Adapted as `ParseMode` while retaining the Boolean `InterfaceOnly` API. Its original API replacement is unnecessary. | Already available for dependency discovery. It must not be treated as a full symbol/reference parse. |
| MaxLogic, JgobleSymServe, stephane128, sglienke, UweRaabe and related branches: overlapping scanner, directive, version-expression and metadata corrections | Already covered by the maintained parser or the compatible adaptations above. A different commit ancestry is not evidence of missing behavior. | Preserve current corrections; do not replace them with older whole-file versions to obtain the same feature. |
| Rtrevisan20: [vendored dependency changes](https://github.com/Rtrevisan20/DelphiAST/commit/28d4ddeedcffaeeefba7b268fd2fc461ac994d63) | Source-level FPC project-indexer improvements were adapted; replacing pinned third-party dependencies with vendor copies was not. | No navigation feature requires the dependency-layout replacement. |
| Demo, IDE/package, generated-output and allocator-dependency changes in the reviewed histories | Not added to the portable core merely because they occur in a fork. Platform packaging may be maintained separately; an allocator dependency does not establish a parser correction or a performance benefit. | Consider packaging or memory tuning only for a concrete consumer requirement. |

### Adaptation priorities for index consumers

The following are useful follow-ups, not claims of implemented functionality:

1. **Carry one target context through each indexing job.** The explicit compiler
   and RTL values are already available. A consumer should also supply the
   selected target's defines, include/search paths and compiler-switch values,
   keeping them consistent with the selected IDE and native navigation session.
   Context must be copied into lookahead and include processing, without a
   process-wide mutable configuration. Include its fingerprint in persistent
   index/cache invalidation so a platform or configuration change cannot reuse
   symbols from another conditional branch. The parser itself does not read a
   `.dproj` or select an IDE. Compiler-switch evaluation, including `$IFOPT`, is
   still a separate missing capability; the historical config object does not
   implement it.
2. **Add complete source spans without silently changing existing ranges.** Keep
   declaration selection spans distinct from full-node spans. Use physical source
   identity and a defined half-open boundary convention, accounting for lookahead,
   comments, synthetic nodes and includes. A construct spanning multiple physical
   sources needs segments or an explicit unknown span, not a range fabricated in
   one file. Preserve the metadata through cloning and an explicitly versioned
   cache representation, and convert to the client's UTF-16 coordinates at the
   protocol boundary. Exact spans would improve snippets and selection; they
   would not resolve identifier binding or overloads.
3. **Build an optional scope/import graph over the AST.** Preserve declaration
   identity, lexical scope, interface/implementation visibility, unit imports and
   available type/ancestor links. Use that graph to narrow and rank index
   candidates at the original use site. An index result must retain its
   configuration, source provenance and approximation status; native DelphiLSP
   remains the semantic authority when available. Do not enable semantic rename
   or claim complete reference resolution from this graph alone.
4. **Evaluate memory optimizations after profiling the large-project workload.**
   Separate retained AST memory from peak concurrent parsing allocations. A
   bounded pool owned by a job or immutable snapshot is a safer adaptation than
   the historical global string-ID singleton. Keep AST ownership, concurrent
   parsing and cache serialization independent of pool destruction.

These follow-ups require consumer changes as well as parser APIs. For example,
delphi-lookup currently estimates some non-compound content boundaries and emits
line-based indexed symbol locations; adding end fields to DelphiAST alone would
not produce precise LSP ranges. Its index extraction also still has host-compiler
define initialization and a Win32 fallback, so selecting a version in the parser
API alone does not configure the full indexing pipeline.

## Validation and API notes

Run `Test/Run-Tests.ps1` for native RAD Studio 12/13 Win32/Win64 tests and
deterministic grammar/mutation fuzzing. Build products and fuzz failures go to
`%LOCALAPPDATA%\DelphiAST-actualization`, outside the checkout. Every fuzz input
runs in a separate process with a timeout; syntax errors are expected rejection,
while access violations, unexpected exceptions and hangs fail the run.

FPC/Linux runs the shared suite and fuzz target in GitHub Actions. This tests
syntax trees rather than pretending that every parsed syntax feature can be
compiled by every host compiler.

Method and constant names may be represented by `ntName` child nodes. Generic
method parameters are retained structurally. Consumers should inspect those
nodes rather than relying exclusively on the parent's `anName` attribute.
`LineSeq` is initialized and binary serialization revision 1.0.1 preserves it.

### Node lookup API

`FindNode([ntAbsolute, ntValue, ntExpression, ntIdentifier])` follows an ordered child path. To find the first direct child whose type belongs to a set, use `FindNodeOfTypes([ntValue, ntAbsolute])`. The set overload was renamed because Delphi cannot unambiguously resolve array literals against both overloads. `FindNode(TSyntaxNodeType)` is unchanged.

## Review follow-up: compatibility and API

### Syntax tree consumers

`TSyntaxNode.HasAttributes` is restored. An empty lookup path returns `nil`;
`ntUnknown` remains a wildcard at intermediate path positions. The
`FindNodeOfTypes` API introduced in master is retained.

Class storage metadata is confined to its declaration section and does not
propagate into nested record fields. Section boundaries follow the
[Delphi field declaration rules](https://docwiki.embarcadero.com/RADStudio/Sydney/en/Fields_%28Delphi%29).
Operator keywords are recognized independently of letter case. Compiler
directive nodes retain source text and operand case while normalizing the
directive name in `anType`.

### Binary caches

`TBinarySerializer.Read` now rejects version **1.0.0** with `False`. That version
was written with incompatible `TSyntaxNodeType` ordinal orderings, and the
header cannot identify which ordering to use. Rebuild affected caches from
their source files. The **1.0.1** layout is retained for reading and writing;
`FileName` is still not serialized. An unsuccessful read leaves the caller's
`Root` unchanged. The reader validates numeric encodings, counts and string
references, and grows string buffers as data arrives. String-reference IDs use
the same UTF-16 length convention in Delphi and FPC; FPC string values are UTF-8.

### Conditional compilation

`DECLARED(Identifier)` needs declaration visibility for the current scope,
as specified by the [Delphi IF directive](https://docwiki.embarcadero.com/RADStudio/Alexandria/en/IF_directive_%28Delphi%29).
Supply it before `Builder.Run` through
`Builder.Lexer.Lexer.OnResolveDeclaration`; the intermediate `TPasLexer`
wrapper exposes the underlying lexer through its own `Lexer` property. The
event type in `SimpleParser.Lexer` is:

```pascal
TResolveDeclarationEvent = function(Sender: TmwBasePasLex;
  const Identifier: string; out ADeclared: Boolean): Boolean of object;
```

Return `True` when the answer is known and set `ADeclared` to `True` for a
visible declaration or `False` for a known absence. Return `False` when the
caller cannot resolve the identifier. A missing resolver or an unresolved
declaration in a condition that must be evaluated raises
`EConditionalExpressionError`; `Builder.Run` exposes it as
`ESyntaxTreeException`. Unsupported active expressions also fail explicitly.
There is no built-in declaration symbol table, and conditional defines do not
substitute for declarations.

The existing **`$IFOPT` limitation remains**: compiler-switch values are not
evaluated. With conditional processing enabled, its branch is treated as
false; the low-level parser reports `meNotSupported`.

### Regression coverage

The shared Delphi/FPC review units cover
[AST APIs and metadata](Test/UnitTests/DelphiAST.AST.Review.Tests.pas),
[binary fixtures and malformed streams](Test/UnitTests/DelphiAST.Binary.Review.Tests.pas),
[conditional evaluation, scope resolution and lexer reuse](Test/UnitTests/DelphiAST.Conditional.Review.Tests.pas),
and [assembly boundaries, anonymous method types and record variants](Test/UnitTests/DelphiAST.Grammar.Review.Tests.pas).
These complement the existing snippet suite and deterministic fuzz target.
Owned stream-conversion buffers are released on syntax and I/O errors; the
caller retains ownership of the input stream and can reuse the parser.
Use the respective Delphi and FPC test runners to validate a build.

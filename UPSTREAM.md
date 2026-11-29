# Upstream compatibility and attribution

## Integrated local language/context extensions

The implemented conditional-result catalog supplies verified HIGH/LOW/SIZEOF
values through copied job contexts and lookahead. Checked Int64/bitwise
conditionals, typed SETC bindings, UNDEFINED guards and inactive-operand handling
repair source preprocessing. Typed-constant linkage, specialized expressions,
mixed routine/bracket qualifiers and MacPas ellipses/cblock/contextual parameter
names extend the grammar while preserving existing AST kinds and source ranges.
The memory profiler also consumes optional verified intrinsic results.

The implemented [FPC source features](LANGUAGE-FEATURES.md) are local adaptations:
virtual-buffer object macros, explicit include values, source modes, generic and
low-level declarations, symbolic operators and MacPas conditionals. Existing AST
kinds and physical range serialization are reused. Generated names have no
invented source selection; affected ranges are partial. Per-run declaration
presence scopes supplement the caller resolver with explicit cleanup and unknown
name diagnostics. Finalization-only units are repaired in the default grammar.
These integrations do not imply complete FPC compiler semantics or discovery of
unavailable generated dependencies.


This fork follows [RomanYankovsky/DelphiAST](https://github.com/RomanYankovsky/DelphiAST).
The initial integration starts at upstream `38402535ad6018b981f08920836aac99b554cb86`
and covers the public pull requests and fork heads reviewed on October 18, 2026.
The additional community integrations below use the fork snapshot taken on
November 28, 2026 (UTC).

The parser and cross-compiler headless suite incorporate the relevant source from
[jimmckeeth/DelphiAST](https://github.com/jimmckeeth/DelphiAST), revision
`e89ce1f93f6c01450d2eacacfb05bc0e1c0f3b19`. This includes work by JBontes,
Wosi, Uwe Raabe and luebbe, as well as the modern directive changes by Stefan Glienke.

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
## Additional community integrations

The compatible additions below retain the existing parsing entry points and
node-type ordinals. Binary source metadata uses the versioned format described below. Source attribution identifies the original contribution;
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
| grahamegrieve: [target configuration concept](https://github.com/grahamegrieve/DelphiAST/commit/f60e03c6be59595050906f44a1f2d266277e7d68) | Adapted as an immutable `TPasParserContext` owned by the caller and shared read-only within one indexing job. It supplies explicit compiler/RTL values, conditional symbols and include/search paths without global mutable target state. |
| LabutinPA: [node end coordinates](https://github.com/LabutinPA/DelphiAST/commit/6dce98682facce1bf5c701371f93ac7140027612) | Adapted as independent physical `SourceSpans` and name selections. Consumed-token boundaries, ordered include segments, UTF-16 positions, cloning and versioned serialization preserve complete ranges without shadowing legacy compound-node fields or using the next-token cursor as a declaration end. |
| erwin-mouthaan / gmnevton: [symbol-table prototype](https://github.com/erwin-mouthaan/DelphiAST/commit/ccf4f76d317b6200bb2a7f5560a126be2a049f74) | Adapted the scope/import, value-type and ancestor-link concepts as optional `DelphiAST.Scopes.TScopeGraph`, built directly from AST nodes. Snapshot-local declaration IDs preserve overloads and include occurrences; lexical scopes, sections, visibility and ordered imports are portable and independently owned. See [SCOPE-GRAPH.md](SCOPE-GRAPH.md) for the API and semantic boundary. |
| Wosi / AmesianX: [attribute string reuse](https://github.com/Wosi/DelphiAST/commit/74dff48b38260301c06bd60e692f3aeddfc7b6a2), [token reuse](https://github.com/Wosi/DelphiAST/commit/c5cbe01d5ac0d8fe3214acc54256fb466c3680b3) and [cache lifetime](https://github.com/Wosi/DelphiAST/commit/c37d9a34874e5a120ac1341d1ed88195a63d813d) | Adapted as bounded exact token/name reuse owned by a single parsing run. ASTs keep ordinary managed strings and survive pool destruction; no global singleton or string IDs are required. Streaming source-range accumulation, released scratch storage, UTF-16 identity-map removal and immutable internal span sharing address temporary/retained allocations. See [MEMORY.md](MEMORY.md) for ownership, limits and the profiling interface. |

Additional project-indexer repairs provide FPC path classification and
case-insensitive hashing without relying on its ordinal comparer's uninitialized
hash service. Explicit unit paths use the same cache keys for lookup and insertion,
and dependency discovery handles distinct program, library and package roots.
Include lookups keep their parent-source cache identity and do not populate the
unit-path cache, including repeated include basenames in different directories.
Explicit unit paths normalize separators before caching so parent-relative include
resolution is consistent across supported hosts.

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

### Per-job parser context

`DelphiAST.Context.TPasParserContext` copies its input arrays and returns copies
from its `Defines`, `IncludePaths` and `SearchPaths` properties. `ApplyTo(Builder)`
replaces the builder's previous conditional context with the selected compiler,
RTL and symbols. The caller owns the context and keeps it alive while workers
use it; each worker still owns a separate builder.

`TProjectIndexer.Context` applies the same context to every parsed project unit
and include lookup. With a context selected, its paths and symbols take
precedence over legacy `SearchPath`, `Defines` and host-compiler initialization.
Without a context, existing entry points retain their previous behavior.

The lexer factory and conditional evaluator hooks permit specialized lexers
without replacing parser source. Custom lookahead behavior remains the
specialized parser/lexer's responsibility. AST access overrides must preserve
the default child ownership contract; they do not introduce shared ownership.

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
their source files.
Binary format **1.0.2** preserves filenames, full source segments, range kinds and
name selections. The reader retains **1.0.1** compatibility with unknown new
ranges; see [SOURCE-RANGES.md](SOURCE-RANGES.md). An unsuccessful read leaves the caller's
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

`SIZEOF` accepts built-in scalar types, `Pointer`, `NativeInt` and `NativeUInt`,
including `System.` qualification. Platform-dependent sizes come from the
selected CPU/OS defines, not the parser executable. This covers Windows,
POSIX integer sizes and the documented target-specific `Extended` sizes.
Unknown types and unresolved target layouts remain explicit diagnostics.
See the [type layout](https://docwiki.embarcadero.com/RADStudio/Athens/en/Internal_Data_Formats_%28Delphi%29)
and [Extended](https://docwiki.embarcadero.com/Libraries/Athens/en/System.Extended) contracts.

Include expansion limits the active nesting stack to 64 includes. Guarded
re-entry and subsequent independent inclusions remain supported. With conditional
processing disabled, recursive active includes are rejected explicitly; include
guards cannot terminate recursion in that mode.

### Iterative directive scanning

Directive callbacks and include boundaries drain token-advance requests in the
outer lexer loop. Long adjacent runs of link, resource and conditional directives
therefore do not grow the call stack with the number of directives. Active-branch
filtering, directive AST nodes and subsequent implementation declarations are
preserved. Requests made inside a directive callback take effect when that
callback returns; callbacks should not inspect the next token before returning.
This is a local correction to the integrated directive handling.

### Comparer ownership in repeated runs

Source-span merging and project unit/include sorting retain their comparers in
local interface variables. Short or empty list sorts may return without retaining
a temporary comparer passed as a const interface argument. Explicit local
ownership releases that object on every exit and prevents accumulation during
repeated parsing. Comparers are per call; no global cache is introduced.

Same-sequence span ordering has explicit source/offset tie breakers, so merging
does not depend on sort stability when multiple ranges occupy one source line.

### Predefined string aliases

Type declarations accept local aliases named `AnsiString`, `ShortString`,
`WideString` and `UnicodeString`, including routine-local type sections. These
predefined names are identifiers that can be shadowed; the `string` keyword
remains reserved. This corrects the integrated lexer's string-token treatment
at declaration names without changing built-in string type parsing.

### Strict native fragments and expression boundaries

Local adaptations of the integrated declaration and statement entry points add
`TPasFragmentKind`: `pfNone` (the existing complete-module default),
`pfInterfaceDeclarations`, `pfImplementationDeclarations` and `pfStatements`.
Explicit fragments use an `ntUnknown` root without fabricating a module, consume
the complete selected fragment and preserve original UTF-16 ranges, include
segments, clone ownership and serialization. Fragment modes require full parsing.

Identifier parsing now validates the token before advancing. Required expression
operands report `InvalidExpression` instead of allowing an empty factor to reach
AST expression construction. Empty actual argument lists and bare default-property
directives retain their valid grammar. These are local corrections to the
integrated parser, rather than imported changes attributed to another fork.

Legal empty statements before enclosing block, branch and exception boundaries
remain distinct from missing expressions. Default module parsing checks its header
before building declarations, avoiding complete trees that would otherwise be
discarded and rebuilt when recovering large standalone declaration fragments.

Completed node frames release their source-marker entries immediately. Temporary
section lookup suspends and restores a frame without replacing its original
marker. The final owner of a typed constant receives its type/value subtrees by
ownership transfer; multiple-name extension points still clone earlier owners.
Silent lookahead probes retain forward progress on mismatched name tokens while
reporting parsers validate identifiers. The complete AST and existing wire layout
are preserved, with no global cache or shared mutable parser state.

Scope/import graph traversal uses an explicit stack of node, scope, section and
visibility frames. Reverse scheduling preserves the existing lexical traversal
order and declaration/import identities while handling deep expression chains.

The integrated class-method directive set includes `export`, using the existing
procedural-directive parser. This local grammar correction preserves full method
declarations and implementation parsing for compiler-supported exported methods.

Character-code literals require digits after `#` or `#$`; unsupported prefixes
remain explicit syntax diagnostics. Empty grouped expressions are rejected while
empty call argument lists remain valid. Expression arity is checked before
adopting cloned operands, and rejected expression clones are released instead of
reaching a stack assertion or leaking temporary trees.

Postfix calls, indexing and dereferencing are processed as selectors. Empty
invocation argument lists, including immediate anonymous-method calls, remain
valid without accepting an empty grouped operand.

Writable casts consume predefined string-type tokens through their existing
type grammar, including namespace-qualified casts. Declaration-name validation
remains strict; string type tokens are not accepted as arbitrary declared names.

Old-style object member parsing reuses the integrated constant/type/class-member declaration
grammar with object visibility boundaries. Object methods and properties now
receive distinct AST nodes; method kinds, declaration names, name selections and
physical ranges survive extraction and graph construction. These are local
repairs of the object entry points, confirmed against the selected compiler.

The lexer reports `sealed` as an identifier with an extended token kind, matching
other contextual modifiers. Class-modifier parsing still recognizes it; normal
identifiers, selectors and member declarations remain valid. The directive entry
point also accepts the former token kind for custom lexer compatibility.
Typed empty record initializers use `ntRecordConstant` without an operand tree.
Empty untyped/grouped expressions still fail, and declared-type compatibility
remains a compiler-semantic concern. These local repairs preserve full body
coverage under the stricter identifier/expression checks.

### Contextual types, ordinal tags and FPC-host portability

Local repairs keep `Reference` as an ordinary type name except before `to`,
and predefined `AnsiString`/`UnicodeString` aliases as identifiers with their
extended type-token metadata. Object instance `var` sections and `reintroduce`
directives use existing field/method AST handling. Inline enum/subrange variant
record tags retain the real type subtree and discriminator-name selection;
ordinary named-tag metadata remains compatible.

FPC-host adaptations select stable/new comparer signatures, use the existing
byte-aware identifier path, and avoid inlining complex node-stack finalization
that triggers a compiler internal error. Source reads and binary metadata reads
retain UTF-8 bytes on Windows without an implicit ANSI-codepage conversion.
These changes preserve the library's Delphi parsing contract and do not install
a source-compiler replacement-macro or dialect emulation layer.

### Explicit profiles and conditional switches

Local context extensions retain the original constructor defaults while accepting
optional exact-defines mode, compiler switch snapshots and integer conditional
operands. Arrays are copied at ownership boundaries; each builder owns its mutable
conditional state, and lookahead clones it without mutating the main lexer.
Integer operands are validated and cannot shadow built-ins. They do not expand
replacement macros, include substitutions or arbitrary type layouts.

IFOPT now evaluates the known option state. Snapshots encode `R+`, `R-`, or `A?`
when neither sign is true. Unknown states diagnose missing context. Legacy
standalone initialization uses compile-time host option probes; consumers with a
selected compiler replace them with its measured states. Source Boolean directives,
known ON/OFF aliases and PUSH/POP operate only in active branches and survive
include/lookahead traversal. Non-Boolean options remain distinct from false.

`TPasParserContext.ApplyTo` is virtual so consumers can install a declaration
resolver using the existing lexer callback. Contexts remain caller-owned and must
outlive their builders. Exact profiles remove implicit version defines; parsing
still targets the supported Delphi grammar and does not infer missing compiler
semantics or manufacture declarations.

The memory profiler consumes selected-context define policy, switch states and
integer operands as well, and diagnoses missing required includes instead of
measuring an AST with silently omitted dependencies.

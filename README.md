[![](https://tokei.rs/b1/github/RomanYankovsky/DelphiAST?category=lines)](https://github.com/RomanYankovsky/DelphiAST) [![](https://tokei.rs/b1/github/RomanYankovsky/DelphiAST?category=code)](https://github.com/RomanYankovsky/DelphiAST) [![](https://tokei.rs/b1/github/RomanYankovsky/DelphiAST?category=files)](https://github.com/RomanYankovsky/DelphiAST)

### Abstract Syntax Tree Builder for Delphi

Physical source ranges use UTF-16 coordinates and ordered include-file segments,
with distinct declaration-name selections. Cloning and binary format 1.0.2
preserve this metadata; older 1.0.1 caches remain readable with unknown ranges.
See [source ranges](SOURCE-RANGES.md) for boundaries, snapshot ownership and XML output.

Optional [AST scope/import graphs](SCOPE-GRAPH.md) preserve declaration identity, lexical scopes,
sections, visibility and available type/ancestor edges. Snapshots are portable and
independent of the parser and AST lifetime.


[Parser memory ownership and profiling](MEMORY.md) cover bounded per-run string reuse,
released range-tracking scratch data and independent AST/clone lifetimes.

This maintained fork integrates current upstream syntax fixes and selected
community contributions. See [upstream compatibility and attribution](UPSTREAM.md)
for supported changes and API notes.

Explicit `FragmentKind` modes parse interface declarations, implementation
declarations or statements without adding a synthetic module. Fragments retain
physical UTF-16 ranges and include provenance; the default parser still requires
a complete module. Identifier and expression validation rejects missing operands
with syntax diagnostics instead of internal AST stack errors.

Source markers are retained only for active parser frames. Typed constant
subtrees transfer to their final owner without a temporary deep copy, reducing
transient memory while preserving the full AST, cloning and serialization.
Scope/import graph traversal uses an explicit work stack, preserving lexical
order and context without exhausting the call stack on long expression chains.
Class method declarations accept the compiler-supported `export` directive,
retaining both declaration and implementation extraction.
Strict identifier checks preserve writable casts through predefined string types,
including namespace-qualified types, and empty anonymous-method invocations.
Old-style `object` types support nested constants/types and class members. Their
methods and properties retain distinct AST nodes, name selections and source ranges for
indexing and scope/import graphs.

`Reference` remains an ordinary type name unless followed by `to`.
Predefined `AnsiString`/`UnicodeString` aliases can be used as ordinary identifiers.
Objects accept instance `var` sections and `reintroduce`; inline ordinal
variant-record tags retain their type subtree and discriminator-name selection.

FPC-host builds handle both stable and newer comparer signatures and preserve
UTF-8 source/binary metadata on Windows without ANSI-codepage conversion.
Complex source-frame finalization avoids an FPC inliner compiler failure.
These portability repairs do not imply support for every FPC syntax extension,
replacement macro, language mode or source compiler context.

Opt-in [FPC source features](LANGUAGE-FEATURES.md) add bounded object-like macros,
explicit compiler include values, mode-aware lexical rules, generic and low-level
declarations, symbolic operators and MacPas conditionals. Generated names retain
explicit physical-range limitations. Optional per-run declaration-presence scopes
help conditionals without inventing unknown external declarations.

The **2026-11-30** follow-up adds verified HIGH/LOW/SIZEOF result catalogs, checked
integer conditional arithmetic, typed SETC state and short-circuit repairs.
Typed-constant linkage, specialized expressions, mixed routine directives and
MacPas binding syntax now retain full extraction.
Of **36** previously unresolved/partial inputs, **7** now parse fully, **8** retain
interface recovery and **21** retain explicit full-text fallback. Their isolated
indexes contain **87,623** AST records and pass SQLite/FTS checks and **45** searches.
Across the earlier 65-input set, **36** parse fully, **8** partially and **21** retain
fallback (**99,382** aggregate consumer records). Earlier full positives are
preserved. The remaining limits require unavailable dependency/private RTL layout
context or involve invalid, foreign or legacy input. All **212** headless checks
pass on Delphi Win32/Win64 and Windows FPC. This is a focused follow-up, not a new
full-corpus parse or performance measurement; source details remain private.

A focused **2026-11-29** repeat of **65** unresolved inputs extracts **41,403**
records from **41** inputs: **29** full parses and **12** interface recoveries;
**24** retain explicit fallback. All **65** isolated SQLite/FTS checks and **118**
identifier searches pass. All **201** headless checks pass under Delphi Win32,
Delphi Win64 and Windows FPC. Earlier 11 positive context cases retain their
53,921 records; the default 774-input check loses no AST positives. This is a
focused repeat, not a new full-corpus or performance measurement. Details stay local.

Immutable parser contexts can opt out of automatic Delphi version defines and
supply copied compiler-switch states and verified integer conditional operands.
`$IFOPT` distinguishes on/off, a known non-Boolean option (both signs false), and
unknown context. Boolean directives and PUSH/POP update active state; include
processing and lookahead preserve it. Unknown states remain diagnostic.
`ApplyTo` is virtual for consumers that install a scoped declaration resolver.
See [the context contract](UPSTREAM.md#explicit-profiles-and-conditional-switches).

Conditional `SizeOf` expressions use selected-target built-in type sizes.
Unsupported layouts remain diagnostic, and include nesting is bounded even
when conditional processing is disabled. See the conditional-compilation
contract in [UPSTREAM.md](UPSTREAM.md#conditional-compilation).

The parser can select a target Delphi compiler version independently of its host
compiler, retain strong-type alias metadata, and stop after a unit's implementation
uses clause for dependency discovery. Lexer creation, conditional evaluation and
AST child access provide extension points for specialized consumers. Existing
Boolean `InterfaceOnly` calls and the default full-parser behavior are preserved.

Clone with `git clone --recurse-submodules https://github.com/alexeydott/DelphiAST.git`.
On Windows, run `Test/Run-Tests.ps1` to build and test with RAD Studio 12 and 13
on Win32 and Win64, including deterministic grammar and mutation fuzzing.
The shared FPC/Linux suite also runs in [GitHub Actions](https://github.com/alexeydott/DelphiAST/actions).
With DelphiAST you can take real Delphi code and get an abstract syntax tree. One unit at time and without a symbol table though. 

FreePascal and Lazarus can compile the library. Parsing targets Delphi grammar;
other Pascal dialects require explicit grammar support and a matching context.

`sealed` is an identifier outside its class-modifier position, preserving member
access, variable names and declaration parsing. Empty typed record initializers
`()` have a record-constant node; empty grouped expressions remain invalid.
Declared-type compatibility is a compiler-semantic check.

#### Memory improvements

- Short token/name strings are reused in a bounded, builder-owned pool reset for
  each parse, with no process-wide string cache or shared mutable pool between jobs.
- Source-range scratch buffers, document maps and node markers are released after
  finalization, including failure paths. Delphi UTF-16 offsets avoid identity
  maps, and line indexes grow with the actual line count.
- Clones can share private immutable span storage while public getters and
  setters preserve independent ownership. Returned trees and clones remain valid
  after the builder and pool are freed.
- Source-span, unit and include sorting use explicitly owned local comparers.
  Empty and singleton sorts release their temporary objects, preventing retained
  allocations from accumulating across repeated parses.

#### Validation scale and memory evidence (anonymized)

The expanded **2026-11-29** parser/extraction audit covers **72,304 unique inputs**
and **1,948,960,099 raw bytes (approximately 1.95 GB)** across `.pas`, `.inc`,
`.dpr`, `.dpk`, `.lpr` and `.pp`. Hidden entries, backups, confirmed generated
copies and exact SHA-256 duplicates are excluded; distinct library-version and
platform sources are retained. Handwritten implementation/binding units are not
discarded solely because of their filenames. Includes reached during parsing
can add work beyond these raw selected-input bytes.
The selected count includes **35,156 `.pas` files** after deduplication.

This is a mixed-language and mixed-context stress corpus, including incomplete
fragments, unsupported dialects, templates and invalid fixtures. Full parser and
consumer extraction passes complete without process crashes, audit timeouts or
internal stack/assertion diagnostics. Missing indexable symbols are classified
separately from failed parsing; this does not establish compiler compatibility
for every input or dialect. Input hashes remain unchanged.

A focused review of **774** previously unresolved inputs recovered AST symbols
from **14** inputs (**13** complete parses and **1** consumer interface recovery).
The other **760** are classified by dialect, missing context, negative fixtures
and incomplete/foreign input. A repeated consumer audit yields symbols for
**52,025** of the **72,304** selected inputs. Compared with the earlier permissive
include policy, **15** inputs gain extraction and **4,315** lose extraction because
the consumer now diagnoses unavailable required includes instead of silently
skipping them. The core custom include-handler callback contract is unchanged.
These counts include partial recovery and are not compiler compatibility claims.

The anonymous headless suite passes **175** checks under Delphi Win32, Delphi
Win64 and FPC 3.3.1 on Windows. A deterministic grammar/mutation run checks
**2,544** cases with each of the Delphi and FPC host builds, without unexpected
failures. Original corpus hashes remain unchanged; detailed evidence stays local.

A subsequent context-focused check configured **76** inputs individually.
**11** produced complete ASTs containing **53,921** extracted consumer records;
**65** retain explicit fallback for unavailable dependencies, source compiler
preprocessing, unsupported dialects or invalid input. All 76 isolated indexes
match AST counts and pass SQLite/FTS integrity; 32 valid identifier lookups pass.
These are consumer extraction results under explicit profiles, not complete
compatibility with another compiler's language or preprocessor. The current
headless suite passes **181** tests per Delphi Win32/Win64 and FPC Windows build.

In an independent anonymous **100,000-element typed-constant** example, peak
working set fell from approximately **135 MB to 89 MB (34%)**, and sampled
private bytes from **128 MB to 83 MB (36%)** after releasing completed markers
and avoiding a temporary typed-constant subtree copy. These are fresh-process
parser/extraction measurements, alternating builds with one warm-up per build
and medians of three measured runs; memory is sampled every 10 ms. Run times
remained comparable. They do not describe native DelphiLSP memory or SQL writes.

In a separate anonymous expression-parsing fixture repeated **1,000 times**,
retained live-heap growth after disposing builders and trees fell from
**320,000 bytes to zero additional bytes after warm-up**. Live trees and allocator
reservations still require working memory. See [memory profiling](MEMORY.md) for
the allocation metrics and reproducible profiling tools.

The associated indexer's [staged end-to-end measurements](https://github.com/alexeydott/delphi-lookup#performance-and-validation-scale-anonymized)
also include buffering, database writes, cache state and background-load effects.
Native DelphiLSP has a separate compiler model and memory budget. Corpus paths,
identifiers, configurations and detailed reports remain private and excluded from
version control.

#### Sample input
```delphi
unit Unit1;

interface

uses
  Unit2;

function Sum(A, B: Integer): Integer;

implementation

function Sum(A, B: Integer): Integer;
begin
  Result := A + B;
end;

end.
```

#### Sample outcome
```xml
<UNIT line="1" col="1" name="Unit1">
  <INTERFACE begin_line="3" begin_col="1" end_line="10" end_col="1">
    <USES begin_line="5" begin_col="1" end_line="8" end_col="1">
      <UNIT line="6" col="3" name="Unit2"/>
    </USES>
    <METHOD begin_line="8" begin_col="1" end_line="10" end_col="1" kind="function" name="Sum">
      <PARAMETERS line="8" col="13">
        <PARAMETER line="8" col="14">
          <NAME line="8" col="14" value="A"/>
          <TYPE line="8" col="20" name="Integer"/>
        </PARAMETER>
        <PARAMETER line="8" col="17">
          <NAME line="8" col="17" value="B"/>
          <TYPE line="8" col="20" name="Integer"/>
        </PARAMETER>
      </PARAMETERS>
      <RETURNTYPE line="8" col="30">
        <TYPE line="8" col="30" name="Integer"/>
      </RETURNTYPE>
    </METHOD>
  </INTERFACE>
  <IMPLEMENTATION begin_line="10" begin_col="1" end_line="17" end_col="1">
    <METHOD begin_line="12" begin_col="1" end_line="17" end_col="1" kind="function" name="Sum">
      <PARAMETERS line="12" col="13">
        <PARAMETER line="12" col="14">
          <NAME line="12" col="14" value="A"/>
          <TYPE line="12" col="20" name="Integer"/>
        </PARAMETER>
        <PARAMETER line="12" col="17">
          <NAME line="12" col="17" value="B"/>
          <TYPE line="12" col="20" name="Integer"/>
        </PARAMETER>
      </PARAMETERS>
      <RETURNTYPE line="12" col="30">
        <TYPE line="12" col="30" name="Integer"/>
      </RETURNTYPE>
      <STATEMENTS begin_line="13" begin_col="1" end_line="15" end_col="4">
        <ASSIGN line="14" col="3">
          <LHS line="14" col="3">
            <IDENTIFIER line="14" col="3" name="Result"/>
          </LHS>
          <RHS line="14" col="13">
            <EXPRESSION line="14" col="13">
              <ADD line="14" col="15">
                <IDENTIFIER line="14" col="13" name="A"/>
                <IDENTIFIER line="14" col="17" name="B"/>
              </ADD>
            </EXPRESSION>
          </RHS>
        </ASSIGN>
      </STATEMENTS>
    </METHOD>
  </IMPLEMENTATION>
</UNIT>
```

#### Directive scanning

Consecutive compiler directives use an iterative scan, including conditional
branches and include boundaries. Directive callbacks can request advancement;
the outer scan performs that advancement after the callback returns. This keeps
large generated declaration units from exhausting the stack on directive runs.

#### Copyright
Copyright (c) 2014-2020 Roman Yankovsky (roman@yankovsky.me) et al

DelphiAST is released under the Mozilla Public License, v. 2.0

See LICENSE for details.

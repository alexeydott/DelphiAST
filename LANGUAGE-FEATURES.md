# Opt-in FPC source features

The default grammar remains Delphi. Set lexer `FPCSyntax`, or the optional
`AFPCSyntax=True` argument of `TPasParserContext`, to enable these extensions.
`ASourceMode` accepts `fpc`, `objfpc`, `delphi`, `delphiunicode`, `tp`, `iso`,
`extendedpascal` or `macpas`; active `$MODE` directives update supported lexical
rules. This is not a complete emulator of each mode's grammar restrictions or ABI.
Use exact target defines, switches and include paths in the same per-job context.

## Macros and provenance

Object-like `$DEFINE NAME:=replacement`, `$MACRO ON/OFF` and `$UNDEF` preserve
replacement case, string literals, active branches and directive order. Includes
and lookahead copy macro state independently. Function-like definitions remain
diagnostic. Virtual expansion buffers never rewrite physical input text.

Generated names have no exact physical declaration-name selection. Physical tokens
retain their UTF-16 coordinates and include identity; affected trees have partial
physical ranges. Cloning and binary serialization preserve this distinction.
Expansion bounds are 64 active source/expansion frames, 1 Mi UTF-16 code units per
replacement and 8 Mi code units expanded per run; recursion is diagnosed.

`%FILE%`, `%LINE%` and `%CURRENTROUTINE%` use physical source and the active
unqualified routine name. Other include substitutions require explicit
`AIncludeValues`, e.g. `['FPCVERSION=3.3.1']`, quoted as Pascal strings. Source-derived
values cannot be overridden. The parser never guesses environment or clock values.
Numeric conditional operands remain separate; macros do not implement a general
compiler-expression or type-layout evaluator.

## Verified conditional results

The optional final `AConditionalIntrinsics` context argument, or lexer
`SetConditionalIntrinsics`, accepts copied entries such as
`['HIGH(TExternal)=31', 'LOW(UnitScope.TExternal)=0', 'SIZEOF(TExternal)=8']`.
Only HIGH/LOW/SIZEOF of an identifier or qualified identifier are accepted, with
signed 64-bit results and nonnegative SIZEOF values. Duplicate/malformed entries,
unsupported operations and out-of-range values are rejected. Missing results are
diagnostic when evaluated; short-circuited operands do not request semantic facts.

Use results verified by the actual source compiler with matching target, defines,
packing and type declarations. Facts must remain valid throughout that input;
this catalog does not implement local type binding, shadowing or arbitrary layout
inference. Known built-in SIZEOF names retain the selected-target model. Keep
compiler evidence and actual profiles private. The Windows memory profiler's
schema 1 loader also consumes this optional catalog.

FPC integer conditionals support checked Int64 addition, subtraction,
multiplication, DIV/MOD, bitwise NOT/AND/OR/XOR and bounded nonnegative shifts.
Overflow, division by zero and unsupported negative shifts diagnose explicitly.
The FPC preprocessor treats 0/1 as Boolean operands in logical operations:
`NOT 1` is false, and a short-circuited operand is not evaluated. Other integer
operands retain bitwise semantics; final conditions require Boolean or 0/1 values.
SETC preserves Boolean versus integer values, participates in
DEFINED/IFDEF, and removes source bindings on UNDEF/ClearDefines. Injected numeric
context facts remain separate from these source-defined bindings.

## Syntax

Opt-in grammar covers constref, generic declarations/specialize references,
bitpacked types, symbolic global/class operators (including `**`), named operator
results, legacy bracket imports, routine/ABI qualifiers, parameter locations,
variable linkage/sections and segmented memory forms. Far/near/huge pointer
qualifiers do not imply known target layouts. Existing AST kinds are retained.

Nested comments follow mode defaults and `$NESTEDCOMMENTS`. Adjacent shift operators
preserve nested generic closings. Enum `:=` values, assembler clobber lists and
unit properties are supported; legality, types and target availability remain
compiler checks. MacPas adds IFC/ELIFC/ELSEC/ENDC and SETC integer literals, scalar
copies and Boolean expressions. Unsupported expressions stay diagnostic.
MacPas also accepts UNDEFINED guards, ordinary `property`/`Class`/`out` parameter
names, terminal `...` parameters and `cblock` reference-to-procedure qualifiers.
Ellipses preserve three physical dots even immediately before a closing parenthesis.
Typed constants retain linkage modifiers, `specialize` works in expression/cast
positions, and routine qualifier groups can be interleaved with bracket directives.
Finalization-only units are also repaired in the default Delphi grammar.

## Declaration-presence context

The optional `ATrackDeclarations=True` context argument, or
`Builder.TrackDeclarations`, tracks encountered type/constant/variable/field/
parameter and unqualified routine names within a run. Local/parameter scopes end
before processing enclosing directives; prototypes, forward/external declarations
and builder failure/reuse paths are isolated. This can supersede an explicitly
measured initial negative declaration fact after a local declaration appears.

Unknown names still delegate to `OnResolveDeclaration`; absence is never inferred
from an incomplete parse. Caller-owned resolvers must outlive the run. This is a
presence aid, not a compiler symbol table: imported/inherited members, qualified
resolution, overloads and HIGH of user-defined types require compiler semantics
or a specialized resolver.

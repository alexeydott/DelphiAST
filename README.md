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

FreePascal and Lazarus compatible.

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

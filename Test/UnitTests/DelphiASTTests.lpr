program DelphiASTTests;

{$MODE DELPHI}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  SysUtils,
  DelphiAST.Tests,
  DelphiAST.TestFramework;

begin
  RunAllTests;
  ExitCode := FinishTests;
end.

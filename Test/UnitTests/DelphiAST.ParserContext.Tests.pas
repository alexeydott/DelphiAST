unit DelphiAST.ParserContext.Tests;
{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}
interface
procedure RunParserContextTests;
implementation
uses Classes, SysUtils, DelphiAST, DelphiAST.Context, DelphiAST.Classes,
  DelphiAST.Consts, DelphiAST.TestSupport, DelphiAST.TestFramework;

function ParseConfigured(const Source:string; const Switches, Values:TArray<string>):TSyntaxNode;
var Builder:TPasSyntaxTreeBuilder; Context:TPasParserContext; Stream:TStringStream;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  Context:=nil; Stream:=nil;
  try
    Builder.AddDefine('STALE');
    Context:=TPasParserContext.Create(36,36,['SELECTED'],nil,nil,False,Switches,Values);
    Context.ApplyTo(Builder);
    Stream:=TStringStream.Create(Source);
    Result:=Builder.Run(Stream);
  finally Stream.Free; Builder.Free; Context.Free; end;
end;

procedure TestExactProfile;
var Root:TSyntaxNode;
begin
  Root:=ParseConfigured('program Example; {$ifdef STALE}invalid !!!{$endif}'+
    '{$ifdef VER360}invalid !!!{$endif}{$ifdef UNICODE}invalid !!!{$endif}'+
    '{$ifdef SELECTED}type TSelected=class end;{$endif}begin end.',nil,nil);
  try AssertEquals(1,CountDescendants(Root,ntTypeDecl)); finally Root.Free; end;
end;

procedure TestNumericValuesAndLookahead;
var Root:TSyntaxNode;
begin
  Root:=ParseConfigured('program Example; {$if SOURCE_LEVEL>=12}'+
    'type TSelected=record Value:Integer; end; {$else}invalid !!!{$ifend}'+
    'var Value:Integer; begin Value:=1; end.',nil,['SOURCE_LEVEL=12']);
  try
    AssertEquals(1,CountDescendants(Root,ntTypeDecl));
    AssertEquals(1,CountDescendants(Root,ntAssign));
  finally Root.Free; end;
end;

procedure TestSwitchStateAndLookahead;
var Root:TSyntaxNode;
begin
  Root:=ParseConfigured('program Example; type TSelected=record '+
    '{$push}{$RANGECHECKS ON}{$ifopt R+}Value:Integer;{$else}invalid !!!{$endif}'+
    '{$ifdef NEVER}{$R+}{$endif}{$pop}'+
    '{$ifopt R-}Other:Integer;{$else}invalid !!!{$endif}end; begin end.',['R-'],nil);
  try AssertEquals(2,CountDescendants(Root,ntField)); finally Root.Free; end;
end;

procedure TestUnknownSwitchIsDiagnostic;
var Root:TSyntaxNode; Failed:Boolean;
begin
  Root:=nil; Failed:=False;
  try
    try Root:=ParseConfigured('program Example; {$ifopt R+}begin end.{$else}begin end.{$endif}',nil,nil);
    except on E:Exception do Failed:=Pos('switch context',E.Message)>0; end;
    AssertTrue(Failed,'Unknown option state must not silently select false');
  finally Root.Free; end;
end;

procedure TestContextCopiesArrays;
var Context:TPasParserContext; Builder:TPasSyntaxTreeBuilder; Stream:TStringStream;
  Root:TSyntaxNode; Switches,Values,Defines:TArray<string>;
begin
  Switches:=TArray<string>.Create('R+'); Values:=TArray<string>.Create('SOURCE_LEVEL=12');
  Defines:=TArray<string>.Create('SELECTED');
  Context:=TPasParserContext.Create(36,36,Defines,nil,nil,False,Switches,Values);
  Builder:=TPasSyntaxTreeBuilder.Create; Stream:=nil; Root:=nil;
  try
    Switches[0]:='R-'; Values[0]:='SOURCE_LEVEL=0'; Defines[0]:='WRONG';
    Context.ApplyTo(Builder);
    Stream:=TStringStream.Create('program Example; {$ifopt R+}{$if SOURCE_LEVEL=12}'+
      '{$ifdef SELECTED}type TSelected=class end;{$endif}{$ifend}{$endif}begin end.');
    Root:=Builder.Run(Stream); AssertEquals(1,CountDescendants(Root,ntTypeDecl));
  finally Root.Free; Stream.Free; Builder.Free; Context.Free; end;
end;

procedure TestNonBooleanSwitch;
var Root:TSyntaxNode;
begin
  Root:=ParseConfigured('program Example; {$A+}'+
    '{$ifopt A+}invalid !!!{$endif}{$ifopt A-}invalid !!!{$endif}begin end.',['A?'],nil);
  try AssertNotNil(Root); finally Root.Free; end;
end;

procedure RunParserContextTests;
begin
  RunTest('ParserContext.NonBooleanSwitch',TestNonBooleanSwitch);
  RunTest('ParserContext.ExactProfile',TestExactProfile);
  RunTest('ParserContext.NumericValuesAndLookahead',TestNumericValuesAndLookahead);
  RunTest('ParserContext.SwitchStateAndLookahead',TestSwitchStateAndLookahead);
  RunTest('ParserContext.UnknownSwitchIsDiagnostic',TestUnknownSwitchIsDiagnostic);
  RunTest('ParserContext.CopiesArrays',TestContextCopiesArrays);
end;
end.

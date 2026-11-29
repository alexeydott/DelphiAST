unit DelphiAST.Context;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}

interface

uses DelphiAST;

type
  { Immutable job context. Arrays are copied at both ownership boundaries. }
  TPasParserContext = class
  private
    FCompilerVersion, FRTLVersion: Double;
    FSeedCompilerDefines: Boolean;
    FSwitches, FConditionalValues: TArray<string>;
    FDefines, FIncludePaths, FSearchPaths: TArray<string>;
    function GetDefines: TArray<string>;
    function GetIncludePaths: TArray<string>;
    function GetSearchPaths: TArray<string>;
  public
    constructor Create(ACompilerVersion, ARTLVersion: Double;
      const ADefines, AIncludePaths, ASearchPaths: TArray<string>;
      ASeedCompilerDefines: Boolean = True; const ASwitches: TArray<string> = nil;
      const AConditionalValues: TArray<string> = nil);
    procedure ApplyTo(Builder: TPasSyntaxTreeBuilder); virtual;
    property CompilerVersion: Double read FCompilerVersion;
    property RTLVersion: Double read FRTLVersion;
    property Defines: TArray<string> read GetDefines;
    property IncludePaths: TArray<string> read GetIncludePaths;
    property SearchPaths: TArray<string> read GetSearchPaths;
  end;

implementation

constructor TPasParserContext.Create(ACompilerVersion, ARTLVersion: Double;
  const ADefines, AIncludePaths, ASearchPaths: TArray<string>;
  ASeedCompilerDefines: Boolean; const ASwitches: TArray<string>;
  const AConditionalValues: TArray<string>);
var Builder: TPasSyntaxTreeBuilder;
begin
  inherited Create;
  Builder := TPasSyntaxTreeBuilder.Create;
  try
    if ASeedCompilerDefines then Builder.InitDefinesForCompilerVersion(ACompilerVersion)
    else Builder.Lexer.Lexer.TargetCompilerVersion := ACompilerVersion;
    Builder.Lexer.Lexer.SetCompilerSwitches(ASwitches);
    Builder.Lexer.Lexer.SetConditionalValues(AConditionalValues);
    Builder.Lexer.Lexer.TargetRTLVersion := ARTLVersion;
  finally
    Builder.Free;
  end;
  FSeedCompilerDefines := ASeedCompilerDefines;
  FSwitches := Copy(ASwitches);
  FConditionalValues := Copy(AConditionalValues);
  FCompilerVersion := ACompilerVersion;
  FRTLVersion := ARTLVersion;
  FDefines := Copy(ADefines);
  FIncludePaths := Copy(AIncludePaths);
  FSearchPaths := Copy(ASearchPaths);
end;

procedure TPasParserContext.ApplyTo(Builder: TPasSyntaxTreeBuilder);
var Define: string;
begin
  if FSeedCompilerDefines then Builder.InitDefinesForCompilerVersion(FCompilerVersion)
  else
  begin
    Builder.ClearDefines;
    Builder.Lexer.Lexer.TargetCompilerVersion := FCompilerVersion;
  end;
  Builder.Lexer.Lexer.SetCompilerSwitches(FSwitches);
  Builder.Lexer.Lexer.SetConditionalValues(FConditionalValues);
  Builder.Lexer.Lexer.TargetRTLVersion := FRTLVersion;
  for Define in FDefines do
    Builder.AddDefine(Define);
end;

function TPasParserContext.GetDefines: TArray<string>;
begin Result := Copy(FDefines); end;
function TPasParserContext.GetIncludePaths: TArray<string>;
begin Result := Copy(FIncludePaths); end;
function TPasParserContext.GetSearchPaths: TArray<string>;
begin Result := Copy(FSearchPaths); end;

end.

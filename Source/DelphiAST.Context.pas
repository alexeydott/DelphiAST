unit DelphiAST.Context;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}

interface

uses DelphiAST;

type
  { Immutable job context. Arrays are copied at both ownership boundaries. }
  TPasParserContext = class
  private
    FCompilerVersion, FRTLVersion: Double;
    FDefines, FIncludePaths, FSearchPaths: TArray<string>;
    function GetDefines: TArray<string>;
    function GetIncludePaths: TArray<string>;
    function GetSearchPaths: TArray<string>;
  public
    constructor Create(ACompilerVersion, ARTLVersion: Double;
      const ADefines, AIncludePaths, ASearchPaths: TArray<string>);
    procedure ApplyTo(Builder: TPasSyntaxTreeBuilder);
    property CompilerVersion: Double read FCompilerVersion;
    property RTLVersion: Double read FRTLVersion;
    property Defines: TArray<string> read GetDefines;
    property IncludePaths: TArray<string> read GetIncludePaths;
    property SearchPaths: TArray<string> read GetSearchPaths;
  end;

implementation

constructor TPasParserContext.Create(ACompilerVersion, ARTLVersion: Double;
  const ADefines, AIncludePaths, ASearchPaths: TArray<string>);
var Builder: TPasSyntaxTreeBuilder;
begin
  inherited Create;
  Builder := TPasSyntaxTreeBuilder.Create;
  try
    Builder.InitDefinesForCompilerVersion(ACompilerVersion);
    Builder.Lexer.Lexer.TargetRTLVersion := ARTLVersion;
  finally
    Builder.Free;
  end;
  FCompilerVersion := ACompilerVersion;
  FRTLVersion := ARTLVersion;
  FDefines := Copy(ADefines);
  FIncludePaths := Copy(AIncludePaths);
  FSearchPaths := Copy(ASearchPaths);
end;

procedure TPasParserContext.ApplyTo(Builder: TPasSyntaxTreeBuilder);
var Define: string;
begin
  Builder.InitDefinesForCompilerVersion(FCompilerVersion);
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

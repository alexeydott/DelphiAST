unit DelphiAST.ForkIntegration.Tests;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}

interface

procedure RunForkIntegrationTests;

implementation

uses
  Classes, SysUtils, Math, DelphiAST, DelphiAST.Classes, DelphiAST.Consts,
  DelphiAST.TestSupport, DelphiAST.TestFramework, SimpleParser.Lexer,
  SimpleParser.Lexer.Types, SimpleParser, DelphiAST.ProjectIndexer, DelphiAST.Context;

type
  TOptionLexer = class(TmwPasLex)
  protected
    function EvaluateConditionalExpression(const AParams: string): Boolean; override;
  end;

  TOptionBuilder = class(TPasSyntaxTreeBuilder)
  protected
    function CreateLexer: TmwPasLex; override;
  end;

  TObservedNode = class(TSyntaxNode)
  public
    ChildReads,FindCalls:Integer;
    function GetChildNodes:TArray<TSyntaxNode>; override;
    function FindNode(Typ:TSyntaxNodeType):TSyntaxNode; overload; override;
  end;

function TObservedNode.GetChildNodes:TArray<TSyntaxNode>;
begin
  Inc(ChildReads);Result:=inherited GetChildNodes;
end;

function TObservedNode.FindNode(Typ:TSyntaxNodeType):TSyntaxNode;
begin
  Inc(FindCalls);Result:=inherited FindNode(Typ);
end;

function TOptionLexer.EvaluateConditionalExpression(const AParams: string): Boolean;
begin
  if SameText(Trim(AParams), 'TOOL_OPTION') then
    Result := IsDefined('OPTION_ENABLED')
  else
    Result := inherited EvaluateConditionalExpression(AParams);
end;

function TOptionBuilder.CreateLexer: TmwPasLex;
begin
  Result := TOptionLexer.Create;
end;

function FindNamed(Node: TSyntaxNode; Typ: TSyntaxNodeType; const Name: string): TSyntaxNode;
var Child,NameNode: TSyntaxNode;
begin
  Result := nil;
  if Node.Typ = Typ then
  begin
    NameNode:=Node.FindNode(ntName);
    if SameText(Node.GetAttribute(anName),Name) or
       ((NameNode<>nil) and SameText(NameNode.GetAttribute(anName),Name)) then Exit(Node);
  end;
  for Child in Node.ChildNodes do
  begin
    Result := FindNamed(Child, Typ, Name);
    if Result <> nil then Exit;
  end;
end;

function ParseTarget(Builder: TPasSyntaxTreeBuilder; const Source: string): TSyntaxNode;
var Stream: TStringStream;
begin
  Stream := TStringStream.Create(Source);
  try Result := Builder.Run(Stream, 'TargetSource.pas');
  finally Stream.Free;end;
end;

procedure TestStrongAlias;
var Root,Plain,Strong:TSyntaxNode;
begin
  Root:=ParseSource('unit Aliases; interface type TPlain=Integer; TStrong=type Integer; implementation end.');
  try
    Plain:=FindNamed(Root,ntTypeDecl,'TPlain');Strong:=FindNamed(Root,ntTypeDecl,'TStrong');
    AssertNotNil(Plain);AssertNotNil(Strong);
    AssertEquals('',Plain.GetAttribute(anType));
    AssertEquals('strong',Strong.GetAttribute(anType));
    AssertEquals('type',Strong.GetAttribute(anKind),'Existing metadata stays available');
  finally Root.Free;end;
end;

procedure TestCustomLexerFactory;
var Builder:TOptionBuilder;Root:TSyntaxNode;
begin
  Builder:=TOptionBuilder.Create;
  try
    Builder.AddDefine('OPTION_ENABLED');
    Root:=ParseTarget(Builder,'{$IF TOOL_OPTION}unit Enabled;{$ELSE}unit Disabled;{$ENDIF} interface implementation end.');
    try AssertEquals('Enabled',Root.GetAttribute(anName));finally Root.Free;end;
    Builder.ClearDefines;
    Root:=ParseTarget(Builder,'{$IF TOOL_OPTION}unit Enabled;{$ELSE}unit Disabled;{$ENDIF} interface implementation end.');
    try AssertEquals('Disabled',Root.GetAttribute(anName));finally Root.Free;end;
  finally Builder.Free;end;
end;

procedure TestExclusiveVersionDefines;
var Builder:TPasSyntaxTreeBuilder;L:TmwBasePasLex;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  try
    Builder.AddDefine('OLD_USER_DEFINE');
    Builder.InitDefinesForCompilerVersion(37.0);L:=Builder.Lexer.Lexer;
    AssertTrue(L.IsDefined('VER370'));AssertFalse(L.IsDefined('VER360'));AssertFalse(L.IsDefined('VER90'));
    AssertFalse(L.IsDefined('OLD_USER_DEFINE'));AssertFalse(L.IsDefined('FPC'));
    AssertFalse(L.IsDefined('WIN32'));AssertFalse(L.IsDefined('WIN64'));
    AssertFalse(L.IsDefined('CPUX86'));AssertFalse(L.IsDefined('CPUX64'));
    AssertTrue(L.IsDefined('UNICODE'));AssertTrue(L.IsDefined('MANAGED_RECORD'));
    Builder.InitDefinesForCompilerVersion(18.5);
    AssertTrue(L.IsDefined('VER180'));AssertTrue(L.IsDefined('VER185'));
    AssertFalse(L.IsDefined('VER370'));AssertFalse(L.IsDefined('UNICODE'));
  finally Builder.Free;end;
end;

procedure TestTargetVersionExpressionsAndReuse;
var Builder:TPasSyntaxTreeBuilder;Root:TSyntaxNode;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  try
    Builder.InitDefinesForCompilerVersion(37.0);
    Builder.Lexer.Lexer.TargetRTLVersion:=36.5;
    Root:=ParseTarget(Builder,'{$IF (CompilerVersion=37.0) AND (RTLVersion=36.5)}unit Selected;{$ELSE}unit Wrong;{$ENDIF} '+
      'interface type TItems=array of {$IF CompilerVersion>=37.0}Integer{$ELSE}UnsupportedType{$ENDIF}; implementation end.');
    try AssertEquals('Selected',Root.GetAttribute(anName));finally Root.Free;end;
    Builder.InitDefinesForCompilerVersion(36.0);
    Root:=ParseTarget(Builder,'{$IF CompilerVersion<37.0}unit Reused;{$ELSE}unit Wrong;{$ENDIF} interface implementation end.');
    try AssertEquals('Reused',Root.GetAttribute(anName));finally Root.Free;end;
  finally Builder.Free;end;
end;

procedure TestTargetVersionLookahead;
var L,CopyLexer:TmwBasePasLex;Values:string;
begin
  L:=TmwBasePasLex.Create;CopyLexer:=TmwBasePasLex.Create;
  try
    L.InitDefinesForCompilerVersion(37.0);L.TargetRTLVersion:=36.5;
    L.Origin:='head {$IF (CompilerVersion=37) AND (RTLVersion=36.5)}correct{$ELSE}wrong{$ENDIF}';
    CopyLexer.InitFrom(L);Values:='';
    while CopyLexer.TokenID<>ptNull do begin
      if not CopyLexer.IsJunk and (CopyLexer.TokenID=ptIdentifier) then Values:=Values+CopyLexer.Token+' ';
      CopyLexer.Next;
    end;
    AssertEquals('head correct ',Values);
  finally CopyLexer.Free;L.Free;end;
end;

procedure TestVersionAwareFileRun;
var Root:TSyntaxNode;
begin
  Root:=TPasSyntaxTreeBuilder.Run(IncludeTrailingPathDelimiter(ResolveSnippetPath)+'targetcompilerversion.pas',False,nil,37.0);
  try
    AssertNotNil(FindNamed(Root,ntConstant,'FutureSelected'));
    AssertTrue(FindNamed(Root,ntConstant,'HostSelected')=nil);
    AssertTrue(Root.FileName<>'','The version-aware overload preserves source identity');
  finally Root.Free;end;
end;

procedure TestInvalidTargetVersions;
const Invalid:array[0..4] of Double=(-1,0,36.125,1000,1E100);
var L:TmwBasePasLex;V:Double;Rejected:Boolean;
begin
  L:=TmwBasePasLex.Create;
  try
    L.InitDefinesForCompilerVersion(36);
    for V in Invalid do begin
      Rejected:=False;
      try L.InitDefinesForCompilerVersion(V);except on EArgumentException do Rejected:=True;end;
      AssertTrue(Rejected,'Invalid compiler version must be rejected');
      AssertTrue(L.IsDefined('VER360'),'Invalid configuration must not clear valid state');
    end;
    Rejected:=False;
    try L.TargetRTLVersion:=NaN;except on EArgumentException do Rejected:=True;end;
    AssertTrue(Rejected,'NaN RTL version must be rejected');
    Rejected:=False;
    try L.TargetCompilerVersion:=Infinity;except on EArgumentException do Rejected:=True;end;
    AssertTrue(Rejected,'Infinite compiler version must be rejected');
  finally L.Free;end;
end;

procedure TestMultilineEOFBoundary;
const Ends:array[0..3] of string=(#10,#13,#13#10,#39);
var L:TmwBasePasLex;Ending,Source:string;
begin
  L:=TmwBasePasLex.Create;
  try
    for Ending in Ends do begin
      Source:=StringOfChar(#39,3)+#10+'body'+Ending;
      L.Origin:=Source;
      AssertEquals(Ord(ptError),Ord(L.TokenID));
      AssertTrue(L.RunPos<=Length(Source),'Unterminated multiline strings must stop at the terminal NUL');
    end;
  finally L.Free;end;
end;

procedure TestImplementationUsesParseMode;
const Source='unit Dependencies; interface uses Classes; type TPublic=class end; '+
  'implementation uses SysUtils; procedure Broken(';
var Builder:TPasSyntaxTreeBuilder;Root:TSyntaxNode;Rejected:Boolean;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  try
    Builder.ParseMode:=pmStopAfterImplementationUses;
    Root:=ParseTarget(Builder,Source);
    try
      AssertNotNil(FindNamed(Root,ntTypeDecl,'TPublic'));
      AssertEquals(2,CountDescendants(Root,ntUses));
      AssertNotNil(FindDescendant(Root,ntImplementation));
    finally Root.Free;end;
    Builder.InterfaceOnly:=True;
    AssertEquals(Ord(pmInterfaceOnly),Ord(Builder.ParseMode));
    Root:=ParseTarget(Builder,Source);
    try AssertTrue(FindDescendant(Root,ntImplementation)=nil);finally Root.Free;end;
    Builder.InterfaceOnly:=False;
    AssertEquals(Ord(pmFull),Ord(Builder.ParseMode));
    Rejected:=False;Root:=nil;
    try Root:=ParseTarget(Builder,Source);except on ESyntaxTreeException do Rejected:=True;end;
    Root.Free;AssertTrue(Rejected,'Full parsing must not silently ignore the malformed implementation');
    Builder.ParseMode:=pmStopAfterImplementationUses;
    Root:=ParseTarget(Builder,'unit NoDependencies; interface implementation procedure Broken(');
    try AssertNotNil(FindDescendant(Root,ntImplementation));finally Root.Free;end;
  finally Builder.Free;end;
end;

procedure TestVirtualNodeAccess;
var Node:TSyntaxNode;Child:TSyntaxNode;Items:TArray<TSyntaxNode>;
begin
  Node:=TObservedNode.Create(ntUnit);
  try
    Child:=Node.AddChild(ntType);
    Items:=Node.ChildNodes;
    AssertEquals(1,Length(Items));AssertTrue(Items[0]=Child);
    AssertTrue(TObservedNode(Node).ChildReads>0);
    AssertTrue(Node.FindNode(ntType)=Child);
    AssertEquals(1,TObservedNode(Node).FindCalls);
  finally Node.Free;end;
end;

procedure TestProjectIndexer;
var Indexer:TProjectIndexer;ProjectPath:string;
begin
  Indexer:=TProjectIndexer.Create;
  try
    ProjectPath:=ExpandFileName(IncludeTrailingPathDelimiter(ResolveSnippetPath)+'..'+PathDelim+'Projects'+PathDelim+'ForkIndex'+PathDelim+'Main.dpr');
    Indexer.SearchPath:=ExtractFilePath(ProjectPath)+';.';
    Indexer.Index(ProjectPath);
    AssertEquals(3,Indexer.ParsedUnits.Count);
    AssertEquals(0,Indexer.Problems.Count);
    AssertTrue(SameText('Alpha',Indexer.ParsedUnits[0].Name));
    AssertTrue(SameText('beta',Indexer.ParsedUnits[1].Name));
    AssertEquals('Main',Indexer.ParsedUnits[2].Name);
    AssertNotNil(Indexer.ParsedUnits[0].SyntaxTree);
    AssertEquals('Alpha',Indexer.ParsedUnits[0].SyntaxTree.GetAttribute(anName));
    AssertTrue(Indexer.ParsedUnits[0].SyntaxTree.FileName<>'','Project indexing preserves the source filename');
    AssertEquals(2,Indexer.IncludeFiles.Count);
    AssertEquals('alpha.inc',Indexer.IncludeFiles[0].Name);
    AssertEquals('beta.inc',Indexer.IncludeFiles[1].Name);
    Indexer.Index(ExtractFilePath(ProjectPath)+'ForkPackage.dpk');
    AssertEquals(3,Indexer.ParsedUnits.Count,'Package roots retain their contained units');
    AssertEquals(0,Indexer.Problems.Count);
    AssertTrue(SameText('Alpha',Indexer.ParsedUnits[0].Name));
    AssertTrue(SameText('beta',Indexer.ParsedUnits[1].Name));
    AssertEquals('ForkPackage',Indexer.ParsedUnits[2].Name);
  finally Indexer.Free;end;
end;

procedure TestProjectIndexerContext;
var Context: TPasParserContext; Indexer: TProjectIndexer; Base: string;
  Defines, Includes, Search: TArray<string>;
begin
  Base:=ExpandFileName(IncludeTrailingPathDelimiter(ResolveSnippetPath)+'..'+PathDelim+'Projects'+PathDelim+'ForkIndex'+PathDelim);
  SetLength(Defines,1); Defines[0]:='PROJECT_CONTEXT';
  SetLength(Includes,1); Includes[0]:=Base+'ContextIncludes';
  SetLength(Search,1); Search[0]:=Base+'ContextSources';
  Context:=TPasParserContext.Create(37,36,Defines,Includes,Search);
  Indexer:=TProjectIndexer.Create;
  try
    Indexer.Context:=Context;
    Indexer.Defines:='WRONG_LEGACY_DEFINE'; Indexer.SearchPath:='nonexistent';
    Indexer.Index(Base+'ContextMain.dpr');
    AssertEquals(0,Indexer.Problems.Count);
    AssertEquals(2,Indexer.ParsedUnits.Count);
    AssertNotNil(FindNamed(Indexer.ParsedUnits[1].SyntaxTree,ntTypeDecl,'TContextSelected'));
  finally Indexer.Free; Context.Free; end;
end;

procedure TestIncludeNamesDoNotPolluteUnitPaths;
var Context: TPasParserContext; Indexer: TProjectIndexer; Base: string;
begin
  Base:=ExpandFileName(IncludeTrailingPathDelimiter(ResolveSnippetPath)+'..'+PathDelim+'Projects'+PathDelim+
    'ForkIndex'+PathDelim+'IncludeReuse'+PathDelim);
  Context:=TPasParserContext.Create(36,36,[],[],[]); Indexer:=TProjectIndexer.Create;
  try
    Indexer.Context:=Context; Indexer.Index(Base+'Main.dpr');
    if Indexer.Problems.Count>0 then raise Exception.Create(Indexer.Problems[0].FileName+': '+Indexer.Problems[0].Description);
    AssertEquals(0,Indexer.Problems.Count); AssertEquals(3,Indexer.ParsedUnits.Count);
    AssertEquals(2,Indexer.IncludeFiles.Count);
    AssertNotNil(FindNamed(Indexer.ParsedUnits[0].SyntaxTree,ntTypeDecl,'TFirstIncluded'));
    AssertNotNil(FindNamed(Indexer.ParsedUnits[2].SyntaxTree,ntTypeDecl,'TSecondIncluded'));
  finally Indexer.Free; Context.Free; end;
end;

procedure TestImmutableJobContext;
var Context, Other: TPasParserContext; Names, Paths, Values: TArray<string>;
  Builder: TPasSyntaxTreeBuilder; Root: TSyntaxNode;
begin
  SetLength(Names,1); Names[0]:='SELECTED_JOB';
  SetLength(Paths,1); Paths[0]:='selected-includes';
  Context:=TPasParserContext.Create(37,36,Names,Paths,Paths);
  Other:=TPasParserContext.Create(36,36,nil,nil,nil);
  Builder:=TPasSyntaxTreeBuilder.Create;
  try
    Names[0]:='MUTATED'; Paths[0]:='wrong-includes';
    Values:=Context.Defines; Values[0]:='OTHER_MUTATION';
    AssertEquals('SELECTED_JOB',Context.Defines[0]);
    AssertEquals('selected-includes',Context.IncludePaths[0]);
    AssertEquals('selected-includes',Context.SearchPaths[0]);
    Context.ApplyTo(Builder);
    Root:=ParseTarget(Builder,'unit Selected; interface '+
      '{$IF CompilerVersion = 37}{$IF RTLVersion = 36}{$IFDEF SELECTED_JOB}'+
      'type TSelected=class end;{$ENDIF}{$IFEND}{$IFEND} implementation end.');
    try AssertNotNil(FindNamed(Root,ntTypeDecl,'TSelected')); finally Root.Free; end;
    Other.ApplyTo(Builder);
    AssertTrue(not Builder.Lexer.Lexer.IsDefined('SELECTED_JOB'));
    AssertTrue(Builder.Lexer.Lexer.IsDefined('VER360'));
    AssertTrue(not Builder.Lexer.Lexer.IsDefined('VER370'));
  finally Builder.Free; Other.Free; Context.Free; end;
end;

procedure RunForkIntegrationTests;
begin
  RunTest('ForkIntegration.Context.IncludeIdentity',TestIncludeNamesDoNotPolluteUnitPaths);
  RunTest('ForkIntegration.Context.ImmutableJob',TestImmutableJobContext);
  RunTest('ForkIntegration.Context.ProjectIndexer',TestProjectIndexerContext);
  RunTest('ForkIntegration.Types.StrongAlias',TestStrongAlias);
  RunTest('ForkIntegration.Extension.LexerFactory',TestCustomLexerFactory);
  RunTest('ForkIntegration.Target.ExclusiveDefines',TestExclusiveVersionDefines);
  RunTest('ForkIntegration.Target.ExpressionsAndReuse',TestTargetVersionExpressionsAndReuse);
  RunTest('ForkIntegration.Target.Lookahead',TestTargetVersionLookahead);
  RunTest('ForkIntegration.Target.FileOverload',TestVersionAwareFileRun);
  RunTest('ForkIntegration.Target.InvalidValues',TestInvalidTargetVersions);
  RunTest('ForkIntegration.Multiline.EOFBoundary',TestMultilineEOFBoundary);
  RunTest('ForkIntegration.Partial.ImplementationUses',TestImplementationUsesParseMode);
  RunTest('ForkIntegration.Extension.NodeAccess',TestVirtualNodeAccess);
  RunTest('ForkIntegration.ProjectIndexer.PublicUnit',TestProjectIndexer);
end;

end.

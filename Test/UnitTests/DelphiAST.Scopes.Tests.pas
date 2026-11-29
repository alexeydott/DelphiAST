unit DelphiAST.Scopes.Tests;
{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}
interface
procedure RunScopeTests;
implementation
uses Classes, SysUtils, DelphiAST, DelphiAST.Classes, DelphiAST.Source,
  DelphiAST.Scopes, DelphiAST.Serialize.Binary, DelphiAST.TestFramework, SimpleParser.Lexer.Types;

type
  TScopeIncludes = class(TInterfacedObject, IIncludeHandler)
    function GetIncludeFileContent(const ParentFileName, IncludeName: string;
      out Content, FileName: string): Boolean;
  end;

function TScopeIncludes.GetIncludeFileContent(const ParentFileName, IncludeName: string;
  out Content, FileName: string): Boolean;
begin
  Result:=True; FileName:=IncludeName;
  if IncludeName='header.inc' then Content:='unit Example; interface implementation end.'
  else Content:='procedure Included(P: Integer); begin P := 1; end;';
end;

const Text='unit Example; interface uses Alpha, Beta.Tools; '+
  'type TAlias = Alpha.TBase; TItem<T> = class(Alpha.TBase, IContract) '+
  'private FValue: TAlias; public procedure Work(A, B: Integer); overload; end; '+
  'var Value: Integer; procedure Run; implementation uses Hidden; '+
  'procedure Run; var Value: Integer; procedure Inner(P: TAlias); '+
  'begin Value := 1; end; begin Value := 2; begin var BlockValue: Integer; BlockValue := Value; end; end; '+
  'procedure TItem<T>.Work(A, B: Integer); begin FValue := nil; end; end.';

function Parse(const Value: string): TSyntaxNode;
var Builder: TPasSyntaxTreeBuilder; Stream: TStringStream;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  {$IFDEF FPC}Stream:=TStringStream.Create(Value);
  {$ELSE}Stream:=TStringStream.Create(Value,TEncoding.UTF8);{$ENDIF}
  try Result:=Builder.Run(Stream,'example.pas'); finally Stream.Free; Builder.Free; end;
end;

function Declaration(Graph: TScopeGraph; const Name, Section: string): TScopeDeclaration;
var Item: TScopeDeclaration;
begin
  for Item in Graph.Declarations do
    if SameText(Item.Name,Name) and (Item.Section=Section) then Exit(Item);
  raise Exception.Create('Missing declaration '+Name);
end;

procedure TestStructureAndImports;
var Root: TSyntaxNode; Graph: TScopeGraph; Item: TScopeDeclaration;
  Imports: TArray<TScopeImport>; Declarations: TArray<TScopeDeclaration>;
  Scopes: TArray<TScopeInfo>; I, Params, Runs: Integer;
begin
  Root:=Parse(Text);
  try Graph:=TScopeGraph.Create(Root,'selected-context'); finally Root.Free; end;
  try
    AssertEquals('Example',Graph.UnitName); AssertEquals('example.pas',Graph.OwnerFile);
    AssertEquals('selected-context',Graph.ConfigurationKey); AssertTrue(Graph.Complete);
    Imports:=Graph.Imports; AssertEquals(3,Length(Imports));
    AssertEquals('Alpha',Imports[0].UnitName); AssertEquals('Beta.Tools',Imports[1].UnitName);
    AssertEquals('interface',Imports[1].Section); AssertEquals('implementation',Imports[2].Section);
    AssertEquals(2,Imports[2].Order);
    Item:=Declaration(Graph,'TItem','interface'); AssertEquals('class',Item.Kind);
    AssertEquals(2,Length(Item.AncestorNames)); AssertEquals('Alpha.TBase',Item.AncestorNames[0]);
    Item:=Declaration(Graph,'FValue','interface'); AssertEquals('private',Item.Visibility);
    AssertEquals('TAlias',Item.TypeName); AssertEquals('Example.TItem.FValue',Item.QualifiedName);
    Item:=Declaration(Graph,'P','implementation'); AssertEquals('parameter',Item.Kind);
    AssertEquals('TAlias',Item.TypeName);
    // The parameter's selection is the name token, never the parser's following cursor.
    AssertEquals('P',Copy(Text,Item.Selection.StartOffset+1,Item.Selection.EndOffset-Item.Selection.StartOffset));
    Item:=Declaration(Graph,'T','interface'); AssertEquals('typeparam',Item.Kind);
    Declarations:=Graph.Declarations; Params:=0; Runs:=0;
    for I:=0 to High(Declarations) do
    begin
      AssertEquals(I,Declarations[I].Id);
      if Declarations[I].Name='A' then Inc(Params);
      if Declarations[I].Name='Run' then Inc(Runs);
    end;
    AssertEquals(2,Params); AssertEquals(2,Runs);
    Scopes:=Graph.Scopes;
    Item:=Declaration(Graph,'TItem<T>.Work','implementation');
    AssertTrue(Item.IsImplementation);
    AssertEquals('TItem',Scopes[Item.MemberScopeId].OwnerTypeName);
    AssertTrue(Declaration(Graph,'BlockValue','implementation').ScopeId<Length(Scopes));
  finally Graph.Free; end;
end;

procedure TestCopiesCloneAndBinary;
var Root, CopyRoot, Loaded: TSyntaxNode; Graph, Other: TScopeGraph;
  Serializer: TBinarySerializer; Stream: TMemoryStream; Items: TArray<TScopeDeclaration>;
  Scopes: TArray<TScopeInfo>; Imports: TArray<TScopeImport>; I: Integer;
begin
  Root:=Parse(Text); Serializer:=TBinarySerializer.Create; Stream:=TMemoryStream.Create;
  try
    Graph:=TScopeGraph.Create(Root); CopyRoot:=Root.Clone;
    try
      Other:=TScopeGraph.Create(CopyRoot);
      try AssertEquals(Length(Graph.Declarations),Length(Other.Declarations)); finally Other.Free; end;
      AssertTrue(Serializer.Write(Stream,Root)); Stream.Position:=0; Loaded:=nil;
      AssertTrue(Serializer.Read(Stream,Loaded));
      try Other:=TScopeGraph.Create(Loaded); finally Loaded.Free; end;
      try
        AssertEquals(Length(Graph.Declarations),Length(Other.Declarations));
        for I:=0 to High(Graph.Declarations) do
        begin
          AssertEquals(Graph.Declarations[I].QualifiedName,Other.Declarations[I].QualifiedName);
          AssertEquals(Graph.Declarations[I].Selection.StartOffset,Other.Declarations[I].Selection.StartOffset);
        end;
      finally Other.Free; end;
      Items:=Graph.Declarations; Items[1].Spans[0].FileName:='changed';
      Scopes:=Graph.Scopes; Scopes[0].Spans[0].FileName:='changed';
      Imports:=Graph.Imports; Imports[0].Spans[0].FileName:='changed';
      AssertEquals('example.pas',Graph.Declarations[1].Spans[0].FileName);
      AssertEquals('example.pas',Graph.Scopes[0].Spans[0].FileName);
      AssertEquals('example.pas',Graph.Imports[0].Spans[0].FileName);
    finally CopyRoot.Free; Graph.Free; end;
  finally Stream.Free; Serializer.Free; Root.Free; end;
end;

procedure TestPositionsAndIsolation;
var Root: TSyntaxNode; Graph, Other: TScopeGraph; Point: Integer; Ids: TArray<Integer>;
  Item: TScopeDeclaration; Found: Boolean; Id: Integer;
begin
  Root:=Parse(Text); Graph:=TScopeGraph.Create(Root,'one'); Root.Free;
  Root:=Parse('unit Other; interface implementation end.');
  try Other:=TScopeGraph.Create(Root,'two'); finally Root.Free; end;
  try
    Point:=Pos('Value := 1',Text)-1; Ids:=Graph.ScopeIdsAt('example.pas',0,Point);
    AssertTrue(Length(Ids)>=4); Found:=False;
    Item:=Declaration(Graph,'P','implementation');
    for Id in Ids do if Id=Item.ScopeId then Found:=True;
    AssertTrue(Found); AssertEquals(0,Length(Graph.ScopeIdsAt('other.pas',0,Point)));
    AssertEquals(0,Length(Graph.ScopeIdsAt('example.pas',0,Point,99)));
    AssertEquals(0,Length(Other.Declarations)); AssertEquals('one',Graph.ConfigurationKey);
  finally Other.Free; Graph.Free; end;
end;

procedure TestConditionalIncludes;
const Value='unit Example; interface {$IFDEF ENABLED}const Active = 1;{$ELSE}const Inactive = 2;{$ENDIF} '+
  'implementation {$I body.inc}{$I body.inc} end.';
var Builder: TPasSyntaxTreeBuilder; Root: TSyntaxNode; Graph: TScopeGraph;
  Stream: TStringStream; Item: TScopeDeclaration; Count, SourceId: Integer;
  Ids: TArray<Integer>;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  {$IFDEF FPC}Stream:=TStringStream.Create(Value);
  {$ELSE}Stream:=TStringStream.Create(Value,TEncoding.UTF8);{$ENDIF}
  try
    Builder.AddDefine('ENABLED'); Builder.IncludeHandler:=TScopeIncludes.Create;
    Root:=Builder.Run(Stream,'example.pas');
    try Graph:=TScopeGraph.Create(Root,'enabled'); finally Root.Free; end;
    try
      Count:=0; SourceId:=0;
      for Item in Graph.Declarations do
      begin
        AssertFalse(Item.Name='Inactive');
        if Item.Name='P' then begin Inc(Count); SourceId:=Item.Selection.SourceId; end;
      end;
      AssertEquals(2,Count); AssertTrue(SourceId>1);
      AssertEquals('Active',Declaration(Graph,'Active','interface').Name);
      Ids:=Graph.ScopeIdsAt('body.inc',0,40); AssertTrue(Length(Ids)>=4);
      AssertTrue(Length(Graph.ScopeIdsAt('body.inc',0,40,SourceId))<Length(Ids));
    finally Graph.Free; end;
    Stream.Size:=0; Stream.WriteString('{$I header.inc}'); Stream.Position:=0;
    Root:=Builder.Run(Stream,'owner.pas');
    try Graph:=TScopeGraph.Create(Root); finally Root.Free; end;
    try AssertEquals('owner.pas',Graph.OwnerFile); finally Graph.Free; end;
    Stream.Size:=0;
    Stream.WriteString('unit Example; interface implementation procedure ForwardOnly; forward; end.');
    Stream.Position:=0; Root:=Builder.Run(Stream,'example.pas');
    try Graph:=TScopeGraph.Create(Root); finally Root.Free; end;
    try AssertFalse(Declaration(Graph,'ForwardOnly','implementation').IsImplementation);
    finally Graph.Free; end;
  finally Stream.Free; Builder.Free; end;
end;

procedure RunScopeTests;
begin
  RunTest('Scopes.StructureAndImports',TestStructureAndImports);
  RunTest('Scopes.CopiesCloneAndBinary',TestCopiesCloneAndBinary);
  RunTest('Scopes.PositionsAndIsolation',TestPositionsAndIsolation);
  RunTest('Scopes.ConditionalIncludes',TestConditionalIncludes);
end;
end.

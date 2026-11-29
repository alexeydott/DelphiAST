unit DelphiAST.Scopes;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}

interface

uses SysUtils, Generics.Collections, DelphiAST.Classes, DelphiAST.Consts, DelphiAST.Source;

type
  TScopeInfo = record
    Id, ParentId, DeclarationId: Integer;
    Name, Kind, Section, OwnerTypeName: string;
    Spans: TSourceSpans;
  end;
  TScopeDeclaration = record
    Id, ScopeId, MemberScopeId: Integer;
    Name, QualifiedName, Kind, Section, Visibility, TypeName: string;
    IsImplementation: Boolean;
    Selection: TSourceSpan;
    Spans: TSourceSpans;
    AncestorNames: TArray<string>;
  end;
  TScopeImport = record
    UnitName, Path, Section: string;
    ScopeId, Order: Integer;
    Spans: TSourceSpans;
  end;

  { Optional snapshot derived from an AST. It owns no AST or process-global state.
    IDs are local to this graph and configuration key, not compiler bindings. }
  TScopeGraph = class
  private
    FScopes: TList<TScopeInfo>;
    FDeclarations: TList<TScopeDeclaration>;
    FImports: TList<TScopeImport>;
    FUnitName, FOwnerFile, FConfigurationKey: string;
    FComplete: Boolean;
    function AddScope(Node: TSyntaxNode; Parent, Declaration: Integer;
      const Name, Kind, Section: string): Integer;
    function AddDeclaration(Node: TSyntaxNode; Scope: Integer;
      const Section, Visibility: string; NameNode: TSyntaxNode = nil): Integer;
    procedure Walk(Node: TSyntaxNode; Scope: Integer; const Section, Visibility: string);
    function GetScopes: TArray<TScopeInfo>;
    function GetDeclarations: TArray<TScopeDeclaration>;
    function GetImports: TArray<TScopeImport>;
  public
    constructor Create(Root: TSyntaxNode; const ConfigurationKey: string = '');
    destructor Destroy; override;
    function ScopeIdsAt(const FileName: string; Line, Character: Integer;
      SourceId: Integer = 0): TArray<Integer>;
    property UnitName: string read FUnitName;
    property OwnerFile: string read FOwnerFile;
    property ConfigurationKey: string read FConfigurationKey;
    property Complete: Boolean read FComplete;
    property Scopes: TArray<TScopeInfo> read GetScopes;
    property Declarations: TArray<TScopeDeclaration> read GetDeclarations;
    property Imports: TArray<TScopeImport> read GetImports;
  end;

implementation

function NodeName(Node: TSyntaxNode): string;
var Name: TSyntaxNode;
begin
  Result:=Node.GetAttribute(anName);
  if Result<>'' then Exit;
  Name:=Node.FindNode(ntName);
  if Name=nil then Exit;
  Result:=Name.GetAttribute(anName);
  if (Result='') and (Name is TValuedSyntaxNode) then Result:=TValuedSyntaxNode(Name).Value;
end;

function WithoutGenerics(const Name: string): string;
var I, Depth: Integer;
begin
  Result:=''; Depth:=0;
  for I:=1 to Length(Name) do
    if Name[I]='<' then Inc(Depth)
    else if Name[I]='>' then Dec(Depth)
    else if Depth=0 then Result:=Result+Name[I];
end;

function TScopeGraph.AddScope(Node: TSyntaxNode; Parent, Declaration: Integer;
  const Name, Kind, Section: string): Integer;
var Item: TScopeInfo;
begin
  Item:=Default(TScopeInfo); Item.Id:=FScopes.Count; Item.ParentId:=Parent;
  Item.DeclarationId:=Declaration; Item.Name:=Name; Item.Kind:=Kind; Item.Section:=Section;
  Item.Spans:=Node.SourceSpans;
  if (Kind='routine') and (Pos('.',Name)>0) then
    Item.OwnerTypeName:=Copy(WithoutGenerics(Name),1,LastDelimiter('.',WithoutGenerics(Name))-1);
  FScopes.Add(Item); Result:=Item.Id;
end;

function TScopeGraph.AddDeclaration(Node: TSyntaxNode; Scope: Integer;
  const Section, Visibility: string; NameNode: TSyntaxNode): Integer;
var Item: TScopeDeclaration; TypeNode, Child, Parent: TSyntaxNode; I: Integer;
  ScopeInfo: TScopeInfo; Prefix: string;
begin
  Result:=-1; Item:=Default(TScopeDeclaration);
  if NameNode=nil then NameNode:=Node;
  Item.Name:=NodeName(NameNode);
  if (Item.Name='') and (NameNode.Typ=ntType) then Item.Name:=NameNode.GetAttribute(anName);
  if Item.Name='' then Exit;
  Item.Id:=FDeclarations.Count; Item.ScopeId:=Scope; Item.MemberScopeId:=-1;
  Item.Section:=Section; Item.Visibility:=Visibility;
  Item.Kind:=SyntaxNodeNames.Items[Node.Typ];
  Item.IsImplementation:=(Node.Typ=ntMethod) and
    ((Node.FindNode(ntStatements)<>nil) or (Node.FindNode(ntAsmStatement)<>nil));
  Item.Selection:=NameNode.SelectionSpan;
  if Node.Typ in [ntParameter,ntField,ntVariable] then
  begin
    Child:=NameNode.FindNode(ntName);
    if Child<>nil then Item.Selection:=Child.SelectionSpan;
  end;
  Item.Spans:=Node.SourceSpans;
  Prefix:=''; I:=Scope;
  while I>=0 do
  begin
    ScopeInfo:=FScopes[I];
    if (ScopeInfo.Kind='type') or (ScopeInfo.Kind='routine') then
      if ScopeInfo.Name<>'' then Prefix:=ScopeInfo.Name+'.'+Prefix;
    I:=ScopeInfo.ParentId;
  end;
  Item.QualifiedName:=FUnitName+'.'+Prefix+Item.Name;
  TypeNode:=Node.FindNode(ntType);
  if TypeNode=nil then
  begin
    Parent:=Node.FindNode(ntReturnType);
    if Parent<>nil then TypeNode:=Parent.FindNode(ntType);
  end;
  if TypeNode<>nil then
  begin
    Item.TypeName:=TypeNode.GetAttribute(anName);
    if Node.Typ=ntTypeDecl then
    begin
      if TypeNode.GetAttribute(anType)<>'' then Item.Kind:=TypeNode.GetAttribute(anType);
      for Child in TypeNode.ChildNodes do
        if ((Item.Kind='class') or (Item.Kind='interface') or (Item.Kind='record') or
          (Item.Kind='object') or (Item.Kind='dispinterface')) and
          (Child.Typ=ntType) and (Child.GetAttribute(anName)<>'') then
        begin
          SetLength(Item.AncestorNames,Length(Item.AncestorNames)+1);
          Item.AncestorNames[High(Item.AncestorNames)]:=Child.GetAttribute(anName);
        end;
    end;
  end;
  FDeclarations.Add(Item); Result:=Item.Id;
end;

procedure TScopeGraph.Walk(Node: TSyntaxNode; Scope: Integer; const Section, Visibility: string);
type
  TWalkFrame = record
    Node: TSyntaxNode;
    Scope: Integer;
    Section, Visibility: string;
  end;
var Pending: TStack<TWalkFrame>; Current: TWalkFrame;

procedure Visit(Node: TSyntaxNode; Scope: Integer; const Section, Visibility: string);
var Child, Name, TypeNode: TSyntaxNode; NextScope, Id: Integer;
  NextSection, NextVisibility, Kind: string; Entry: TScopeDeclaration; Import: TScopeImport;
  Frame: TWalkFrame; I: Integer;
begin
  NextScope:=Scope; NextSection:=Section; NextVisibility:=Visibility;
  if Node.Typ in [ntInterface,ntImplementation] then
  begin
    NextSection:=SyntaxNodeNames.Items[Node.Typ];
    NextScope:=AddScope(Node,Scope,-1,'','section',NextSection);
  end;
  if Node.Typ in [ntStrictPrivate..ntAutomated] then
    NextVisibility:=SyntaxNodeNames.Items[Node.Typ];
  if Node.Typ=ntUses then
  begin
    for Child in Node.ChildNodes do
      if Child.Typ=ntUnit then
      begin
        Import:=Default(TScopeImport); Import.UnitName:=NodeName(Child);
        Import.Path:=Child.GetAttribute(anPath); Import.Section:=Section;
        Import.ScopeId:=Scope; Import.Order:=FImports.Count; Import.Spans:=Child.SourceSpans;
        FImports.Add(Import);
      end;
    Exit;
  end;
  if Node.Typ in [ntTypeDecl,ntMethod,ntProperty,ntVariable,ntField,ntConstant,ntResourceString] then
  begin
    Id:=AddDeclaration(Node,Scope,Section,Visibility);
    if (Id>=0) and (Node.Typ in [ntTypeDecl,ntMethod]) then
    begin
      if Node.Typ=ntMethod then Kind:='routine' else Kind:='type';
      // Every named type owns its generic parameters and nested type/member declarations.
      NextScope:=AddScope(Node,Scope,Id,FDeclarations[Id].Name,Kind,Section);
      Entry:=FDeclarations[Id]; Entry.MemberScopeId:=NextScope; FDeclarations[Id]:=Entry;
      NextVisibility:='default';
    end;
  end;
  if Node.Typ=ntParameter then
  begin
    for Name in Node.ChildNodes do
      if Name.Typ=ntName then AddDeclaration(Node,Scope,Section,Visibility,Name);
    Exit;
  end;
  if Node.Typ=ntTypeParam then
  begin
    TypeNode:=Node.FindNode(ntType);
    if TypeNode<>nil then AddDeclaration(Node,Scope,Section,Visibility,TypeNode);
    Exit;
  end;
  if Node.Typ in [ntStatements,ntFor,ntExceptionHandler,ntAnonymousMethod] then
    NextScope:=AddScope(Node,Scope,-1,'','block',Section);
  Frame.Scope:=NextScope; Frame.Section:=NextSection; Frame.Visibility:=NextVisibility;
  for I:=Integer(Node.ChildCount)-1 downto 0 do
  begin Frame.Node:=Node.ChildNode[I]; Pending.Push(Frame); end;
end;

begin
  Pending:=TStack<TWalkFrame>.Create;
  try
    Current.Node:=Node; Current.Scope:=Scope;
    Current.Section:=Section; Current.Visibility:=Visibility; Pending.Push(Current);
    while Pending.Count>0 do
    begin
      Current:=Pending.Pop;
      Visit(Current.Node,Current.Scope,Current.Section,Current.Visibility);
    end;
  finally Pending.Free; end;
end;

constructor TScopeGraph.Create(Root: TSyntaxNode; const ConfigurationKey: string);
var Child: TSyntaxNode; Span: TSourceSpan;
begin
  inherited Create;
  FScopes:=TList<TScopeInfo>.Create; FDeclarations:=TList<TScopeDeclaration>.Create;
  FImports:=TList<TScopeImport>.Create;
  if Root=nil then raise EArgumentException.Create('A syntax root is required');
  FUnitName:=NodeName(Root); FOwnerFile:=Root.FileName; FConfigurationKey:=ConfigurationKey;
  for Span in Root.SourceSpans do
    if Span.SourceId=1 then begin FOwnerFile:=Span.FileName; Break; end;
  FComplete:=Root.SourceRangeKind=srExact;
  AddScope(Root,-1,-1,FUnitName,'unit','unit');
  for Child in Root.ChildNodes do Walk(Child,0,'unit','default');
end;

destructor TScopeGraph.Destroy;
begin FImports.Free; FDeclarations.Free; FScopes.Free; inherited; end;

function TScopeGraph.GetScopes: TArray<TScopeInfo>;
var I: Integer;
begin
  Result:=FScopes.ToArray;
  for I:=0 to High(Result) do Result[I].Spans:=Copy(Result[I].Spans);
end;

function TScopeGraph.GetDeclarations: TArray<TScopeDeclaration>;
var I: Integer;
begin
  Result:=FDeclarations.ToArray;
  for I:=0 to High(Result) do
  begin
    Result[I].Spans:=Copy(Result[I].Spans);
    Result[I].AncestorNames:=Copy(Result[I].AncestorNames);
  end;
end;

function TScopeGraph.GetImports: TArray<TScopeImport>;
var I: Integer;
begin
  Result:=FImports.ToArray;
  for I:=0 to High(Result) do Result[I].Spans:=Copy(Result[I].Spans);
end;

function TScopeGraph.ScopeIdsAt(const FileName: string; Line, Character: Integer;
  SourceId: Integer): TArray<Integer>;
var Item: TScopeInfo; Span: TSourceSpan; Matches: TList<Integer>;
begin
  Matches:=TList<Integer>.Create;
  try
    if (Line<0) or (Character<0) then Exit(nil);
    for Item in FScopes do
      for Span in Item.Spans do
        if SameText(Span.FileName,FileName) and ((SourceId=0) or (Span.SourceId=SourceId)) and
          ((Line>Span.StartLine) or ((Line=Span.StartLine) and (Character>=Span.StartCharacter))) and
          ((Line<Span.EndLine) or ((Line=Span.EndLine) and (Character<Span.EndCharacter))) then
        begin Matches.Add(Item.Id); Break; end;
    Result:=Matches.ToArray;
  finally Matches.Free; end;
end;

end.

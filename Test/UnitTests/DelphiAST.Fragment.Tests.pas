unit DelphiAST.Fragment.Tests;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}

interface
procedure RunFragmentTests;

implementation
uses Classes, SysUtils, DelphiAST, DelphiAST.Classes, DelphiAST.Consts,
  DelphiAST.TestSupport, DelphiAST.TestFramework, DelphiAST.Source,
  DelphiAST.Serialize.Binary, DelphiAST.Scopes, SimpleParser;

function Fragment(const Source: string; Kind: TPasFragmentKind): TSyntaxNode;
var Builder: TPasSyntaxTreeBuilder; Stream: TStringStream;
begin
  Builder := TPasSyntaxTreeBuilder.Create;
  {$IFDEF FPC}Stream := TStringStream.Create(Source);
  {$ELSE}Stream := TStringStream.Create(Source, TEncoding.UTF8);{$ENDIF}
  try
    Builder.InitDefinesDefinedByCompiler;
    Builder.FragmentKind := Kind;
    Result := Builder.Run(Stream, 'Anonymous.inc');
  finally Stream.Free; Builder.Free; end;
end;

procedure TestDeclarationsAndPhysicalRanges;
var Root, Node, CopyRoot: TSyntaxNode; Source: string; Text: UnicodeString;
begin
  Text := UnicodeString('const Caption = ''wide ') + #$D83D + #$DE00 + ''';' + #13#10 +
    'type TExample=record Value:Integer; end;' + #13#10 +
    'procedure Apply(Value:Integer);';
  {$IFDEF FPC}Source := UTF8Encode(Text);{$ELSE}Source := string(Text);{$ENDIF}
  Root := Fragment(Source, pfInterfaceDeclarations);
  try
    AssertEquals(Ord(ntUnknown), Ord(Root.Typ), 'Fragments do not invent a module');
    AssertEquals(Ord(srExact), Ord(Root.SourceRangeKind), 'Native fragment range is exact');
    Node := FindDescendant(Root, ntTypeDecl);
    AssertNotNil(Node, 'Record declaration retained');
    AssertTrue(Node.SelectionSpan.IsValid, 'Declaration has a physical selection');
    AssertEquals(Pos(UnicodeString('TExample'), Text)-1, Node.SelectionSpan.StartOffset, 'UTF-16 offset has no synthetic prefix');
    AssertEquals('TExample', string(Copy(Text, Node.SelectionSpan.StartOffset+1,
      Node.SelectionSpan.EndOffset-Node.SelectionSpan.StartOffset)), 'Selection slices the original text');
    CopyRoot := Root.Clone;
  finally Root.Free; end;
  try
    AssertEquals(Ord(srExact), Ord(CopyRoot.SourceRangeKind), 'Clone survives source builder');
    AssertEquals(Length(Text), CopyRoot.SourceSpans[High(CopyRoot.SourceSpans)].EndOffset,
      'Range ends at original UTF-16 input length');
  finally CopyRoot.Free; end;
end;

procedure TestImplementationAndStatements;
var Root: TSyntaxNode;
begin
  Root := Fragment('function Compute:Integer; begin Result:=7; end;', pfImplementationDeclarations);
  try AssertEquals(1, CountDescendants(Root, ntMethod), 'Implementation body retained');
  finally Root.Free; end;
  Root := Fragment('Notify(1); Value := 3', pfStatements);
  try AssertTrue(CountDescendants(Root, ntAssign)>0, 'Last statement needs no synthetic semicolon');
  finally Root.Free; end;
end;

procedure TestStrictBoundariesAndDefault;
var Root: TSyntaxNode; Rejected: Boolean; Kind: TPasFragmentKind;
begin
  Root := nil; Rejected := False;
  try Root := ParseSource('const Value=1;');
  except on E: ESyntaxTreeException do
    begin
      Rejected := True;
      AssertTrue(Pos('Expected unit, program', E.Message)>0,
        'Default parsing rejects the header before attempting fragment declarations');
    end;
  end;
  Root.Free;
  AssertTrue(Rejected, 'Default mode still requires a module');
  for Kind := pfInterfaceDeclarations to pfStatements do
  begin
    Root := nil; Rejected := False;
    try Root := Fragment('const Value=1; @@@', Kind);
    except on ESyntaxTreeException do Rejected := True; end;
    Root.Free;
    AssertTrue(Rejected, 'Unknown trailing tokens cannot be silently skipped');
  end;
  Root := nil; Rejected := False;
  try Root := Fragment('begin Notify(1);', pfStatements);
  except on ESyntaxTreeException do Rejected := True; end;
  Root.Free;
  AssertTrue(Rejected, 'Unclosed statement block is rejected');
end;

procedure TestMissingOperandsAndIdentifiers;
const Invalid: array[0..6] of string = (
  'Value:=;', 'Notify(+''x''+);', 'Value:=not;',
  'Notify(@);', 'Value.;', 'Notify(1,);', 'Value:=();');
var Root: TSyntaxNode; Rejected: Boolean; Source: string;
begin
  for Source in Invalid do
  begin
    Root := nil; Rejected := False;
    try Root := ParseSource('program Example; begin '+Source+' end.');
    except
      on E: ESyntaxTreeException do
      begin
        Rejected := True;
        AssertTrue(Pos('Unbalanced stack', E.Message)=0,
          'Invalid expressions report syntax errors, not AST stack failures');
      end;
    end;
    Root.Free;
    AssertTrue(Rejected, 'Missing expression operand or identifier is rejected');
  end;
  Root := ParseSource('program Example; begin Notify(); Notify(+1); Value:=not False; end.');
  Root.Free;
  Root := ParseSource('program Example; procedure Apply(var Value); begin '+
    'AnsiString(Value):=''x''; System.AnsiString(Value):=''y''; end; begin end.');
  Root.Free;
  Root := ParseSource('program Example; var Text:System.String; begin Text:=''x''; end.');
  Root.Free;
  Root := ParseSource('program Example; var I:Integer; begin '+
    'for I:=1 to 3 do; while False do; if True then else; '+
    'repeat if True then until True; try if True then except end; '+
    'if True then end.');
  Root.Free;
end;

procedure TestFragmentSerializationAndModes;
var Root, Restored: TSyntaxNode; Binary: TMemoryStream;
  Serializer: TBinarySerializer; Builder: TPasSyntaxTreeBuilder;
  Stream: TStringStream; Rejected: Boolean; Mode: TParseMode;
begin
  Root := Fragment('const FragmentValue=7;', pfInterfaceDeclarations);
  Binary := TMemoryStream.Create; Serializer := TBinarySerializer.Create;
  try
    AssertTrue(Serializer.Write(Binary, Root)); Binary.Position := 0; Restored := nil;
    AssertTrue(Serializer.Read(Binary, Restored));
    try
      AssertEquals(Ord(ntUnknown), Ord(Restored.Typ));
      AssertEquals(Root.SourceSpans[0].EndOffset, Restored.SourceSpans[0].EndOffset);
      AssertEquals(1, CountDescendants(Restored, ntConstant));
    finally Restored.Free; end;
  finally Serializer.Free; Binary.Free; Root.Free; end;
  Builder := TPasSyntaxTreeBuilder.Create;
  {$IFDEF FPC}Stream := TStringStream.Create('const FragmentValue=7;');
  {$ELSE}Stream := TStringStream.Create('const FragmentValue=7;', TEncoding.UTF8);{$ENDIF}
  try
    Builder.FragmentKind := pfInterfaceDeclarations;
    for Mode := pmInterfaceOnly to pmStopAfterImplementationUses do
    begin
      Builder.ParseMode := Mode; Root := nil; Rejected := False;
      try Root := Builder.Run(Stream, 'Anonymous.inc');
      except on EArgumentException do Rejected := True; end;
      Root.Free;
      AssertTrue(Rejected, 'Partial module modes cannot silently truncate a fragment');
    end;
    Builder.ParseMode := pmFull; Root := Builder.Run(Stream, 'Anonymous.inc'); Root.Free;
  finally Stream.Free; Builder.Free; end;
end;

procedure TestTypedConstantOwnership;
var Source: string; Root, Cloned, Restored: TSyntaxNode; Binary: TMemoryStream;
  Serializer: TBinarySerializer; I: Integer;
  procedure CheckParents(Node: TSyntaxNode);
  var Child: TSyntaxNode;
  begin
    for Child in Node.ChildNodes do
    begin
      AssertTrue(Child.ParentNode=Node, 'Transferred constant subtrees have a live owner');
      CheckParents(Child);
    end;
  end;
begin
  Source := 'const Values:array[0..1999] of Integer=(';
  for I := 0 to 1999 do
  begin if I>0 then Source:=Source+','; Source:=Source+IntToStr(I); end;
  Source := Source+'); const Pair:record Left,Right:Integer;end=(Left:1;Right:2);';
  Root := Fragment(Source, pfInterfaceDeclarations);
  try
    CheckParents(Root);
    AssertTrue(CountDescendants(Root,ntLiteral)>=2000);
    Cloned := Root.Clone;
  finally Root.Free; end;
  Binary:=TMemoryStream.Create; Serializer:=TBinarySerializer.Create;
  try
    CheckParents(Cloned);
    AssertTrue(Serializer.Write(Binary,Cloned)); Binary.Position:=0; Restored:=nil;
    AssertTrue(Serializer.Read(Binary,Restored));
    try
      CheckParents(Restored);
      AssertEquals(CountDescendants(Cloned,ntLiteral),CountDescendants(Restored,ntLiteral));
      AssertEquals(Length(Source),Restored.SourceSpans[0].EndOffset);
    finally Restored.Free; end;
  finally Serializer.Free; Binary.Free; Cloned.Free; end;
end;

procedure TestDeepExpressionGraph;
var Source: string; Root, Cloned, Restored: TSyntaxNode; Graph: TScopeGraph;
  Binary: TMemoryStream; Serializer: TBinarySerializer; I: Integer;
begin
  Source:='library Example; const Combined=';
  for I:=0 to 5000 do
  begin if I>0 then Source:=Source+'+'+#13#10; Source:=Source+'''x'''; end;
  Source:=Source+'; end.';
  Root:=ParseSource(Source);
  try
    Graph:=TScopeGraph.Create(Root);
    try
      AssertEquals(1,Length(Graph.Declarations));
      AssertEquals('Combined',Graph.Declarations[0].Name);
    finally Graph.Free; end;
    Cloned:=Root.Clone;
  finally Root.Free; end;
  Binary:=TMemoryStream.Create; Serializer:=TBinarySerializer.Create;
  try
    AssertTrue(Serializer.Write(Binary,Cloned)); Binary.Position:=0; Restored:=nil;
    AssertTrue(Serializer.Read(Binary,Restored));
    try AssertEquals(Length(Source),Restored.SourceSpans[0].EndOffset);
    finally Restored.Free; end;
  finally Serializer.Free; Binary.Free; Cloned.Free; end;
end;

procedure TestExportedClassMethod;
var Root: TSyntaxNode;
begin
  Root:=ParseSource('unit Example; interface type TExample=class '+
    'procedure Apply; export; end; implementation '+
    'procedure TExample.Apply; begin end; end.');
  try
    AssertEquals(2,CountDescendants(Root,ntMethod),
      'Compiler-supported export directive retains declaration and implementation');
    AssertEquals(Ord(srExact),Ord(Root.SourceRangeKind));
  finally Root.Free; end;
end;

procedure TestMalformedLiteralAndExpressionShapes;
const Invalid: array[0..4] of string = ('#', '#$', '#&101', '#%101', '''x'' Unknown');
var Root: TSyntaxNode; Rejected: Boolean; Value: string;
begin
  for Value in Invalid do
  begin
    Root:=nil; Rejected:=False;
    try Root:=ParseSource('program Example; const Value='+Value+'; begin end.');
    except on E: ESyntaxTreeException do
      begin
        Rejected:=True;
        AssertTrue(Pos('Assertion',E.Message)=0,'Malformed input reports source syntax');
        AssertTrue(Pos('Unbalanced stack',E.Message)=0,'Expression arity is validated');
      end;
    end;
    Root.Free; AssertTrue(Rejected);
  end;
  Root:=ParseSource('program Example; const Value=''a''#13#$0A''b''; begin end.');
  Root.Free;
  Root:=ParseSource('program Example; var Value:Integer; begin '+
    'Value:=(function:Integer begin Result:=7; end()); end.');
  try AssertEquals(1,CountDescendants(Root,ntAnonymousMethod),
    'Empty postfix invocation remains distinct from an empty grouped expression');
  finally Root.Free; end;
end;

procedure TestObjectConstantsAndNestedTypes;
var Root: TSyntaxNode; Graph: TScopeGraph;
begin
  Root:=ParseSource('program Example; type TBase=object Base:Integer; end; '+
    'TExample=object(TBase) private const Flag=1; public '+
    'type TNested=record Value:Integer; end; public Item:TNested; '+
    'procedure Apply; function ReadValue:Integer; property Value:Integer read ReadValue; '+
    'class function DefaultValue:Integer; static; class var Shared:Integer; '+
    'end; procedure TExample.Apply; begin Item.Value:=Flag; end; '+
    'function TExample.ReadValue:Integer; begin Result:=Item.Value; end; '+
    'class function TExample.DefaultValue:Integer; begin Result:=1; end; begin end.');
  try
    AssertEquals(1,CountDescendants(Root,ntConstant),'Object member constant is retained');
    AssertEquals(3,CountDescendants(Root,ntTypeDecl),'Nested type stays in its object');
    AssertEquals(6,CountDescendants(Root,ntMethod),'Object methods and bodies are retained');
    AssertEquals(1,CountDescendants(Root,ntProperty),'Object property is retained');
    Graph:=TScopeGraph.Create(Root,'');
    try AssertTrue(Length(Graph.Declarations)>0,'Object members build a portable graph');
    finally Graph.Free; end;
  finally Root.Free; end;
end;

procedure TestContextualSealed;
var Root: TSyntaxNode;
begin
  Root:=ParseSource('program Example; type TExample=record Sealed:Boolean; end; '+
    'TClosed=class sealed end; TValues=class public const Sealed=1; end; '+
    'TShared=class class var Sealed:Integer; end; var Value:TExample; Sealed:Integer; '+
    'begin Value.Sealed:=True; Sealed:=1; end.');
  try
    AssertEquals(2,CountDescendants(Root,ntAssign),'Contextual names retain implementation');
    AssertEquals(4,CountDescendants(Root,ntTypeDecl),'Sealed class modifier still parses');
    AssertEquals(2,CountDescendants(Root,ntField),'Contextual field declarations retained');
    AssertEquals(1,CountDescendants(Root,ntConstant),'Contextual member constant retained');
  finally Root.Free; end;
end;

procedure TestEmptyTypedRecordInitializer;
var Root, CopyRoot: TSyntaxNode;
begin
  Root:=ParseSource('program Example; type TEmpty=record end; '+
    'const Value:TEmpty=(); begin end.');
  try
    AssertEquals(1,CountDescendants(Root,ntRecordConstant),'Empty typed record has an initializer node');
    CopyRoot:=Root.Clone;
    try AssertEquals(1,CountDescendants(CopyRoot,ntRecordConstant));
    finally CopyRoot.Free; end;
  finally Root.Free; end;
end;

procedure RunFragmentTests;
begin
  RunTest('Grammar.EmptyTypedRecordInitializer', TestEmptyTypedRecordInitializer);
  RunTest('Grammar.ContextualSealed', TestContextualSealed);
  RunTest('Grammar.ObjectConstantsNestedTypes', TestObjectConstantsAndNestedTypes);
  RunTest('Fragments.DeclarationsPhysicalUtf16', TestDeclarationsAndPhysicalRanges);
  RunTest('Fragments.ImplementationsStatements', TestImplementationAndStatements);
  RunTest('Fragments.StrictBoundariesDefault', TestStrictBoundariesAndDefault);
  RunTest('Grammar.MissingOperandsIdentifiers', TestMissingOperandsAndIdentifiers);
  RunTest('Fragments.SerializationAndModes', TestFragmentSerializationAndModes);
  RunTest('Memory.TypedConstantOwnership', TestTypedConstantOwnership);
  RunTest('Scopes.DeepExpressionGraph', TestDeepExpressionGraph);
  RunTest('Grammar.ExportedClassMethod', TestExportedClassMethod);
  RunTest('Grammar.LiteralAndExpressionShapes', TestMalformedLiteralAndExpressionShapes);
end;
end.

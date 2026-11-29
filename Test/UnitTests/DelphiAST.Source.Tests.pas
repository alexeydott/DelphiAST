unit DelphiAST.Source.Tests;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}

interface
procedure RunSourceTests;

implementation

uses Classes, SysUtils, DelphiAST, DelphiAST.Source, DelphiAST.Classes,
  DelphiAST.Consts, DelphiAST.Serialize.Binary, DelphiAST.TestFramework, SimpleParser.Lexer.Types,
  DelphiAST.Writer, SimpleParser, DelphiAST.TestSupport;

type
  TIncludes = class(TInterfacedObject, IIncludeHandler)
    function GetIncludeFileContent(const ParentFileName, IncludeName: string;
      out Content, FileName: string): Boolean;
  end;

function TIncludes.GetIncludeFileContent(const ParentFileName, IncludeName: string;
  out Content, FileName: string): Boolean;
begin
  FileName:=IncludeName; Result:=True;
  if IncludeName='next.inc' then Content:='TSecond = class end;'
  else if IncludeName='body.inc' then Content:='class'+#10+'{$I fields.inc}'+#10+'end'
  else if IncludeName='fields.inc' then Content:='FValue: Integer;'
  else if IncludeName='empty.inc' then Content:=''
  else if IncludeName='repeat.inc' then Content:='const Repeated = 1;'
  else if IncludeName='self.inc' then Content:='{$I self.inc}'
  else if IncludeName='cycle-a.inc' then Content:='{$I cycle-b.inc}'
  else if IncludeName='cycle-b.inc' then Content:='{$I cycle-a.inc}'
  else if IncludeName='guarded.inc' then
    Content:='{$IFNDEF INCLUDED}{$DEFINE INCLUDED}{$I guarded.inc}const Guarded = 1;{$ENDIF}'
  else Result:=False;
end;

function Parse(Builder: TPasSyntaxTreeBuilder; const Text: string): TSyntaxNode; forward;

procedure TestBoundedIncludeNesting;
const RecursiveNames: array[0..1] of string = ('self.inc', 'cycle-a.inc');
var Builder: TPasSyntaxTreeBuilder; Root: TSyntaxNode;
  IncludeName: string; Rejected: Boolean;
begin
  Builder := TPasSyntaxTreeBuilder.Create;
  try
    Builder.IncludeHandler := TIncludes.Create;
    for IncludeName in RecursiveNames do
    begin
      Rejected := False;
      Root := nil;
      try
        Root := Parse(Builder, 'unit Example; interface {$I ' + IncludeName + '} implementation end.');
      except on E: Exception do
        begin Rejected := True; AssertContains('Include nesting limit', E.Message); end;
      end;
      Root.Free;
      AssertTrue(Rejected, 'Recursive includes must fail within a bounded stack');
    end;
    Root := Parse(Builder, 'unit Example; interface {$I guarded.inc} implementation end.');
    try AssertEquals(1, CountDescendants(Root, ntConstant), 'Guarded self-inclusion remains legal');
    finally Root.Free; end;
    Builder.UseDefines := False;
    Rejected := False;
    try
      Root := Parse(Builder, 'unit Example; interface {$I guarded.inc} implementation end.');
      Root.Free;
    except on E: Exception do
      begin Rejected := True; AssertContains('Recursive include', E.Message); end;
    end;
    AssertTrue(Rejected, 'Recovery without defines must also bound include expansion');
    Builder.UseDefines := True;
    Root := Parse(Builder, 'unit Example; interface implementation end.');
    Root.Free;
  finally Builder.Free; end;
end;

function Parse(Builder: TPasSyntaxTreeBuilder; const Text: string): TSyntaxNode;
var Stream: TStringStream;
begin
  {$IFDEF FPC}Stream:=TStringStream.Create(Text);
  {$ELSE}Stream:=TStringStream.Create(Text,TEncoding.UTF8);{$ENDIF}
  try Result:=Builder.Run(Stream,'root.pas'); finally Stream.Free; end;
end;

function Find(Node: TSyntaxNode; Typ: TSyntaxNodeType; const Name: string): TSyntaxNode;
var Child: TSyntaxNode;
begin
  Result:=nil;
  if Node.Typ=Typ then
  begin
    if SameText(Node.GetAttribute(anName),Name) then Exit(Node);
    Child:=Node.FindNode(ntName);
    if Assigned(Child) and SameText(Child.GetAttribute(anName),Name) then Exit(Node);
  end;
  for Child in Node.ChildNodes do
  begin Result:=Find(Child,Typ,Name); if Assigned(Result) then Exit; end;
end;

function U16(const Text: string): UnicodeString;
begin {$IFDEF FPC}Result:=UTF8Decode(Text);{$ELSE}Result:=Text;{$ENDIF} end;

function Native(const Text: UnicodeString): string;
{$IFDEF FPC}var Bytes:UTF8String;{$ENDIF}
begin
  {$IFDEF FPC}Bytes:=UTF8Encode(Text);SetString(Result,PAnsiChar(Bytes),Length(Bytes));
  {$ELSE}Result:=Text;{$ENDIF}
end;

function Slice(Node: TSyntaxNode; const Text: string): string;
var Spans: TSourceSpans;
begin
  AssertNotNil(Node); Spans:=Node.SourceSpans;
  AssertEquals(1,Length(Spans),'Expected one physical source segment');
  AssertTrue(Spans[0].IsValid);
  Result:=Native(Copy(U16(Text),Spans[0].StartOffset+1,Spans[0].EndOffset-Spans[0].StartOffset));
end;

procedure TestTokenAndDeclarationRanges;
const Text='unit Ranges; interface const A = 1; B = 2; type TItem = record X: Integer; end; implementation end.';
var Builder: TPasSyntaxTreeBuilder; Root, Node: TSyntaxNode;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  try
    Root:=Parse(Builder,Text);
    try
      Node:=Find(Root,ntConstant,'A');
      AssertEquals('A = 1;',Slice(Node,Text));
      AssertEquals('TItem = record X: Integer; end;',Slice(Find(Root,ntTypeDecl,'TItem'),Text));
      AssertEquals('X: Integer;',Slice(Find(Root,ntField,'X'),Text));
      AssertEquals(Text,Slice(Root,Text));
      AssertEquals('A',Native(Copy(U16(Text),Node.SelectionSpan.StartOffset+1,
        Node.SelectionSpan.EndOffset-Node.SelectionSpan.StartOffset)));
    finally Root.Free; end;
  finally Builder.Free; end;
end;

procedure TestImplementationRanges;
const Body='procedure Work; var Value: Integer; begin Value := (1 + 2); end;';
  Text='unit Ranges; interface implementation '+Body+' end.';
var Builder: TPasSyntaxTreeBuilder; Root, Method: TSyntaxNode;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  try
    Root:=Parse(Builder,Text);
    try
      Method:=Find(Root,ntMethod,'Work');
      AssertEquals(Body,Slice(Method,Text));
      AssertEquals('Work',Native(Copy(U16(Text),Method.SelectionSpan.StartOffset+1,
        Method.SelectionSpan.EndOffset-Method.SelectionSpan.StartOffset)));
      AssertEquals('Value: Integer;',Slice(Find(Method,ntVariable,'Value'),Text));
      AssertEquals(Ord(srExact),Ord(Method.SourceRangeKind));
    finally Root.Free; end;
  finally Builder.Free; end;
end;

procedure TestLookaheadAndIncludes;
const Text='unit Ranges; interface type TFirst = class end; {$I next.inc} implementation end.';
var Builder: TPasSyntaxTreeBuilder; Root, Node: TSyntaxNode;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  try
    Builder.IncludeHandler:=TIncludes.Create;
    Root:=Parse(Builder,Text);
    try
      AssertEquals('TFirst = class end;',Slice(Find(Root,ntTypeDecl,'TFirst'),Text));
      Node:=Find(Root,ntTypeDecl,'TSecond');
      AssertEquals('TSecond = class end;',Slice(Node,'TSecond = class end;'));
      AssertEquals('next.inc',Node.SourceSpans[0].FileName);
      AssertEquals('root.pas',Find(Root,ntTypeDecl,'TFirst').SourceSpans[0].FileName);
    finally Root.Free; end;
  finally Builder.Free; end;
end;

procedure TestNestedPhysicalSegments;
const Text='unit Ranges; interface type TAcross = {$I body.inc}; implementation end.';
var Builder: TPasSyntaxTreeBuilder; Root, Node: TSyntaxNode; Spans: TSourceSpans;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  try
    Builder.IncludeHandler:=TIncludes.Create;
    Root:=Parse(Builder,Text);
    try
      Node:=Find(Root,ntTypeDecl,'TAcross'); AssertNotNil(Node); Spans:=Node.SourceSpans;
      AssertEquals(5,Length(Spans));
      AssertEquals('root.pas',Spans[0].FileName);
      AssertEquals('body.inc',Spans[1].FileName);
      AssertEquals('fields.inc',Spans[2].FileName);
      AssertEquals('body.inc',Spans[3].FileName);
      AssertEquals('root.pas',Spans[4].FileName);
      AssertEquals(1,Spans[0].SourceId); AssertEquals(2,Spans[1].SourceId);
      AssertEquals(3,Spans[2].SourceId);
      AssertEquals(Length('FValue: Integer;'),Spans[2].EndOffset);
      AssertEquals('FValue: Integer;',Slice(Find(Root,ntField,'FValue'),'FValue: Integer;'));
    finally Root.Free; end;
  finally Builder.Free; end;
end;

procedure TestUTF16AndLineEndings;
var Builder: TPasSyntaxTreeBuilder; Root, Node: TSyntaxNode; Text: UnicodeString;
  Span: TSourceSpan; Bytes: TBytes; Stream: TMemoryStream; EncodedStream: TStringStream;
begin
  Text:='unit UnicodeRanges;'+#13#10+'interface'+#13+'{'+#$D83D#$DE00+'} const A = '+#39+#$D83D#$DE00+#39+';'+#10+'implementation end.';
  Builder:=TPasSyntaxTreeBuilder.Create;
  try
    Root:=Parse(Builder,Native(Text));
    try
      Node:=Find(Root,ntConstant,'A'); AssertNotNil(Node); Span:=Node.SourceSpans[0];
      AssertEquals(2,Span.StartLine); AssertEquals(11,Span.StartCharacter);
      AssertEquals(Pos(UnicodeString('A ='),Text)-1,Span.StartOffset);
      AssertEquals(Native('A = '+#39+#$D83D#$DE00+#39+';'),Slice(Node,Native(Text)));
    finally Root.Free; end;
    EncodedStream:=TStringStream.Create('',TEncoding.Unicode);
    try
      Bytes:=TEncoding.Unicode.GetBytes(Text);
      EncodedStream.WriteBuffer(Bytes[0],Length(Bytes)); EncodedStream.Position:=0;
      Root:=Builder.Run(EncodedStream,'unicode-stream.pas');
      try AssertEquals(Length(Text),Root.SourceSpans[0].EndOffset); finally Root.Free; end;
    finally EncodedStream.Free; end;
    Bytes:=TEncoding.Unicode.GetPreamble + TEncoding.Unicode.GetBytes(Text);
    Stream:=TMemoryStream.Create;
    try
      Stream.WriteBuffer(Bytes[0],Length(Bytes)); Stream.Position:=0;
      Root:=Builder.Run(Stream,'unicode.pas');
      try
        AssertEquals(Length(Text),Root.SourceSpans[0].EndOffset);
        AssertEquals(2,Find(Root,ntConstant,'A').SourceSpans[0].StartLine);
      finally Root.Free; end;
    finally Stream.Free; end;
  finally Builder.Free; end;
end;

procedure SameRanges(A,B: TSyntaxNode);
var X,Y: TSourceSpans; I: Integer;
begin
  AssertEquals(A.FileName,B.FileName); AssertEquals(Ord(A.SourceRangeKind),Ord(B.SourceRangeKind));
  X:=A.SourceSpans; Y:=B.SourceSpans; AssertEquals(Length(X),Length(Y));
  for I:=0 to High(X) do
  begin
    AssertEquals(X[I].FileName,Y[I].FileName); AssertEquals(X[I].SourceId,Y[I].SourceId);
    AssertEquals(X[I].StartOffset,Y[I].StartOffset); AssertEquals(X[I].EndOffset,Y[I].EndOffset);
    AssertEquals(X[I].StartLine,Y[I].StartLine); AssertEquals(X[I].StartCharacter,Y[I].StartCharacter);
    AssertEquals(X[I].EndLine,Y[I].EndLine); AssertEquals(X[I].EndCharacter,Y[I].EndCharacter);
    AssertEquals(X[I].StartSequence,Y[I].StartSequence); AssertEquals(X[I].EndSequence,Y[I].EndSequence);
  end;
  AssertEquals(A.SelectionSpan.StartOffset,B.SelectionSpan.StartOffset);
  AssertEquals(A.ChildCount,B.ChildCount);
  for I:=0 to Integer(A.ChildCount)-1 do SameRanges(A.ChildNode[I],B.ChildNode[I]);
end;

procedure TestCloneBinaryAndReuse;
var Builder: TPasSyntaxTreeBuilder; Root, Cloned, Restored, Other: TSyntaxNode;
  Serializer: TBinarySerializer; Stream, Truncated: TMemoryStream; Spans: TSourceSpans; I: Integer;
begin
  Builder:=TPasSyntaxTreeBuilder.Create; Serializer:=TBinarySerializer.Create;
  Stream:=TMemoryStream.Create; Truncated:=TMemoryStream.Create;
  try
    Builder.IncludeHandler:=TIncludes.Create;
    Root:=Parse(Builder,'unit Ranges; interface type TAcross = {$I body.inc}; implementation end.');
    try
      Cloned:=Root.Clone;
      try SameRanges(Root,Cloned); finally Cloned.Free; end;
      Spans:=Root.SourceSpans; Spans[0].FileName:='mutated';
      AssertEquals('root.pas',Root.SourceSpans[0].FileName);
      AssertTrue(Serializer.Write(Stream,Root)); Stream.Position:=0; Restored:=nil;
      AssertTrue(Serializer.Read(Stream,Restored));
      try SameRanges(Root,Restored); finally Restored.Free; end;
      for I:=0 to Integer(Stream.Size)-1 do
      begin
        Truncated.Clear; Truncated.WriteBuffer(Stream.Memory^,I); Truncated.Position:=0;
        Restored:=nil; AssertFalse(Serializer.Read(Truncated,Restored)); AssertTrue(Restored=nil);
      end;
      Other:=Parse(Builder,'unit Other; interface const OtherValue = 1; implementation end.');
      try AssertEquals('OtherValue = 1;',Slice(Find(Other,ntConstant,'OtherValue'),
        'unit Other; interface const OtherValue = 1; implementation end.'));
      finally Other.Free; end;
      AssertEquals('root.pas',Root.SourceSpans[0].FileName);
    finally Root.Free; end;
  finally Truncated.Free; Stream.Free; Serializer.Free; Builder.Free; end;
end;

procedure TestDeclarationsSelectionAndXML;
const Text='unit Ranges; interface type TItem = class private FValue: Integer; public '+
  'constructor Create; destructor Destroy; override; property Value: Integer read FValue; end; '+
  'var V, W: Integer; implementation end.';
var Builder: TPasSyntaxTreeBuilder; Root, Node: TSyntaxNode; XML: string;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  try
    Root:=Parse(Builder,Text);
    try
      Node:=Find(Root,ntMethod,'Create'); AssertNotNil(Node);
      AssertEquals('Create',Native(Copy(U16(Text),Node.SelectionSpan.StartOffset+1,
        Node.SelectionSpan.EndOffset-Node.SelectionSpan.StartOffset)));
      Node:=Find(Root,ntMethod,'Destroy'); AssertNotNil(Node);
      AssertEquals('Destroy',Native(Copy(U16(Text),Node.SelectionSpan.StartOffset+1,
        Node.SelectionSpan.EndOffset-Node.SelectionSpan.StartOffset)));
      Node:=Find(Root,ntProperty,'Value'); AssertNotNil(Node);
      AssertEquals('Value',Native(Copy(U16(Text),Node.SelectionSpan.StartOffset+1,
        Node.SelectionSpan.EndOffset-Node.SelectionSpan.StartOffset)));
      AssertEquals('V, W: Integer;',Slice(Find(Root,ntVariable,'V'),Text));
      AssertEquals('V, W: Integer;',Slice(Find(Root,ntVariable,'W'),Text));
      XML:=TSyntaxTreeWriter.ToXML(Root,False,False);
      AssertEquals(0,Pos('<SOURCE_SPAN',XML));
      XML:=TSyntaxTreeWriter.ToXML(Root,False,False,True);
      AssertTrue(Pos('<SOURCE_SPAN',XML)>0); AssertTrue(Pos('<SELECTION_SPAN',XML)>0);
    finally Root.Free; end;
  finally Builder.Free; end;
end;

procedure TestEmptyRepeatedAndPartialSources;
var Builder: TPasSyntaxTreeBuilder; Root: TSyntaxNode; Spans: TSourceSpans;
  Empty, Repeated: Integer; Span: TSourceSpan; Failed: Boolean;
begin
  Builder:=TPasSyntaxTreeBuilder.Create;
  try
    Builder.IncludeHandler:=TIncludes.Create;
    Root:=Parse(Builder,'{$I empty.inc}unit Ranges; interface {$I repeat.inc}{$I repeat.inc} implementation end.');
    try
      Empty:=0; Repeated:=0; Spans:=Root.SourceSpans;
      for Span in Spans do
      begin
        if Span.FileName='empty.inc' then
        begin Inc(Empty); AssertEquals(0,Span.StartOffset); AssertEquals(0,Span.EndOffset); end;
        if Span.FileName='repeat.inc' then Inc(Repeated);
      end;
      AssertEquals(1,Empty); AssertEquals(2,Repeated);
    finally Root.Free; end;
    Builder.InterfaceOnly:=True;
    Root:=Parse(Builder,'unit Ranges; interface const A = 1; implementation procedure Broken(');
    try
      AssertEquals(Ord(srPartial),Ord(Root.SourceRangeKind));
      AssertEquals(Ord(srExact),Ord(Find(Root,ntConstant,'A').SourceRangeKind));
    finally Root.Free; end;
    Builder.InterfaceOnly:=False; Root:=nil; Failed:=False;
    try Root:=Parse(Builder,'unit Ranges; interface implementation procedure Broken(');
    except on E: ESyntaxTreeException do begin Root:=E.SyntaxTree; E.SyntaxTree:=nil; Failed:=True; end; end;
    try AssertTrue(Failed); AssertNotNil(Root); AssertEquals(Ord(srPartial),Ord(Root.SourceRangeKind));
    finally Root.Free; end;
  finally Builder.Free; end;
end;

procedure TestStaticFileAndUnicodeIdentity;
var Builder: TPasSyntaxTreeBuilder; Root, Restored: TSyntaxNode; Stream: TStringStream;
  Binary: TMemoryStream; Serializer: TBinarySerializer; FileName, Name: string;
begin
  FileName:=IncludeTrailingPathDelimiter(ResolveSnippetPath)+'targetcompilerversion.pas';
  Root:=TPasSyntaxTreeBuilder.Run(FileName);
  try
    AssertEquals(Length(U16(ReadSourceFile(FileName))),Root.SourceSpans[0].EndOffset);
  finally Root.Free; end;
  Name:=Native(UnicodeString('snapshot/')+#$0416+#$D83D#$DE00+'.pas');
  Builder:=TPasSyntaxTreeBuilder.Create; Binary:=TMemoryStream.Create;
  Serializer:=TBinarySerializer.Create;
  {$IFDEF FPC}Stream:=TStringStream.Create('unit Ranges; interface implementation end.');
  {$ELSE}Stream:=TStringStream.Create('unit Ranges; interface implementation end.',TEncoding.UTF8);{$ENDIF}
  try
    Root:=Builder.Run(Stream,Name);
    try
      AssertEquals(Name,Root.SourceSpans[0].FileName);
      AssertTrue(Serializer.Write(Binary,Root)); Binary.Position:=0; Restored:=nil;
      AssertTrue(Serializer.Read(Binary,Restored));
      try SameRanges(Root,Restored); finally Restored.Free; end;
    finally Root.Free; end;
  finally Stream.Free; Serializer.Free; Binary.Free; Builder.Free; end;
end;

procedure RunSourceTests;
begin
  RunTest('Source.BoundedIncludeNesting',TestBoundedIncludeNesting);
  RunTest('Source.TokenAndDeclarationRanges',TestTokenAndDeclarationRanges);
  RunTest('Source.ImplementationRanges',TestImplementationRanges);
  RunTest('Source.LookaheadAndIncludes',TestLookaheadAndIncludes);
  RunTest('Source.NestedPhysicalSegments',TestNestedPhysicalSegments);
  RunTest('Source.UTF16AndLineEndings',TestUTF16AndLineEndings);
  RunTest('Source.CloneBinaryAndReuse',TestCloneBinaryAndReuse);
  RunTest('Source.DeclarationsSelectionAndXML',TestDeclarationsSelectionAndXML);
  RunTest('Source.EmptyRepeatedAndPartialSources',TestEmptyRepeatedAndPartialSources);
  RunTest('Source.StaticFileAndUnicodeIdentity',TestStaticFileAndUnicodeIdentity);
end;

end.

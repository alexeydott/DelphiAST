unit DelphiAST.ContextCoverage.Tests;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}

interface
procedure RunContextCoverageTests;

implementation
uses SysUtils, DelphiAST, DelphiAST.Classes, DelphiAST.Consts,
  DelphiAST.TestSupport, DelphiAST.TestFramework;

procedure TestReferenceTypeNames;
var Root: TSyntaxNode;
begin
  Root:=ParseSource('program Example; type Reference=LongInt; '+
    'TStrong=type Reference; TAlias=Reference; '+
    'TCallback=reference to procedure; var Value:Reference; begin Value:=1; end.');
  try
    AssertEquals(4,CountDescendants(Root,ntTypeDecl));
    AssertEquals(1,CountDescendants(Root,ntAnonymousMethodType),
      'Only reference followed by to introduces an anonymous method type');
    AssertEquals(1,CountDescendants(Root,ntAssign),'Implementation remains complete');
  finally Root.Free; end;
end;

procedure TestObjectInstanceVarSection;
var Root: TSyntaxNode;
begin
  Root:=ParseSource('program Example; type TExample=object '+
    'var Value:Integer; public var Other:Integer; '+
    'procedure Apply; end; procedure TExample.Apply; '+
    'begin Value:=Other; end; begin end.');
  try
    AssertEquals(2,CountDescendants(Root,ntField));
    AssertEquals(2,CountDescendants(Root,ntMethod));
    AssertEquals(1,CountDescendants(Root,ntAssign));
  finally Root.Free; end;
end;

procedure TestInlineOrdinalVariantTags;
var Root, Tag, TypeNode, Cloned: TSyntaxNode; Source: string;
begin
  Source:='program Example; type TExample=record '+
    'case Kind:(First,Second) of First:(Value:Integer); end; begin end.';
  Root:=ParseSource(Source);
  try
    Tag:=FindDescendant(Root,ntVariantTag);
    AssertNotNil(Tag);
    AssertEquals('Kind',Tag.GetAttribute(anName));
    AssertEquals('enum',Tag.GetAttribute(anType));
    TypeNode:=Tag.FindNode(ntType);
    AssertNotNil(TypeNode,'Inline discriminator type must not be discarded');
    AssertEquals(2,TypeNode.ChildCount);
    AssertEquals('Kind',Copy(Source,Tag.SelectionSpan.StartOffset+1,
      Tag.SelectionSpan.EndOffset-Tag.SelectionSpan.StartOffset));
    Cloned:=Root.Clone;
    try AssertNotNil(FindDescendant(Cloned,ntVariantTag).FindNode(ntType));
    finally Cloned.Free; end;
  finally Root.Free; end;
  Root:=ParseSource('program Example; type TExample=record '+
    'case Kind:0..1 of 0:(Value:Integer); end; begin end.');
  try
    Tag:=FindDescendant(Root,ntVariantTag);
    AssertEquals('subrange',Tag.GetAttribute(anType));
    AssertNotNil(Tag.FindNode(ntType));
  finally Root.Free; end;
end;

procedure TestObjectReintroducedConstructor;
var Root: TSyntaxNode;
begin
  Root:=ParseSource('program Example; type TBase=object constructor Create; end; '+
    'TChild=object(TBase) constructor Create(Value:Integer); reintroduce; end; '+
    'constructor TBase.Create; begin end; '+
    'constructor TChild.Create(Value:Integer); begin end; begin end.');
  try AssertEquals(4,CountDescendants(Root,ntMethod));
  finally Root.Free; end;
end;

procedure TestStringAliasesAsNames;
var Root: TSyntaxNode;
begin
  Root:=ParseSource('program Example; procedure Apply(AnsiString,UnicodeString:Integer); '+
    'begin end; var UnicodeString,AnsiString:Integer; '+
    'Text:System.UnicodeString; Bytes:System.AnsiString; '+
    'begin UnicodeString:=1; AnsiString:=UnicodeString; '+
    'Text:=System.UnicodeString(''x''); Bytes:=System.AnsiString(Text); end.');
  try
    AssertEquals(2,CountDescendants(Root,ntParameter));
    AssertEquals(4,CountDescendants(Root,ntAssign));
  finally Root.Free; end;
end;

procedure RunContextCoverageTests;
begin
  RunTest('Context.StringAliasesAsNames',TestStringAliasesAsNames);
  RunTest('Context.InlineOrdinalVariantTags',TestInlineOrdinalVariantTags);
  RunTest('Context.ObjectReintroducedConstructor',TestObjectReintroducedConstructor);
  RunTest('Context.ReferenceTypeNames',TestReferenceTypeNames);
  RunTest('Context.ObjectInstanceVarSection',TestObjectInstanceVarSection);
end;
end.

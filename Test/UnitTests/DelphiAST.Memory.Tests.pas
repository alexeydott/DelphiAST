unit DelphiAST.Memory.Tests;
{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}
interface
procedure RunMemoryTests;
implementation
uses Classes, SysUtils, DelphiAST, DelphiAST.Classes, DelphiAST.Consts, DelphiAST.Source,
  DelphiAST.StringPool, DelphiAST.Context, DelphiAST.Scopes, DelphiAST.Serialize.Binary,
  DelphiAST.TestFramework;

function Parse(Builder: TPasSyntaxTreeBuilder; const Text: string): TSyntaxNode;
var Stream: TStringStream;
begin
  {$IFDEF FPC}Stream:=TStringStream.Create(Text);
  {$ELSE}Stream:=TStringStream.Create(Text,TEncoding.UTF8);{$ENDIF}
  try Result:=Builder.Run(Stream,'anonymous.pas'); finally Stream.Free; end;
end;

function BytesOf(Root: TSyntaxNode): TBytes;
var Serializer: TBinarySerializer; Stream: TMemoryStream;
begin
  Serializer:=TBinarySerializer.Create; Stream:=TMemoryStream.Create;
  try
    AssertTrue(Serializer.Write(Stream,Root)); SetLength(Result,Stream.Size);
    if Stream.Size>0 then Move(Stream.Memory^,Result[0],Stream.Size);
  finally Stream.Free; Serializer.Free; end;
end;

procedure TestBoundedExactPool;
var Pool: TBoundedStringPool; A,B,C,Source: string; I: Integer; Invalid: Boolean;
begin
  Pool:=TBoundedStringPool.Create(512);
  try
    Source:='SameValue'; UniqueString(Source);
    A:=Pool.Intern(Source); B:=Pool.Intern(Copy(Source+'!',1,9));
    AssertTrue(Pointer(A)=Pointer(B),'Dynamic strings share canonical storage');
    C:=Pool.Intern('samevalue'); AssertEquals('samevalue',C);
    A[1]:='X'; AssertEquals('SameValue',B); AssertEquals('SameValue',Pool.Intern('SameValue'));
    for I:=1 to 5000 do Pool.Intern('Unique'+IntToStr(I));
    AssertTrue(Pool.Statistics.PeakEstimatedBytes<=512);
    AssertTrue(Pool.Statistics.Entries<=4096); AssertTrue(Pool.Statistics.Hits>0);
    Pool.Release; AssertEquals(0,Pool.Statistics.Entries); AssertEquals(0,Pool.Statistics.EstimatedBytes);
    AssertEquals('SameValue',B);
    Pool.Budget:=0; C:=Pool.Intern('Disabled'); AssertEquals('Disabled',C);
    AssertEquals(0,Pool.Statistics.Entries);
    Invalid:=False; try Pool.Budget:=-1; except on E: EArgumentOutOfRangeException do Invalid:=True; end;
    AssertTrue(Invalid);
  finally Pool.Free; end;
  AssertEquals('SameValue',B);
end;

procedure TestTreeOwnershipAndWireEquality;
const Text='unit Example; interface type TItem = class FName: string; FOther: string; '+
  'procedure Work(const Value: string); end; implementation procedure TItem.Work(const Value: string); '+
  'var Local: string; begin Local := Value; end; end.';
var Builder: TPasSyntaxTreeBuilder; First, Other, Cloned: TSyntaxNode; Before, After: TBytes;
  Graph: TScopeGraph; Spans: TSourceSpans;
begin
  Builder:=TPasSyntaxTreeBuilder.Create; First:=nil; Cloned:=nil;
  try
    Builder.Lexer.StringPoolBudget:=0; First:=Parse(Builder,Text); Before:=BytesOf(First);
    Builder.Lexer.StringPoolBudget:=DefaultStringPoolBudget; Other:=Parse(Builder,Text);
    try
      After:=BytesOf(Other); AssertEquals(Length(Before),Length(After));
      AssertTrue(CompareMem(@Before[0],@After[0],Length(Before)));
      AssertTrue(Builder.Lexer.StringPoolStatistics.Hits>0);
      AssertEquals(0,Builder.Lexer.StringPoolStatistics.Entries);
      AssertEquals(0,Builder.Lexer.SourceTracker.Mark);
      Cloned:=Other.Clone;
    finally Other.Free; end;
    Other:=Parse(Builder,'unit Next; interface const Value = 7; implementation end.'); Other.Free;
  finally Builder.Free; end;
  try
    Graph:=TScopeGraph.Create(Cloned);
    try AssertEquals('Example',Graph.UnitName); finally Graph.Free; end;
    After:=BytesOf(Cloned); AssertEquals(Length(Before),Length(After));
    AssertTrue(CompareMem(@Before[0],@After[0],Length(Before)));
    Spans:=Cloned.SourceSpans; Spans[0].FileName:='changed.pas'; Cloned.SetSourceSpans(Spans);
    AssertEquals('anonymous.pas',First.SourceSpans[0].FileName);
  finally Cloned.Free; First.Free; end;
end;

procedure TestCommentsBelongToCurrentRun;
var Builder: TPasSyntaxTreeBuilder; Root: TSyntaxNode; Saved: TCommentNode;
begin
  Builder:=TPasSyntaxTreeBuilder.Create; Saved:=nil;
  try
    Root:=Parse(Builder,'unit Commented; interface {first run} implementation end.'); Root.Free;
    AssertEquals(1,Builder.Comments.Count); Saved:=TCommentNode(Builder.Comments[0].Clone);
    Root:=Parse(Builder,'unit Next; interface implementation end.'); Root.Free;
    AssertEquals(0,Builder.Comments.Count);
    AssertTrue(Pos('first run',Saved.Text)>0);
  finally Saved.Free; Builder.Free; end;
end;

procedure TestErrorAndReuseRelease;
var Builder: TPasSyntaxTreeBuilder; Root: TSyntaxNode; Caught: Boolean;
begin
  Builder:=TPasSyntaxTreeBuilder.Create; Root:=nil;
  try
    Caught:=False;
    try Root:=Parse(Builder,'unit Broken; interface const Value = 1; implementation procedure Bad(');
    except on E: ESyntaxTreeException do
      begin Root:=E.SyntaxTree; E.SyntaxTree:=nil; Caught:=True; end;
    end;
    try
      AssertTrue(Caught); AssertNotNil(Root); AssertEquals(Ord(srPartial),Ord(Root.SourceRangeKind));
      AssertEquals(0,Builder.Lexer.SourceTracker.Mark);
      AssertEquals(0,Builder.Lexer.StringPoolStatistics.Entries);
    finally Root.Free; end;
    Root:=Parse(Builder,'unit Good; interface const Value = 1; implementation end.');
    try AssertEquals('Good',Root.GetAttribute(anName)); finally Root.Free; end;
  finally Builder.Free; end;
end;

type
  TMemoryWorker = class(TThread)
  public
    Number: Integer;
    Context: TPasParserContext;
    Error: string;
  protected
    procedure Execute; override;
  end;

procedure TMemoryWorker.Execute;
var Builder: TPasSyntaxTreeBuilder; Root, Cloned: TSyntaxNode; I: Integer; Name, Text: string;
  Stream: TMemoryStream; Serializer: TBinarySerializer;
begin
  try
    Name:='Worker'+IntToStr(Number);
    Text:='unit '+Name+'; interface {$IFDEF JOB_TARGET}type TItem = class Value: string; Other: string; end;{$ENDIF} '+
      'implementation end.';
    for I:=1 to 20 do
    begin
      Builder:=TPasSyntaxTreeBuilder.Create; Context.ApplyTo(Builder);
      try Root:=Parse(Builder,Text); finally Builder.Free; end;
      try Cloned:=Root.Clone; finally Root.Free; end;
      try
        if Cloned.GetAttribute(anName)<>Name then raise Exception.Create('Cross-job name corruption');
        Stream:=TMemoryStream.Create; Serializer:=TBinarySerializer.Create;
        try
          if not Serializer.Write(Stream,Cloned) then raise Exception.Create('Cross-job serialization failed');
        finally Serializer.Free; Stream.Free; end;
      finally Cloned.Free; end;
    end;
  except on E: Exception do Error:=E.ClassName+': '+E.Message; end;
end;

procedure TestIndependentConcurrentJobs;
var Jobs: array[0..3] of TMemoryWorker; Context: TPasParserContext; I: Integer;
begin
  Context:=TPasParserContext.Create(36,36,['JOB_TARGET'],[],[]);
  try
    for I:=0 to High(Jobs) do
    begin Jobs[I]:=TMemoryWorker.Create(True); Jobs[I].Number:=I; Jobs[I].Context:=Context; end;
    try
      for I:=0 to High(Jobs) do Jobs[I].Start;
      for I:=0 to High(Jobs) do
      begin Jobs[I].WaitFor; AssertEquals('',Jobs[I].Error); end;
    finally for I:=0 to High(Jobs) do Jobs[I].Free; end;
  finally Context.Free; end;
end;

procedure TestRepeatedSpanMergeLifetime;
var Values, Merged: TSourceSpans; I, Count, J: Integer;
  {$IFNDEF FPC}Before, After: NativeUInt;{$ENDIF}
begin
  for Count := 0 to 2 do
  begin
    SetLength(Values, Count);
    for J := 0 to Count - 1 do
    begin
      Values[J] := Default(TSourceSpan);
      Values[J].FileName := 'anonymous.pas'; Values[J].SourceId := 1;
      Values[J].StartOffset := J * 2; Values[J].EndOffset := J * 2 + 1;
      Values[J].StartCharacter := J * 2; Values[J].EndCharacter := J * 2 + 1;
    end;
    Merged := MergeSourceSpans(Values); Merged := nil;
    {$IFNDEF FPC}Before := GetHeapStatus.TotalAllocated;{$ENDIF}
    for I := 1 to 20000 do Merged := MergeSourceSpans(Values);
    if Count = 0 then AssertEquals(0, Length(Merged))
    else AssertEquals(1, Length(Merged));
    Merged := nil;
    {$IFNDEF FPC}
    After := GetHeapStatus.TotalAllocated;
    AssertTrue(Int64(After) - Int64(Before) < 4096,
      'Repeated span merging must release its comparer, including empty and singleton inputs');
    {$ENDIF}
  end;
end;

procedure RunMemoryTests;
begin
  RunTest('Memory.RepeatedSpanMergeLifetime',TestRepeatedSpanMergeLifetime);
  RunTest('Memory.BoundedExactPool',TestBoundedExactPool);
  RunTest('Memory.TreeOwnershipAndWireEquality',TestTreeOwnershipAndWireEquality);
  RunTest('Memory.CommentsBelongToCurrentRun',TestCommentsBelongToCurrentRun);
  RunTest('Memory.ErrorAndReuseRelease',TestErrorAndReuseRelease);
  RunTest('Memory.IndependentConcurrentJobs',TestIndependentConcurrentJobs);
end;
end.

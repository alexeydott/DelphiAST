program MemoryProfile;
{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes, System.SyncObjs, System.Diagnostics,
  System.Generics.Collections, System.JSON, System.Hash,
  Winapi.Windows, Winapi.PsAPI, System.IOUtils,
  DelphiAST, DelphiAST.Classes, DelphiAST.Source, DelphiAST.Consts,
  DelphiAST.Serialize.Binary, DelphiAST.Context, SimpleParser.Lexer.Types, ProfileInputs;

type
  TIncludes = class(TInterfacedObject, IIncludeHandler)
    function GetIncludeFileContent(const ParentFileName, IncludeName: string;
      out Content, FileName: string): Boolean;
  end;
  TWorker = class(TThread)
  private
    FSource: string;
    FNumber, FTreeCount, FPoolBudget, FConcurrency: Integer;
    FFiles: TStrings; FContext: TPasParserContext;
    FStart, FRelease: TEvent;
  protected
    procedure Execute; override;
  public
    Parsed: TEvent;
    Trees: TObjectList<TSyntaxNode>;
    Error: string;
    ParsedCount, FailedCount: Integer;
    PoolHits: UInt64; PoolPeakBytes: Integer;
    Failures: TStringList;
    constructor Create(const Source: string; Number, TreeCount, PoolBudget: Integer;
      Start, Release: TEvent; Files: TStrings; Context: TPasParserContext; Concurrency: Integer);
    destructor Destroy; override;
  end;
  TSampler = class(TThread)
  private
    FStop: TEvent;
    FInterval: Integer;
  protected
    procedure Execute; override;
  public
    PeakHeap: UInt64;
    constructor Create(Interval: Integer);
    destructor Destroy; override;
    procedure Stop;
  end;

function ExtraOption(const Name: string; Position: Integer; const Default: string = ''): string;
var I: Integer;
begin
  Result:=Default;
  for I:=6 to ParamCount do
    if ParamStr(I).StartsWith(Name+'=') then Exit(Copy(ParamStr(I),Length(Name)+2,MaxInt));
  if (ParamCount>=Position) and not ParamStr(Position).StartsWith('--') then Result:=ParamStr(Position);
end;

function HeapBytes: UInt64;
var State: TMemoryManagerState; Small: TSmallBlockTypeState;
begin
  GetMemoryManagerState(State);
  Result:=State.TotalAllocatedMediumBlockSize+State.TotalAllocatedLargeBlockSize;
  for Small in State.SmallBlockTypeStates do
    Result:=Result+UInt64(Small.AllocatedBlockCount)*Small.UseableBlockSize;
end;

function PrivateBytes(Peak: Boolean = False): UInt64;
var Counters: PROCESS_MEMORY_COUNTERS_EX;
begin
  FillChar(Counters,SizeOf(Counters),0); Counters.cb:=SizeOf(Counters);
  if not GetProcessMemoryInfo(GetCurrentProcess,@Counters,SizeOf(Counters)) then RaiseLastOSError;
  if Peak then Result:=Counters.PeakPagefileUsage else Result:=Counters.PrivateUsage;
end;

function TIncludes.GetIncludeFileContent(const ParentFileName, IncludeName: string;
  out Content, FileName: string): Boolean;
begin
  FileName:='profile-fields.inc'; Content:='FIncludedValue: Integer;'; Result:=True;
end;

constructor TWorker.Create(const Source: string; Number, TreeCount, PoolBudget: Integer;
  Start, Release: TEvent; Files: TStrings; Context: TPasParserContext; Concurrency: Integer);
begin
  inherited Create(True); FSource:=Source; FNumber:=Number; FTreeCount:=TreeCount;
  FPoolBudget:=PoolBudget; FStart:=Start; FRelease:=Release;
  FFiles:=Files; FContext:=Context; FConcurrency:=Concurrency; Failures:=TStringList.Create;
  Parsed:=TEvent.Create(nil,True,False,''); Trees:=TObjectList<TSyntaxNode>.Create(True);
end;

destructor TWorker.Destroy;
begin Failures.Free; Trees.Free; Parsed.Free; inherited; end;

procedure TWorker.Execute;
var Builder: TPasSyntaxTreeBuilder; Stream: TStringStream; I, Steps: Integer; Path: string; Tree: TSyntaxNode;
begin
  Builder:=nil; Stream:=nil;
  try
    FStart.WaitFor(INFINITE);
    try
      Builder:=TPasSyntaxTreeBuilder.Create;
      if FFiles=nil then Builder.IncludeHandler:=TIncludes.Create
      else Builder.IncludeHandler:=TProfileIncludes.Create(FContext);
      {$IFNDEF LEGACY_PARSER}Builder.Lexer.StringPoolBudget:=FPoolBudget;{$ENDIF}
      I:=0; Steps:=FTreeCount; if FFiles<>nil then Steps:=FFiles.Count;
      while I<Steps do
      begin
        if FFiles<>nil then
        begin
          if I mod FConcurrency<>FNumber-1 then begin Inc(I); Continue; end;
          Path:=FFiles[I];
          if ExtraOption('--progress',7)<>'' then
            TFile.WriteAllText(TPath.Combine(ExtraOption('--progress',7),'worker-'+IntToStr(FNumber)+'.txt'),
              IntToStr(I)+#9+Path,TEncoding.UTF8);
        end
        else Path:='profile-'+IntToStr(FNumber)+'.pas';
        try
          if FContext<>nil then FContext.ApplyTo(Builder);
          if FFiles=nil then Stream:=TStringStream.Create(FSource,TEncoding.UTF8)
          else Stream:=TStringStream.Create(ReadSourceFile(Path),TEncoding.UTF8);
          try Tree:=Builder.Run(Stream,Path); finally FreeAndNil(Stream); end;
          {$IFNDEF LEGACY_PARSER}
          Inc(PoolHits,Builder.Lexer.StringPoolStatistics.Hits);
          if Builder.Lexer.StringPoolStatistics.PeakEstimatedBytes>PoolPeakBytes then
            PoolPeakBytes:=Builder.Lexer.StringPoolStatistics.PeakEstimatedBytes;
          {$ENDIF}
          Trees.Add(Tree);
          if Trees.Count>FTreeCount then Trees.Delete(0);
          Inc(ParsedCount);
        except on E: EParserException do
          begin Inc(FailedCount); Failures.Add(Path+#9+E.ClassName+': '+E.Message); end;
        end;
        Inc(I);
      end;
    except on E: Exception do Error:=E.ClassName+': '+E.Message; end;
    Parsed.SetEvent;
    FRelease.WaitFor(INFINITE);
  finally Stream.Free; Builder.Free; end;
end;

constructor TSampler.Create(Interval: Integer);
begin inherited Create(True); FInterval:=Interval; FStop:=TEvent.Create(nil,True,False,''); end;
destructor TSampler.Destroy;
begin FStop.Free; inherited; end;
procedure TSampler.Stop;
begin FStop.SetEvent; WaitFor; end;
procedure TSampler.Execute;
var Value: UInt64;
begin
  repeat
    Value:=HeapBytes; if Value>PeakHeap then PeakHeap:=Value;
  until FStop.WaitFor(FInterval)<>wrTimeout;
end;

function Corpus(Count: Integer; Unique: Boolean): string;
var B: TStringBuilder; I: Integer; Suffix: string;
begin
  B:=TStringBuilder.Create;
  try
    B.AppendLine('unit AnonymousMemoryProfile; interface uses System.Classes; type');
    for I:=1 to Count do
    begin
      Suffix:=''; if Unique then Suffix:=IntToStr(I);
      B.AppendLine('TItem'+IntToStr(I)+' = class');
      B.AppendLine('private FValue'+Suffix+': Integer; FName'+Suffix+': string;');
      if I mod 32=0 then B.AppendLine('{$I profile-fields.inc}');
      B.AppendLine('public procedure Update'+Suffix+'(const Value'+Suffix+': string); virtual; abstract;');
      B.AppendLine('property Name'+Suffix+': string read FName'+Suffix+'; end;');
    end;
    B.AppendLine('implementation end.'); Result:=B.ToString;
  finally B.Free; end;
end;

procedure AttributeStats(Node: TSyntaxNode; Pointers: TDictionary<NativeUInt,Boolean>;
  Values: TDictionary<string,Boolean>; var Nodes, StringReferences, StorageBytes, UniqueBytes: UInt64);
var Entry: TAttributeEntry; Child: TSyntaxNode;
  procedure Account(const S: string);
  var Key: NativeUInt;
  begin
    if S='' then Exit;
    Inc(StringReferences); Key:=NativeUInt(Pointer(S));
    if not Pointers.ContainsKey(Key) then
    begin Pointers.Add(Key,True); Inc(StorageBytes,UInt64(Length(S))*SizeOf(Char)); end;
    if not Values.ContainsKey(S) then
    begin Values.Add(S,True); Inc(UniqueBytes,UInt64(Length(S))*SizeOf(Char)); end;
  end;
begin
  Inc(Nodes);
  for Entry in Node.Attributes do Account(Entry.Value);
  if Node is TValuedSyntaxNode then Account(TValuedSyntaxNode(Node).Value);
  for Child in Node.ChildNodes do AttributeStats(Child,Pointers,Values,Nodes,StringReferences,StorageBytes,UniqueBytes);
end;

var Source: string; Workers: TObjectList<TWorker>; Worker: TWorker;
  StartEvent, ReleaseEvent: TEvent; Sampler: TSampler; Watch: TStopwatch;
  Output, Stats: TJSONObject; Fingerprints: TJSONArray; Serializer: TBinarySerializer;
  Binary: TMemoryStream; Cloned, Loaded: TSyntaxNode;
  Pointers: TDictionary<NativeUInt,Boolean>; Values: TDictionary<string,Boolean>;
  I, Count, Concurrency, TreeCount, PoolBudget, ParsedCount, FailedCount, SampleInterval: Integer; Unique: Boolean;
  Files: TStringList; Context: TPasParserContext; ErrorList: TJSONArray;
  Baseline, WithBuilders, Retained, CloneBefore, CloneBytes, Nodes, Refs, Storage, Distinct: UInt64;
  BaselinePrivate, ParsePrivate, ParsePeakCommit, Peak, Elapsed, PoolHits, BeforeDisposal, AfterDisposal: UInt64; PoolPeaks: TJSONArray;
begin
  SetTextCodePage(System.Output,65001); SetTextCodePage(ErrOutput,65001);
  try
    Files:=nil; Context:=nil;
    if ExtraOption('--progress',7)<>'' then ForceDirectories(ExtraOption('--progress',7));
    if ParamStr(1).StartsWith('@') then
    begin Files:=TStringList.Create; Files.LoadFromFile(Copy(ParamStr(1),2,MaxInt),TEncoding.UTF8); end;
    if ExtraOption('--context',6)<>'' then Context:=LoadProfileContext(ExtraOption('--context',6));
    if (Files<>nil) and (Context=nil) then raise Exception.Create('A source manifest requires a resolved compiler context');
    Count:=StrToIntDef(ParamStr(1),1000); Concurrency:=StrToIntDef(ParamStr(2),1);
    TreeCount:=StrToIntDef(ParamStr(3),1); Unique:=ParamStr(4)='unique';
    PoolBudget:=StrToIntDef(ParamStr(5),262144);
    SampleInterval:=StrToIntDef(ExtraOption('--sample-interval',8),50);
    if (SampleInterval<1) or (SampleInterval>1000) then raise Exception.Create('Invalid heap sample interval');
    if (Count<1) or (Concurrency<1) or (Concurrency>16) or (TreeCount<0) or ((Files=nil) and (TreeCount=0)) or (TreeCount>16) then
      raise Exception.Create('Usage: MemoryProfile declarations|@manifest workers retained-trees repeated|unique pool-budget [context.json]');
    Source:=''; if Files=nil then Source:=Corpus(Count,Unique) else Count:=Files.Count; Workers:=TObjectList<TWorker>.Create(True);
    StartEvent:=TEvent.Create(nil,True,False,''); ReleaseEvent:=TEvent.Create(nil,True,False,'');
    Sampler:=TSampler.Create(SampleInterval);
    try
      for I:=1 to Concurrency do
      begin Worker:=TWorker.Create(Source,I,TreeCount,PoolBudget,StartEvent,ReleaseEvent,Files,Context,Concurrency); Workers.Add(Worker); Worker.Start; end;
      Baseline:=HeapBytes; BaselinePrivate:=PrivateBytes; Sampler.Start;
      Watch:=TStopwatch.StartNew; StartEvent.SetEvent;
      try
        for Worker in Workers do
          if Worker.Parsed.WaitFor(600000)<>wrSignaled then raise Exception.Create('Parser worker timed out');
        WithBuilders:=HeapBytes; ParsePrivate:=PrivateBytes; ParsePeakCommit:=PrivateBytes(True); Elapsed:=Watch.ElapsedMilliseconds;
      finally Sampler.Stop; ReleaseEvent.SetEvent; end;
      for Worker in Workers do
      begin Worker.WaitFor; if Worker.Error<>'' then raise Exception.Create(Worker.Error); end;
      Retained:=HeapBytes; Peak:=Sampler.PeakHeap;
      if WithBuilders>Peak then Peak:=WithBuilders;
      CloneBytes:=0;
      if Workers[0].Trees.Count>0 then
      begin
        CloneBefore:=HeapBytes; Cloned:=Workers[0].Trees[0].Clone;
        try CloneBytes:=HeapBytes-CloneBefore; finally Cloned.Free; end;
      end;
      Nodes:=0; Refs:=0; Storage:=0; Distinct:=0;
      Pointers:=TDictionary<NativeUInt,Boolean>.Create; Values:=TDictionary<string,Boolean>.Create;
      try
        for Worker in Workers do
          for I:=0 to Worker.Trees.Count-1 do AttributeStats(Worker.Trees[I],Pointers,Values,Nodes,Refs,Storage,Distinct);
      finally Values.Free; Pointers.Free; end;
      Output:=TJSONObject.Create;
      try
        Output.AddPair('schemaVersion',TJSONNumber.Create(1));
        Output.AddPair('heapSampleIntervalMilliseconds',TJSONNumber.Create(SampleInterval));
        ParsedCount:=0; FailedCount:=0; ErrorList:=TJSONArray.Create; Output.AddPair('errors',ErrorList);
        for Worker in Workers do
        begin
          Inc(ParsedCount,Worker.ParsedCount); Inc(FailedCount,Worker.FailedCount);
          for I:=0 to Worker.Failures.Count-1 do ErrorList.Add(Worker.Failures[I]);
        end;
        Output.AddPair('filesParsed',TJSONNumber.Create(ParsedCount));
        Output.AddPair('filesFailed',TJSONNumber.Create(FailedCount));
        Output.AddPair('compilerVersion',TJSONNumber.Create(CompilerVersion));
        Output.AddPair('pointerBytes',TJSONNumber.Create(SizeOf(Pointer)));
        Output.AddPair('declarations',TJSONNumber.Create(Count));
        Output.AddPair('workers',TJSONNumber.Create(Concurrency));
        Output.AddPair('retainedTreesPerWorker',TJSONNumber.Create(TreeCount));
        Output.AddPair('uniqueIdentifiers',TJSONBool.Create(Unique));
        Output.AddPair('stringPoolBudget',TJSONNumber.Create(PoolBudget));
        PoolHits:=0; PoolPeaks:=TJSONArray.Create; Output.AddPair('poolPeakEstimatedBytesPerWorker',PoolPeaks);
        for Worker in Workers do begin Inc(PoolHits,Worker.PoolHits); PoolPeaks.Add(Worker.PoolPeakBytes); end;
        Output.AddPair('poolHits',TJSONNumber.Create(PoolHits));
        Output.AddPair('sourceUtf16Bytes',TJSONNumber.Create(Length(Source)*SizeOf(Char)));
        Output.AddPair('baselineHeapBytes',TJSONNumber.Create(Baseline));
        Output.AddPair('heapWithBuildersBytes',TJSONNumber.Create(Int64(WithBuilders)-Int64(Baseline)));
        Output.AddPair('heapAfterBuildersReleasedBytes',TJSONNumber.Create(Int64(Retained)-Int64(Baseline)));
        Output.AddPair('sampledParsePeakHeapBytes',TJSONNumber.Create(Int64(Peak)-Int64(Baseline)));
        Output.AddPair('privateBytesAfterParse',TJSONNumber.Create(ParsePrivate));
        Output.AddPair('processPeakCommitBytesAfterParse',TJSONNumber.Create(ParsePeakCommit));
        Output.AddPair('baselinePrivateBytes',TJSONNumber.Create(BaselinePrivate));
        Output.AddPair('cloneHeapBytes',TJSONNumber.Create(CloneBytes));
        Output.AddPair('parseMilliseconds',TJSONNumber.Create(Elapsed));
        Stats:=TJSONObject.Create; Output.AddPair('attributeStrings',Stats);
        Stats.AddPair('nodes',TJSONNumber.Create(Nodes)); Stats.AddPair('references',TJSONNumber.Create(Refs));
        Stats.AddPair('distinctStoragePayloadBytes',TJSONNumber.Create(Storage));
        Stats.AddPair('uniqueValuePayloadBytes',TJSONNumber.Create(Distinct));
        Fingerprints:=TJSONArray.Create; Output.AddPair('binarySHA256',Fingerprints);
        for Worker in Workers do
          for I:=0 to Worker.Trees.Count-1 do
          begin
            Serializer:=TBinarySerializer.Create; Binary:=TMemoryStream.Create;
            try
              if not Serializer.Write(Binary,Worker.Trees[I]) then raise Exception.Create('Serialization failed');
              Binary.Position:=0; Fingerprints.Add(LowerCase(THashSHA2.GetHashString(Binary)));
              Binary.Position:=0; Loaded:=nil;
              if not Serializer.Read(Binary,Loaded) then raise Exception.Create('Roundtrip failed');
              Loaded.Free;
            finally Binary.Free; Serializer.Free; end;
          end;
        BeforeDisposal:=HeapBytes;
        for Worker in Workers do Worker.Trees.Clear;
        AfterDisposal:=HeapBytes;
        Output.AddPair('retainedTreeHeapBytes',TJSONNumber.Create(BeforeDisposal-AfterDisposal));
        Output.AddPair('heapAfterTreeDisposalBytes',TJSONNumber.Create(Int64(AfterDisposal)-Int64(Baseline)));
        Writeln(Output.ToJSON);
      finally Output.Free; end;
    finally
      ReleaseEvent.SetEvent; StartEvent.SetEvent;
      for Worker in Workers do Worker.WaitFor;
      Sampler.Free; Workers.Free; ReleaseEvent.Free; StartEvent.Free; Context.Free; Files.Free;
    end;
  except on E: Exception do begin Writeln(ErrOutput,E.ClassName+': '+E.Message); Halt(1); end; end;
end.

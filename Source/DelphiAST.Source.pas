unit DelphiAST.Source;

{$IFDEF FPC}
{$MODE DELPHI}
{$IF FPC_FULLVERSION < 30301}
{$DEFINE AST_CONSTREF_COMPARER}
{$ENDIF}
{$ENDIF}

interface

uses SysUtils, Classes, Generics.Collections, Generics.Defaults, SimpleParser.Lexer,
  SimpleParser.Lexer.Types;

type
  TSourceRangeKind = (srUnknown, srToken, srExact, srDerived, srPartial);
  TSourceSpan = record
    FileName: string;
    SourceId: Integer;
    StartOffset, EndOffset: Integer;
    StartLine, StartCharacter, EndLine, EndCharacter: Integer;
    StartSequence, EndSequence: Integer;
    function IsValid: Boolean;
  end;
  TSourceSpans = TArray<TSourceSpan>;

  TSourceDocument = class
  private
    FOffsets, FLines: TArray<Integer>;
    FFileName: string;
    FSourceId, FNativeLength: Integer;
    procedure Position(Offset: Integer; out Line, Character: Integer);
  public
    constructor Create(Buffer: PBufferRec);
    function Span(Start, Finish: Integer): TSourceSpan;
  end;

  TSourceTracker = class
  private
    FLexer: TmwBasePasLex;
    FDocuments: TObjectDictionary<Integer, TSourceDocument>;
    FConsumed, FPending: TList<TSourceSpan>;
    function Document: TSourceDocument;
    procedure Boundary(Sender: TmwBasePasLex; Kind: TSourceBoundaryKind);
    procedure Flush;
  public
    constructor Create(Lexer: TmwBasePasLex);
    destructor Destroy; override;
    procedure Reset;
    procedure Release;
    procedure Consume;
    procedure Finish;
    function Mark: Integer;
    function Current: TSourceSpan;
    function Ranges(Start: Integer; IncludeCurrent: Boolean = False): TSourceSpans;
  end;

function MergeSourceSpans(const Values: TSourceSpans): TSourceSpans;
function ReadSourceText(Stream: TStream; ExplicitEncoding: TEncoding = nil): string;
function ReadSourceFile(const FileName: string): string;

implementation

function ReadSourceText(Stream: TStream; ExplicitEncoding: TEncoding): string;
var Bytes: TBytes; Buffer: array[0..8191] of Byte; Memory: TMemoryStream;
  Count, Preamble, I: Integer; Encoding: TEncoding; Header: TBytes; Text: UnicodeString; U8: UTF8String;
begin
  Memory:=TMemoryStream.Create;
  try
    repeat
      Count:=Stream.Read(Buffer,SizeOf(Buffer));
      if Count>0 then Memory.WriteBuffer(Buffer,Count);
    until Count=0;
    if Memory.Size>High(Integer) then raise EStreamError.Create('Source is too large');
    SetLength(Bytes,Integer(Memory.Size));
    if Memory.Size>0 then Move(Memory.Memory^,Bytes[0],Integer(Memory.Size));
  finally Memory.Free; end;
  if Length(Bytes)=0 then Exit('');
  Encoding:=nil; Preamble:=TEncoding.GetBufferEncoding(Bytes,Encoding);
  if ExplicitEncoding<>nil then
  begin
    Encoding:=ExplicitEncoding; Preamble:=0; Header:=Encoding.GetPreamble;
    if (Length(Header)>0) and (Length(Bytes)>=Length(Header)) then
    begin
      Preamble:=Length(Header);
      for I:=0 to High(Header) do
        if Bytes[I]<>Header[I] then begin Preamble:=0; Break; end;
    end;
  end;
  if (Preamble=0) and (ExplicitEncoding=nil) then
  begin
    SetString(U8,PAnsiChar(@Bytes[0]),Length(Bytes));
    {$IFDEF FPC}Text:=UTF8Decode(U8);{$ELSE}Text:=UTF8ToUnicodeString(U8);{$ENDIF}
    if UTF8Encode(Text)<>U8 then Text:=Encoding.GetString(Bytes);
  end
  else Text:=Encoding.GetString(Bytes,Preamble,Length(Bytes)-Preamble);
  {$IFDEF FPC}
  U8:=UTF8Encode(Text);
  SetString(Result,PAnsiChar(U8),Length(U8));
  {$ELSE}Result:=string(Text);{$ENDIF}
end;

function ReadSourceFile(const FileName: string): string;
var Stream: TFileStream;
begin
  Stream:=TFileStream.Create(FileName,fmOpenRead or fmShareDenyNone);
  try Result:=ReadSourceText(Stream); finally Stream.Free; end;
end;

type
  TSpanComparer = class(TComparer<TSourceSpan>)
    function Compare({$IFDEF AST_CONSTREF_COMPARER}constref{$ELSE}const{$ENDIF} Left, Right: TSourceSpan): Integer; override;
  end;

function TSpanComparer.Compare({$IFDEF AST_CONSTREF_COMPARER}constref{$ELSE}const{$ENDIF} Left, Right: TSourceSpan): Integer;
begin
  if Left.StartSequence < Right.StartSequence then Exit(-1);
  if Left.StartSequence > Right.StartSequence then Exit(1);
  if Left.EndSequence < Right.EndSequence then Exit(-1);
  if Left.EndSequence > Right.EndSequence then Exit(1);
  // A sort need not preserve insertion order for spans on the same line.
  if Left.SourceId < Right.SourceId then Exit(-1);
  if Left.SourceId > Right.SourceId then Exit(1);
  Result := CompareStr(Left.FileName, Right.FileName);
  if Result <> 0 then Exit;
  if Left.StartOffset < Right.StartOffset then Exit(-1);
  if Left.StartOffset > Right.StartOffset then Exit(1);
  if Left.EndOffset < Right.EndOffset then Exit(-1);
  if Left.EndOffset > Right.EndOffset then Exit(1);
  Result := 0;
end;

function TSourceSpan.IsValid: Boolean;
begin
  Result := (SourceId > 0) and (StartOffset >= 0) and (EndOffset >= StartOffset) and
    (StartLine >= 0) and (StartCharacter >= 0) and (EndLine >= StartLine) and
    (EndCharacter >= 0) and (StartSequence >= 0) and (EndSequence >= StartSequence);
  if Result and (StartLine = EndLine) then
    Result := (EndCharacter >= StartCharacter) and
      (EndCharacter - StartCharacter = EndOffset - StartOffset);
  if Result and (EndLine > StartLine) then
    Result := EndOffset - StartOffset >= EndLine - StartLine + EndCharacter;
end;

function MergeSourceSpans(const Values: TSourceSpans): TSourceSpans;
var Items: TList<TSourceSpan>; Item, Previous: TSourceSpan;
  Comparer: IComparer<TSourceSpan>;
begin
  Items := TList<TSourceSpan>.Create;
  try
    for Item in Values do if Item.IsValid then Items.Add(Item);
    // Sort need not retain a const interface argument for short lists. Give the
    // newly created comparer a managed owner even when no comparison occurs.
    Comparer := TSpanComparer.Create;
    Items.Sort(Comparer);
    SetLength(Result, 0);
    for Item in Items do
    begin
      if Length(Result) > 0 then
      begin
        Previous := Result[High(Result)];
        if (Previous.SourceId = Item.SourceId) and (Previous.FileName = Item.FileName) and
          (Item.StartOffset >= Previous.StartOffset) then
        begin
          if Item.EndOffset > Previous.EndOffset then
          begin
            Previous.EndOffset := Item.EndOffset; Previous.EndLine := Item.EndLine;
            Previous.EndCharacter := Item.EndCharacter;
          end;
          if Item.EndSequence > Previous.EndSequence then Previous.EndSequence := Item.EndSequence;
          Result[High(Result)] := Previous;
          Continue;
        end;
      end;
      SetLength(Result, Length(Result) + 1); Result[High(Result)] := Item;
    end;
  finally Items.Free; end;
end;

constructor TSourceDocument.Create(Buffer: PBufferRec);
var Text: UnicodeString; I: Integer; Lines: TList<Integer>;
  {$IFDEF FPC}Native: string; J, Width, Count: Integer;{$ENDIF}
begin
  inherited Create;
  FFileName := Buffer.FileName; FSourceId := Buffer.SourceId;
  FNativeLength := Buffer.PhysicalLength;
  {$IFDEF FPC}
  SetString(Native, Buffer.Buf, FNativeLength); Text := UTF8Decode(Native);
  SetLength(FOffsets, FNativeLength + 1);
  I := 0; Count := 0;
  while I < FNativeLength do
  begin
    Width := 1;
    if (Ord(Native[I+1]) and $E0) = $C0 then Width := 2
    else if (Ord(Native[I+1]) and $F0) = $E0 then Width := 3
    else if (Ord(Native[I+1]) and $F8) = $F0 then Width := 4;
    for J := 0 to Width - 1 do
      if I+J < FNativeLength then FOffsets[I+J] := Count;
    Inc(I, Width);
    if Width = 4 then Inc(Count,2) else Inc(Count);
  end;
  FOffsets[FNativeLength] := Count;
  {$ELSE}
  // Delphi buffers already count UTF-16 units: no identity offset table is needed.
  SetString(Text,Buffer.Buf,FNativeLength);
  {$ENDIF}
  Lines:=TList<Integer>.Create;
  try
    Lines.Add(0); I:=1;
    while I <= Length(Text) do
    begin
      if Text[I] = #13 then
      begin
        if (I < Length(Text)) and (Text[I+1] = #10) then Inc(I);
        Lines.Add(I);
      end
      else if Text[I] = #10 then Lines.Add(I);
      Inc(I);
    end;
    FLines:=Lines.ToArray;
  finally Lines.Free; end;
end;

procedure TSourceDocument.Position(Offset: Integer; out Line, Character: Integer);
var Lo, Hi, Mid: Integer;
begin
  Lo := 0; Hi := High(FLines);
  while Lo < Hi do
  begin
    Mid := (Lo + Hi + 1) div 2;
    if FLines[Mid] <= Offset then Lo := Mid else Hi := Mid - 1;
  end;
  Line := Lo; Character := Offset - FLines[Lo];
end;

function TSourceDocument.Span(Start, Finish: Integer): TSourceSpan;
begin
  if Start < 0 then Start := 0;
  if Start > FNativeLength then Start := FNativeLength;
  if Finish < Start then Finish := Start;
  if Finish > FNativeLength then Finish := FNativeLength;
  Result.FileName := FFileName; Result.SourceId := FSourceId;
  {$IFDEF FPC}
  Result.StartOffset := FOffsets[Start]; Result.EndOffset := FOffsets[Finish];
  {$ELSE}
  Result.StartOffset := Start; Result.EndOffset := Finish;
  {$ENDIF}
  Position(Result.StartOffset, Result.StartLine, Result.StartCharacter);
  Position(Result.EndOffset, Result.EndLine, Result.EndCharacter);
  Result.StartSequence := 0; Result.EndSequence := 0;
end;

constructor TSourceTracker.Create(Lexer: TmwBasePasLex);
begin
  inherited Create; FLexer := Lexer;
  FDocuments := TObjectDictionary<Integer, TSourceDocument>.Create([doOwnsValues]);
  FConsumed := TList<TSourceSpan>.Create; FPending := TList<TSourceSpan>.Create;
  FLexer.OnSourceBoundary := Boundary;
end;

destructor TSourceTracker.Destroy;
begin
  FLexer.OnSourceBoundary := nil;
  FPending.Free; FConsumed.Free; FDocuments.Free; inherited;
end;

procedure TSourceTracker.Reset;
begin FDocuments.Clear; FConsumed.Clear; FPending.Clear; end;

procedure TSourceTracker.Release;
begin
  Reset;
  FConsumed.Capacity:=0; FPending.Capacity:=0;
  FDocuments.TrimExcess;
end;

function TSourceTracker.Document: TSourceDocument;
begin
  Result := nil;
  if FLexer.Buffer.SourceId <= 0 then Exit;
  if not FDocuments.TryGetValue(FLexer.Buffer.SourceId, Result) then
  begin Result := TSourceDocument.Create(FLexer.Buffer); FDocuments.Add(FLexer.Buffer.SourceId, Result); end;
end;

function TSourceTracker.Current: TSourceSpan;
var Doc: TSourceDocument;
begin
  Result := Default(TSourceSpan); Doc := Document;
  if Doc = nil then Exit;
  Result := Doc.Span(FLexer.TokenPos, FLexer.TokenPos + FLexer.TokenLen);
  Result.StartSequence := Mark; Result.EndSequence := Mark + 1;
end;

function TSourceTracker.Mark: Integer;
begin Result := FConsumed.Count + FPending.Count; end;

procedure TSourceTracker.Boundary(Sender: TmwBasePasLex; Kind: TSourceBoundaryKind);
var Item: TSourceSpan; Doc: TSourceDocument; Offset: Integer;
begin
  Doc := Document; if Doc = nil then Exit;
  case Kind of
    sbInclude: Item := Current;
    sbEnter: Item := Doc.Span(0, 0);
    sbLeave: Item := Doc.Span(FLexer.Buffer.PhysicalLength, FLexer.Buffer.PhysicalLength);
    else begin Offset := FLexer.Buffer.Run; Item := Doc.Span(Offset, Offset); end;
  end;
  Item.StartSequence := Mark; Item.EndSequence := Mark + 1;
  FPending.Add(Item);
end;

procedure TSourceTracker.Flush;
var Item: TSourceSpan;
begin
  for Item in FPending do FConsumed.Add(Item);
  FPending.Clear;
end;

procedure TSourceTracker.Consume;
var Item: TSourceSpan;
begin
  if FLexer.TokenID = ptNull then Exit;
  Item := Current;
  Flush;
  if Item.IsValid then FConsumed.Add(Item);
end;

procedure TSourceTracker.Finish;
var Item: TSourceSpan; Doc: TSourceDocument;
begin
  if FLexer.TokenID <> ptNull then Exit;
  Flush; Doc := Document; if Doc = nil then Exit;
  Item := Doc.Span(FLexer.Buffer.PhysicalLength, FLexer.Buffer.PhysicalLength);
  Item.StartSequence := Mark; Item.EndSequence := Mark+1; FConsumed.Add(Item);
end;

function TSourceTracker.Ranges(Start: Integer; IncludeCurrent: Boolean): TSourceSpans;
var I: Integer; Items: TList<TSourceSpan>;
  procedure Append(const Item: TSourceSpan);
  var Previous: TSourceSpan;
  begin
    if not Item.IsValid then Exit;
    if Items.Count>0 then
    begin
      Previous:=Items[Items.Count-1];
      if (Previous.SourceId=Item.SourceId) and (Previous.FileName=Item.FileName) and
        (Item.StartOffset>=Previous.StartOffset) then
      begin
        if Item.EndOffset>Previous.EndOffset then
        begin
          Previous.EndOffset:=Item.EndOffset; Previous.EndLine:=Item.EndLine;
          Previous.EndCharacter:=Item.EndCharacter;
        end;
        if Item.EndSequence>Previous.EndSequence then Previous.EndSequence:=Item.EndSequence;
        Items[Items.Count-1]:=Previous; Exit;
      end;
    end;
    Items.Add(Item);
  end;
begin
  Result:=nil;
  if (Start<0) or (Start>=FConsumed.Count) then Exit;
  // Consumed tokens and committed boundaries already follow parse order.
  // Retain only merged physical segments rather than copying/sorting all tokens.
  Items:=TList<TSourceSpan>.Create;
  try
    for I:=Start to FConsumed.Count-1 do Append(FConsumed[I]);
    if IncludeCurrent then
    begin
      for I:=0 to FPending.Count-1 do Append(FPending[I]);
      Append(Current);
    end;
    Result:=Items.ToArray;
  finally Items.Free; end;
end;

end.

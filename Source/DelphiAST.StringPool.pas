unit DelphiAST.StringPool;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}

interface
uses SysUtils, Generics.Collections;

const DefaultStringPoolBudget = 262144;

type
  TStringPoolStatistics = record
    Hits, Misses, Bypassed: UInt64;
    Entries, EstimatedBytes, PeakEstimatedBytes: Integer;
  end;
  { Owner-local exact string reuse. Returned values retain managed ownership. }
  TBoundedStringPool = class
  private
    FValues: TDictionary<string,string>;
    FBudget: Integer;
    FStatistics: TStringPoolStatistics;
    procedure SetBudget(Value: Integer);
  public
    constructor Create(Budget: Integer = DefaultStringPoolBudget);
    destructor Destroy; override;
    function Intern(const Value: string): string;
    procedure Reset;
    procedure Release;
    property Budget: Integer read FBudget write SetBudget;
    property Statistics: TStringPoolStatistics read FStatistics;
  end;

implementation
constructor TBoundedStringPool.Create(Budget: Integer);
begin
  inherited Create; FValues:=TDictionary<string,string>.Create; SetBudget(Budget);
end;
destructor TBoundedStringPool.Destroy;
begin FValues.Free; inherited; end;
procedure TBoundedStringPool.SetBudget(Value: Integer);
begin
  if Value<0 then raise EArgumentOutOfRangeException.Create('String pool budget must be nonnegative');
  Release; FBudget:=Value; FStatistics:=Default(TStringPoolStatistics);
end;
procedure TBoundedStringPool.Release;
begin
  FValues.Clear; FValues.TrimExcess;
  FStatistics.Entries:=0; FStatistics.EstimatedBytes:=0;
end;
procedure TBoundedStringPool.Reset;
begin Release; FStatistics:=Default(TStringPoolStatistics); end;
function TBoundedStringPool.Intern(const Value: string): string;
var Cost: Integer;
begin
  Result:=Value;
  if (FBudget=0) or (Length(Value)=0) or (Length(Value)>128) then
  begin Inc(FStatistics.Bypassed); Exit; end;
  if FValues.TryGetValue(Value,Result) then begin Inc(FStatistics.Hits); Exit; end;
  Result:=Value; Inc(FStatistics.Misses);
  // Account for string payload/header plus dictionary storage with a conservative
  // per-entry estimate. This is admission accounting, not an allocator hard cap.
  Cost:=Length(Value)*SizeOf(Char)+6*SizeOf(Pointer)+32;
  if (Cost>FBudget-FStatistics.EstimatedBytes) or (FValues.Count>=4096) then Exit;
  FValues.Add(Value,Value); Inc(FStatistics.EstimatedBytes,Cost);
  FStatistics.Entries:=FValues.Count;
  if FStatistics.EstimatedBytes>FStatistics.PeakEstimatedBytes then
    FStatistics.PeakEstimatedBytes:=FStatistics.EstimatedBytes;
end;
end.

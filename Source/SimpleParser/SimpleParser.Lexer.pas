{-----------------------------------------------------------------------------
The contents of this file are subject to the Mozilla Public License Version
1.1 (the "License"); you may not use this file except in compliance with the
License. You may obtain a copy of the License at
http://www.mozilla.org/NPL/NPL-1_1Final.html

Software distributed under the License is distributed on an "AS IS" basis,
WITHOUT WARRANTY OF ANY KIND, either express or implied. See the License for
the specific language governing rights and limitations under the License.

The Original Code is: mwPasLex.PAS, released August 17, 1999.

The Initial Developer of the Original Code is Martin Waldenburg
(Martin.Waldenburg@T-Online.de).
Portions created by Martin Waldenburg are Copyright (C) 1998, 1999 Martin
Waldenburg.
All Rights Reserved.

Contributor(s):  James Jacobson, LaKraven Studios Ltd, Roman Yankovsky
(This list is ALPHABETICAL)

Last Modified: mm/dd/yyyy
Current Version: 2.25

Notes: This program is a very fast Pascal tokenizer. I'd like to invite the
Delphi community to develop it further and to create a fully featured Object
Pascal parser.

Modification history:

LaKraven Studios Ltd, January 2015:

- Cleaned up version-specifics up to XE8
- Fixed all warnings & hints

Daniel Rolf between 20010723 and 20020116

Made ready for Delphi 6

platform
deprecated
varargs
local

Known Issues:
-----------------------------------------------------------------------------}

unit SimpleParser.Lexer;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}

{$I SimpleParser.inc}

interface

uses
  SysUtils, Classes, Character,
  {$IFDEF FPC}
    Generics.Collections,
  {$ENDIF}
  SimpleParser.Lexer.Types;

{$IFDEF FPC}
const
  CompilerVersion = 0;
  RTLVersion = 0;
{$ENDIF}

var
  Identifiers: array[#0..#127] of ByteBool;
  mHashTable: array[#0..#127] of Integer;

type
  TConditionalInteger = record
    Name: string;
    Value: Int64;
    IsBoolean: Boolean;
    SourceDefined: Boolean;
  end;
  TTextMacro = record
    Name, Value: string;
  end;
  TmwBasePasLex = class;
  TDirectiveEvent = procedure(Sender: TmwBasePasLex) of object;
  TSourceBoundaryKind = (sbInclude, sbEnter, sbLeave, sbResume);
  TSourceBoundaryEvent = procedure(Sender: TmwBasePasLex; Kind: TSourceBoundaryKind) of object;
  TCommentEvent = procedure(Sender: TObject; const Text: string) of object;
  EConditionalExpressionError = class(Exception);
  // Return True when the declaration's visibility is known, and set ADeclared.
  // The lexer has no symbol table: defines are not Delphi declarations.
  TResolveDeclarationEvent = function(Sender: TmwBasePasLex;
    const Identifier: string; out ADeclared: Boolean): Boolean of object;

  PDefineRec = ^TDefineRec;
  TDefineRec = record
    Defined: Boolean;
    ElseSeen: Boolean;
    StartCount: Integer;
    Next: PDefineRec;
  end;

  PBufferRec = ^TBufferRec;
  TBufferRec = record
    Buf: PChar;
    Run: Integer;
    SharedBuffer: Boolean;
    LineNumber: Integer;
    LinePos: Integer;
    FileName: string;
    SourceId, PhysicalLength: Integer;
    IsExpansion: Boolean;
    ExpansionName: string;
    ExpansionLine, ExpansionColumn: Integer;
    Next: PBufferRec;
  end;

  TmwBasePasLex = class(TObject)
  private
    FTextMacros, FIncludeValues: TArray<TTextMacro>;
    FFPCSyntax, FMacrosEnabled, FUsedExpansion, FNestedComments: Boolean;
    FSourceMode, FCurrentRoutine: string;
    FExpandedCharacters: Integer;
    FCommentState: TCommentState;
    FConditionalValues: TArray<TConditionalInteger>;
    FConditionalIntrinsics: TArray<TConditionalInteger>;
    // 0 unknown, 1 disabled, 2 enabled, 3 not a Boolean option (both IFOPT signs false).
    FCompilerSwitches: array[0..25] of Byte;
    FSwitchStack: TArray<TBytes>;
    FTargetCompilerVersion: Double;
    FTargetRTLVersion: Double;
    FProcTable: array[#0..#127] of procedure of object;
    FBuffer: PBufferRec;
    FNextSourceId: Integer;
    FOnSourceBoundary: TSourceBoundaryEvent;
    RunAhead: Integer;
    TempRun: Integer;
    BufferSize: integer;
    FIdentFuncTable: array[0..191] of function: TptTokenKind of object;
    FTokenPos: Integer;
    FTokenLine: Integer;
    FTokenLinePos: Integer;
    FTokenID: TptTokenKind;
    FExID: TptTokenKind;
    FOnMessage: TMessageEvent;
    // Directive callbacks may request the next token. Drain those requests in
    // the outer scan instead of nesting one scanner frame per directive.
    FAdvancing: Boolean;
    FAdvanceRequested: Boolean;
    FSkipRequested: (skNone, skJunk, skAssemblyJunk, skSpace);
    FOnCompDirect: TDirectiveEvent;
    FOnElseDirect: TDirectiveEvent;
    FOnEndIfDirect: TDirectiveEvent;
    FOnIfDefDirect: TDirectiveEvent;
    FOnIfNDefDirect: TDirectiveEvent;
    FOnResourceDirect: TDirectiveEvent;
    FOnIncludeDirect: TDirectiveEvent;
    FOnDefineDirect: TDirectiveEvent;
    FOnIfOptDirect: TDirectiveEvent;
    FOnIfDirect: TDirectiveEvent;
    FOnIfEndDirect: TDirectiveEvent;
    FOnElseIfDirect: TDirectiveEvent;
    FOnUnDefDirect: TDirectiveEvent;
    FDirectiveParamOrigin: PChar;
    FAsmCode: Boolean;
    FDefines: TArray<string>;
    FDefineStack: Integer;
    FTopDefineRec: PDefineRec;
    FUseDefines: Boolean;
    FScopedEnums: Boolean;
    FIncludeHandler: IIncludeHandler;
    FOnComment: TCommentEvent;
    FOnResolveDeclaration: TResolveDeclarationEvent;
    FLineSeq: Integer;

    function KeyHash: Integer;
    function KeyComp(const aKey: string): Boolean;
    function Func9: tptTokenKind;
    function Func15: TptTokenKind;
    function Func19: TptTokenKind;
    function Func20: TptTokenKind;
    function Func21: TptTokenKind;
    function Func23: TptTokenKind;
    function Func25: TptTokenKind;
    function Func27: TptTokenKind;
    function Func28: TptTokenKind;
    function Func29: TptTokenKind;
    function Func30: TptTokenKind;
    function Func32: TptTokenKind;
    function Func33: TptTokenKind;
    function Func35: TptTokenKind;
    function Func36: TptTokenKind;
    function Func37: TptTokenKind;
    function Func38: TptTokenKind;
    function Func39: TptTokenKind;
    function Func40: TptTokenKind;
    function Func41: TptTokenKind;
    function Func42: TptTokenKind;
    function Func43: TptTokenKind;
    function Func44: TptTokenKind;
    function Func45: TptTokenKind;
    function Func46: TptTokenKind;
    function Func47: TptTokenKind;
    function Func49: TptTokenKind;
    function Func52: TptTokenKind;
    function Func54: TptTokenKind;
    function Func55: TptTokenKind;
    function Func56: TptTokenKind;
    function Func57: TptTokenKind;
    function Func58: TptTokenKind;
    function Func59: TptTokenKind;
    function Func60: TptTokenKind;
    function Func61: TptTokenKind;
    function Func62: TptTokenKind;
    function Func63: TptTokenKind;
    function Func64: TptTokenKind;
    function Func65: TptTokenKind;
    function Func66: TptTokenKind;
    function Func69: TptTokenKind;
    function Func71: TptTokenKind;
    function Func72: TptTokenKind;
    function Func73: TptTokenKind;
    function Func75: TptTokenKind;
    function Func76: TptTokenKind;
    function Func78: TptTokenKind;
    function Func79: TptTokenKind;
    function Func81: TptTokenKind;
    function Func84: TptTokenKind;
    function Func85: TptTokenKind;
    function Func86: TptTokenKind;
    function Func87: TptTokenKind;
    function Func88: TptTokenKind;
    function Func89: TptTokenKind;
    function Func91: TptTokenKind;
    function Func92: TptTokenKind;
    function Func94: TptTokenKind;
    function Func95: TptTokenKind;
    function Func96: TptTokenKind;
    function Func97: TptTokenKind;
    function Func98: TptTokenKind;
    function Func99: TptTokenKind;
    function Func100: TptTokenKind;
    function Func101: TptTokenKind;
    function Func102: TptTokenKind;
    function Func103: TptTokenKind;
    function Func104: TptTokenKind;
    function Func105: TptTokenKind;
    function Func106: TptTokenKind;
    function Func107: TptTokenKind;
    function Func108: TptTokenKind;
    function Func112: TptTokenKind;
    function Func117: TptTokenKind;
    function Func123: TptTokenKind;
    function Func125: TptTokenKind;
    function Func126: TptTokenKind;
    function Func127: TptTokenKind;
    function Func128: TptTokenKind;
    function Func129: TptTokenKind;
    function Func130: TptTokenKind;
    function Func132: TptTokenKind;
    function Func133: TptTokenKind;
    function Func136: TptTokenKind;
    function Func141: TptTokenKind;
    function Func142: TptTokenKind;
    function Func143: TptTokenKind;
    function Func158: TptTokenKind;
    function Func166: TptTokenKind;
    function Func167: TptTokenKind;
    function Func168: TptTokenKind;
    function Func191: TptTokenKind;
    function AltFunc: TptTokenKind;
    procedure InitIdent;
    function GetPosXY: TTokenPoint;
    function IdentKind: TptTokenKind;
    procedure MakeMethodTables;
    procedure AddressOpProc;
    procedure AmpersandOpProc;
    procedure AsciiCharProc;
    procedure AnsiProc;
    procedure BinaryIntegerProc;
    procedure BorProc;
    procedure BraceCloseProc;
    procedure BraceOpenProc;
    procedure ColonProc;
    procedure CommaProc;
    procedure CRProc;
    procedure EqualProc;
    procedure GreaterProc;
    procedure IdentProc;
    procedure IntegerProc;
    procedure LFProc;
    procedure LowerProc;
    procedure MinusProc;
    procedure NullProc;
    procedure NumberProc;
    procedure PlusProc;
    procedure PointerSymbolProc;
    procedure PointProc;
    procedure RoundCloseProc;
    procedure RoundOpenProc;
    procedure SemiColonProc;
    procedure SlashProc;
    procedure SpaceProc;
    procedure SquareCloseProc;
    procedure SquareOpenProc;
    procedure StarProc;
    procedure StringProc;
    procedure StringDQProc;
    procedure SymbolProc;
    procedure UnknownProc;
    function GetToken: string; inline;
    function GetTokenLen: Integer; inline;
    function GetCompilerDirective: string;
    function GetDirectiveKind: TptTokenKind;
    function GetRawDirectiveParam: string;
    function GetDirectiveParam: string;
    function GetStringContent: string;
    function GetIsJunk: Boolean;
    function GetIsSpace: Boolean;
    function GetIsOrdIdent: Boolean;
    function GetIsRealType: Boolean;
    function GetIsStringType: Boolean;
    function GetIsVariantType: Boolean;
    function GetIsAddOperator: Boolean;
    function GetIsMulOperator: Boolean;
    function GetIsRelativeOperator: Boolean;
    function GetIsCompilerDirective: Boolean;
    function GetIsOrdinalType: Boolean;
    function GetGenID: TptTokenKind;

    procedure ResetConditionalStack;
    procedure EnterDefineBlock(ADefined: Boolean);
    procedure ExitDefineBlock;
    procedure ProcessDirective;
    procedure CloneDefinesFrom(ALexer: TmwBasePasLex);
    procedure DoProcTable(AChar: Char);
    function IsIdentifiers(AChar: Char): Boolean; inline;
    function HashValue(AChar: Char): Integer; inline;
    function EvaluateComparison(AValue1: Extended; const AOper: String; AValue2: Extended): Boolean;
    procedure ScanNestedComment(AnsiStyle:Boolean);
    procedure PushExpansion(const Text, Name: string);
    procedure DefineScalar(const Text:string);
    procedure DefineText(const Text: string);
    procedure SetSourceMode(const Value: string);
    procedure SetFPCSyntax(Value:Boolean);
    function TryIncludeValue(const Name: string; out Value: string): Boolean;
    procedure ApplySwitchDirective(const Text: string);
    function EvaluateIfOpt(const Text: string): Boolean;
    procedure SetTargetCompilerVersion(Value: Double);
    procedure SetTargetRTLVersion(Value: Double);
    procedure IncludeFile;
    function GetIncludeFileNameFromToken(const IncludeToken: string): string;
    function GetOrigin: string;
    function GetRunPos: Integer;
    procedure SetRunPos(const Value: Integer);
    procedure SetSharedBuffer(SharedBuffer: PBufferRec);
    procedure DisposeBuffer(Buf: PBufferRec);
    function GetFileName: string;
    procedure SetFileName(const Value: string);
    procedure UpdateScopedEnums;
    function GetIsJunkAssembly: Boolean;
    procedure DoOnComment(const CommentText: string);
  protected
    function EvaluateConditionalExpression(const AParams: String): Boolean; virtual;
    procedure SetOrigin(const NewValue: string); virtual;
  public
    constructor Create;
    destructor Destroy; override;
    function CharAhead: Char;
    procedure Next;
    procedure NextNoJunk;
    procedure NextNoJunkAssembly;
    procedure NextNoSpace;
    procedure Init;
    procedure InitFrom(ALexer: TmwBasePasLex);
    function FirstInLine: Boolean;

    procedure AddDefine(const ADefine: string);
    procedure RemoveDefine(const ADefine: string);
    function IsDefined(const ADefine: string): Boolean;
    function IsDeclared(const ADefine: string): Boolean;
    procedure SetIncludeValues(const Values: TArray<string>);
    procedure SetConditionalValues(const Values: TArray<string>);
    procedure SetConditionalIntrinsics(const Values: TArray<string>);
    procedure SetCompilerSwitches(const Switches: TArray<string>);
    procedure ClearDefines;
    procedure InitDefinesDefinedByCompiler;
    procedure InitDefinesForCompilerVersion(AVersion: Double);

    property Buffer: PBufferRec read FBuffer;
    property OnSourceBoundary: TSourceBoundaryEvent read FOnSourceBoundary write FOnSourceBoundary;
    property TargetCompilerVersion: Double read FTargetCompilerVersion write SetTargetCompilerVersion;
    property TargetRTLVersion: Double read FTargetRTLVersion write SetTargetRTLVersion;
    property CompilerDirective: string read GetCompilerDirective;
    property DirectiveParam: string read GetDirectiveParam;
    property IsJunk: Boolean read GetIsJunk;
    property IsJunkAssembly: Boolean read GetIsJunkAssembly;
    property IsSpace: Boolean read GetIsSpace;
    property Origin: string read GetOrigin write SetOrigin;
    property PosXY: TTokenPoint read GetPosXY;
    property RunPos: Integer read GetRunPos write SetRunPos;
    property Token: string read GetToken;
    property TokenLen: Integer read GetTokenLen;
    property TokenPos: Integer read FTokenPos;
    property TokenID: TptTokenKind read FTokenID;
    property ExID: TptTokenKind read FExID;
    property GenID: TptTokenKind read GetGenID;
    property StringContent: string read GetStringContent;
    property IsOrdIdent: Boolean read GetIsOrdIdent;
    property IsOrdinalType: Boolean read GetIsOrdinalType;
    property IsRealType: Boolean read GetIsRealType;
    property IsStringType: Boolean read GetIsStringType;
    property IsVariantType: Boolean read GetIsVariantType;
    property IsRelativeOperator: Boolean read GetIsRelativeOperator;
    property IsAddOperator: Boolean read GetIsAddOperator;
    property IsMulOperator: Boolean read GetIsMulOperator;
    property IsCompilerDirective: Boolean read GetIsCompilerDirective;
    property OnComment: TCommentEvent read FOnComment write FOnComment;
    property OnResolveDeclaration: TResolveDeclarationEvent
      read FOnResolveDeclaration write FOnResolveDeclaration;
    property OnMessage: TMessageEvent read FOnMessage write FOnMessage;
    property OnCompDirect: TDirectiveEvent read FOnCompDirect write FOnCompDirect;
    property OnDefineDirect: TDirectiveEvent read FOnDefineDirect write FOnDefineDirect;
    property OnElseDirect: TDirectiveEvent read FOnElseDirect write FOnElseDirect;
    property OnEndIfDirect: TDirectiveEvent read FOnEndIfDirect write FOnEndIfDirect;
    property OnIfDefDirect: TDirectiveEvent read FOnIfDefDirect write FOnIfDefDirect;
    property OnIfNDefDirect: TDirectiveEvent read FOnIfNDefDirect write FOnIfNDefDirect;
    property OnIfOptDirect: TDirectiveEvent read FOnIfOptDirect write FOnIfOptDirect;
    property OnIncludeDirect: TDirectiveEvent read FOnIncludeDirect write FOnIncludeDirect;
    property OnIfDirect: TDirectiveEvent read FOnIfDirect write FOnIfDirect;
    property OnIfEndDirect: TDirectiveEvent read FOnIfEndDirect write FOnIfEndDirect;
    property OnElseIfDirect: TDirectiveEvent read FOnElseIfDirect write FOnElseIfDirect;
    property OnResourceDirect: TDirectiveEvent read FOnResourceDirect write FOnResourceDirect;
    property OnUnDefDirect: TDirectiveEvent read FOnUnDefDirect write FOnUnDefDirect;
    property AsmCode: Boolean read FAsmCode write FAsmCode;
    property DirectiveParamOrigin: PChar read FDirectiveParamOrigin;
    property UseDefines: Boolean read FUseDefines write FUseDefines;
    property FPCSyntax: Boolean read FFPCSyntax write SetFPCSyntax;
    property SourceMode: string read FSourceMode write SetSourceMode;
    property CurrentRoutine: string read FCurrentRoutine write FCurrentRoutine;
    property UsedExpansion: Boolean read FUsedExpansion;
    property ScopedEnums: Boolean read FScopedEnums;
    property IncludeHandler: IIncludeHandler read FIncludeHandler write FIncludeHandler;
    property FileName: string read GetFileName write SetFileName;
  end;

  TmwPasLex = class(TmwBasePasLex)
  private
    FAheadLex: TmwBasePasLex;
    function GetAheadExID: TptTokenKind;
    function GetAheadGenID: TptTokenKind;
    function GetAheadToken: string;
    function GetAheadTokenID: TptTokenKind;
  protected
    procedure SetOrigin(const NewValue: string); override;
  public
    constructor Create;
    destructor Destroy; override;
    procedure InitAhead;
    procedure AheadNext;
    property AheadLex: TmwBasePasLex read FAheadLex;
    property AheadToken: string read GetAheadToken;
    property AheadTokenID: TptTokenKind read GetAheadTokenID;
    property AheadExID: TptTokenKind read GetAheadExID;
    property AheadGenID: TptTokenKind read GetAheadGenID;
  end;

implementation

uses
  StrUtils, Math;

procedure MakeIdentTable;
var
  I, J: Char;
begin
  for I := #0 to #127 do
  begin
    Identifiers[I]:= CharInSet(I,['_', '0'..'9', 'a'..'z', 'A'..'Z']);
    J := UpCase(I);
    case J of
      'A'..'Z', '_': mHashTable[I] := Ord(J) - 64;
    else
      mHashTable[Char(I)] := 0;
    end;
  end;
end;

function TmwBasePasLex.CharAhead: Char;
begin
  RunAhead := FBuffer.Run;
  while (FBuffer.Buf[RunAhead] > #0) and (FBuffer.Buf[RunAhead] < #33) do
    Inc(RunAhead);
  Result := FBuffer.Buf[RunAhead];
end;

procedure TmwBasePasLex.ResetConditionalStack;
var
  Frame: PDefineRec;
begin
  while FTopDefineRec <> nil do
  begin
    Frame := FTopDefineRec;
    FTopDefineRec := Frame^.Next;
    Dispose(Frame);
  end;
  FDefineStack := 0;
end;

procedure TmwBasePasLex.ScanNestedComment(AnsiStyle:Boolean);
var Stack: array[0..1023] of Char; Depth,BeginRun,CloseLength:Integer; Text:string;
begin
  Depth:=1; CloseLength:=1;
  if AnsiStyle then begin Stack[0]:='('; Inc(FBuffer.Run,2); FTokenID:=ptAnsiComment; end
  else begin Stack[0]:='{'; Inc(FBuffer.Run); FTokenID:=ptBorComment; end;
  BeginRun:=FBuffer.Run;
  while Depth>0 do
    case FBuffer.Buf[FBuffer.Run] of
      #0: raise EConditionalExpressionError.Create('Unterminated nested comment');
      '{','(':
        begin
          // FPC nests matching delimiters only; the other style is plain text.
          if ((Stack[0]='{') and (FBuffer.Buf[FBuffer.Run]='{')) or
            ((Stack[0]='(') and (FBuffer.Buf[FBuffer.Run]='(') and (FBuffer.Buf[FBuffer.Run+1]='*')) then
          begin
            if Depth=Length(Stack) then raise EConditionalExpressionError.Create('Comment nesting limit exceeded');
            Stack[Depth]:=FBuffer.Buf[FBuffer.Run]; Inc(Depth);
            if FBuffer.Buf[FBuffer.Run]='(' then Inc(FBuffer.Run);
          end;
          Inc(FBuffer.Run);
        end;
      '}':
        begin
          if Stack[Depth-1]='{' then begin Dec(Depth); CloseLength:=1; end;
          Inc(FBuffer.Run);
        end;
      '*':
        begin
          if (Stack[Depth-1]='(') and (FBuffer.Buf[FBuffer.Run+1]=')') then
          begin Dec(Depth); Inc(FBuffer.Run); CloseLength:=2; end;
          Inc(FBuffer.Run);
        end;
      #10,#13:
        begin
          if (FBuffer.Buf[FBuffer.Run]=#13) and (FBuffer.Buf[FBuffer.Run+1]=#10) then Inc(FBuffer.Run);
          Inc(FBuffer.Run); Inc(FBuffer.LineNumber); Inc(FLineSeq); FBuffer.LinePos:=FBuffer.Run;
        end;
    else Inc(FBuffer.Run);
    end;
  FCommentState:=csNo;
  if Assigned(FOnComment) then
  begin SetString(Text,FBuffer.Buf+BeginRun,FBuffer.Run-BeginRun-CloseLength); DoOnComment(Text); end;
end;

procedure TmwBasePasLex.SetFPCSyntax(Value:Boolean);
begin
  FFPCSyntax:=Value;
  SetSourceMode(FSourceMode);
end;

procedure TmwBasePasLex.SetSourceMode(const Value: string);
var Mode:string;
begin
  Mode:=LowerCase(Trim(Value));
  if (Mode<>'fpc') and (Mode<>'objfpc') and (Mode<>'delphi') and
    (Mode<>'delphiunicode') and (Mode<>'tp') and (Mode<>'iso') and
    (Mode<>'extendedpascal') and (Mode<>'macpas') then
    raise EArgumentException.Create('Unsupported Pascal source mode');
  FSourceMode:=Mode;
  FNestedComments:=FFPCSyntax and ((Mode='fpc') or (Mode='objfpc'));
end;

procedure TmwBasePasLex.SetIncludeValues(const Values: TArray<string>);
var Value: string; I,N,J: Integer;
begin
  FIncludeValues:=nil;
  for Value in Values do
  begin
    I:=Pos('=',Value);
    if I<2 then raise EArgumentException.Create('Include values require NAME=text');
    for J:=1 to I-1 do
      if not CharInSet(Value[J],['A'..'Z','a'..'z','_','0'..'9']) or
        ((J=1) and CharInSet(Value[J],['0'..'9'])) then
        raise EArgumentException.Create('Invalid compiler include value name');
    if SameText(Copy(Value,1,I-1),'FILE') or SameText(Copy(Value,1,I-1),'LINE') or
      SameText(Copy(Value,1,I-1),'CURRENTROUTINE') then
      raise EArgumentException.Create('Cannot override a source-derived include value');
    N:=Length(FIncludeValues); SetLength(FIncludeValues,N+1);
    FIncludeValues[N].Name:=UpperCase(Copy(Value,1,I-1));
    FIncludeValues[N].Value:=Copy(Value,I+1,MaxInt);
    for J:=0 to N-1 do
      if FIncludeValues[J].Name=FIncludeValues[N].Name then
        raise EArgumentException.Create('Duplicate compiler include value');
  end;
end;

function TmwBasePasLex.TryIncludeValue(const Name: string; out Value: string): Boolean;
var I: Integer; Physical: PBufferRec;
begin
  Result:=True; Physical:=FBuffer;
  while Physical.IsExpansion and Assigned(Physical.Next) do Physical:=Physical.Next;
  if SameText(Name,'FILE') then Value:=Physical.FileName
  else if SameText(Name,'LINE') then Value:=IntToStr(Physical.LineNumber+1)
  else if SameText(Name,'CURRENTROUTINE') and (FCurrentRoutine<>'') then Value:=FCurrentRoutine
  else
  begin
    for I:=0 to High(FIncludeValues) do
      if SameText(FIncludeValues[I].Name,Name) then begin Value:=FIncludeValues[I].Value; Exit; end;
    Result:=False;
  end;
end;

procedure TmwBasePasLex.DefineScalar(const Text:string);
var Name,Value:string; I,N,J:Integer; Number:Int64; BooleanScalar:Boolean;
begin
  I:=Pos(':=',Text);
  if I<2 then raise EConditionalExpressionError.Create('SETC requires NAME := value');
  Name:=UpperCase(Trim(Copy(Text,1,I-1))); Value:=Trim(Copy(Text,I+2,MaxInt));
  if Name='' then raise EConditionalExpressionError.Create('Empty SETC identifier');
  for J:=1 to Length(Name) do
    if not CharInSet(Name[J],['A'..'Z','_','0'..'9']) or
      ((J=1) and CharInSet(Name[J],['0'..'9'])) then
      raise EConditionalExpressionError.Create('Invalid SETC identifier');
  if (Name='TRUE') or (Name='FALSE') or (Name='COMPILERVERSION') or
    (Name='RTLVERSION') or (Name='DEFINED') or (Name='DECLARED') or (Name='SIZEOF') or
    (Name='HIGH') or (Name='LOW') or (Name='UNDEFINED') or
    (Name='NOT') or (Name='AND') or (Name='OR') or (Name='XOR') then
    raise EConditionalExpressionError.Create('SETC shadows a built-in: '+Name);
  BooleanScalar:=False;
  if not TryStrToInt64(Value,Number) then
  begin
    N:=-1;
    for J:=0 to High(FConditionalValues) do
      if SameText(FConditionalValues[J].Name,Value) then begin N:=J; Break; end;
    if N>=0 then
    begin Number:=FConditionalValues[N].Value; BooleanScalar:=FConditionalValues[N].IsBoolean; end
    else
    begin
      // Do not silently coerce unsupported SETC integer expressions to truth.
      if EvaluateConditionalExpression(Value) then Number:=1 else Number:=0;
      BooleanScalar:=True;
    end;
  end;
  if not IsDefined(Name) then AddDefine(Name);
  for I:=0 to High(FConditionalValues) do
    if FConditionalValues[I].Name=Name then
    begin
      FConditionalValues[I].Value:=Number; FConditionalValues[I].IsBoolean:=BooleanScalar;
      FConditionalValues[I].SourceDefined:=True; Exit;
    end;
  N:=Length(FConditionalValues); SetLength(FConditionalValues,N+1);
  FConditionalValues[N].Name:=Name; FConditionalValues[N].Value:=Number;
  FConditionalValues[N].IsBoolean:=BooleanScalar;
  FConditionalValues[N].SourceDefined:=True;
end;

procedure TmwBasePasLex.DefineText(const Text: string);
var I,J,N: Integer; Name,Value: string;
begin
  I:=Pos(':=',Text);
  if not FFPCSyntax or (I=0) then begin AddDefine(Text); Exit; end;
  Name:=Trim(Copy(Text,1,I-1)); Value:=Copy(Text,I+2,MaxInt);
  if Name='' then raise EConditionalExpressionError.Create('Empty replacement macro name');
  for J:=1 to Length(Name) do
    if not (CharInSet(Name[J],['A'..'Z','a'..'z','_','0'..'9'])) or
       ((J=1) and CharInSet(Name[J],['0'..'9'])) then
      raise EConditionalExpressionError.Create('Only object-like replacement macros are supported');
  AddDefine(Name);
  for J:=0 to High(FTextMacros) do
    if SameText(FTextMacros[J].Name,Name) then begin FTextMacros[J].Value:=Value; Exit; end;
  N:=Length(FTextMacros); SetLength(FTextMacros,N+1);
  FTextMacros[N].Name:=Name; FTextMacros[N].Value:=Value;
end;

procedure TmwBasePasLex.PushExpansion(const Text, Name: string);
var Parent,NewBuffer: PBufferRec; Depth,Line,Column: Integer; Content:string;
begin
  Parent:=FBuffer; Depth:=0;
  while Assigned(Parent) do
  begin
    Inc(Depth);
    if (Depth>64) or (Parent.IsExpansion and SameText(Parent.ExpansionName,Name)) then
      raise EIncludeError.Create('Recursive or excessively nested macro expansion');
    Parent:=Parent.Next;
  end;
  if Pos(#0,Text)>0 then raise EIncludeError.Create('NUL in macro replacement');
  if Length(Text)>1048576 then raise EIncludeError.Create('Macro definition size limit exceeded');
  Inc(FExpandedCharacters,Length(Text));
  if FExpandedCharacters>8388608 then
    raise EIncludeError.Create('Macro expansion size limit exceeded');
  FUsedExpansion:=True;
  Line:=PosXY.Y; Column:=PosXY.X;
  if Assigned(FOnSourceBoundary) then FOnSourceBoundary(Self,sbInclude);
  if Text='' then begin Next; Exit; end;
  Content:=Text+#13#10;
  New(NewBuffer); NewBuffer.IsExpansion:=True; NewBuffer.ExpansionName:=Name;
  NewBuffer.ExpansionLine:=Line; NewBuffer.ExpansionColumn:=Column;
  NewBuffer.SourceId:=-1; NewBuffer.PhysicalLength:=Length(Text);
  NewBuffer.SharedBuffer:=False; NewBuffer.Next:=FBuffer;
  NewBuffer.LineNumber:=0; NewBuffer.LinePos:=0; NewBuffer.Run:=0;
  NewBuffer.FileName:=FBuffer.FileName;
  GetMem(NewBuffer.Buf,(Length(Content)+1)*SizeOf(Char)); StrPCopy(NewBuffer.Buf,Content);
  FBuffer:=NewBuffer; Next;
end;

procedure TmwBasePasLex.SetConditionalIntrinsics(const Values: TArray<string>);
var Entry, Name, Operation, Identifier: string; I,J,N,Open:Integer; Number:Int64;
begin
  FConditionalIntrinsics:=nil;
  for Entry in Values do
  begin
    I:=Pos('=',Entry); Name:=UpperCase(Trim(Copy(Entry,1,I-1)));
    Open:=Pos('(',Name);
    if (I=0) or (Open<2) or (Name='') then
      raise EArgumentException.Create('Conditional intrinsics require HIGH/LOW/SIZEOF(identifier)=integer');
    if (Name[Length(Name)]<>')') or not TryStrToInt64(Trim(Copy(Entry,I+1,MaxInt)),Number) then
      raise EArgumentException.Create('Conditional intrinsics require HIGH/LOW/SIZEOF(identifier)=integer');
    Operation:=Trim(Copy(Name,1,Open-1));
    if (Operation<>'HIGH') and (Operation<>'LOW') and (Operation<>'SIZEOF') then
      raise EArgumentException.Create('Unsupported conditional intrinsic');
    if (Operation='SIZEOF') and (Number<0) then
      raise EArgumentException.Create('SIZEOF results must be nonnegative');
    Identifier:=Trim(Copy(Name,Open+1,Length(Name)-Open-1));
    if Identifier='' then raise EArgumentException.Create('Missing conditional intrinsic identifier');
    for J:=1 to Length(Identifier) do
    begin
      if not CharInSet(Identifier[J],['A'..'Z','_','0'..'9','.']) then
        raise EArgumentException.Create('Invalid conditional intrinsic identifier');
      if J=1 then
      begin
        if CharInSet(Identifier[J],['0'..'9','.']) then
          raise EArgumentException.Create('Invalid conditional intrinsic identifier');
      end
      else if (Identifier[J-1]='.') and CharInSet(Identifier[J],['0'..'9','.']) then
        raise EArgumentException.Create('Invalid conditional intrinsic identifier');
    end;
    if Identifier[Length(Identifier)]='.' then
      raise EArgumentException.Create('Invalid conditional intrinsic identifier');
    Name:=Operation+'('+Identifier+')';
    for J:=0 to High(FConditionalIntrinsics) do
      if FConditionalIntrinsics[J].Name=Name then
        raise EArgumentException.Create('Duplicate conditional intrinsic');
    N:=Length(FConditionalIntrinsics); SetLength(FConditionalIntrinsics,N+1);
    FConditionalIntrinsics[N].Name:=Name; FConditionalIntrinsics[N].Value:=Number;
  end;
end;

procedure TmwBasePasLex.SetConditionalValues(const Values: TArray<string>);
var Value, Name: string; I, J, N: Integer; Number: Int64;
begin
  FConditionalValues:=nil;
  for Value in Values do
  begin
    I:=Pos('=',Value); Name:=UpperCase(Trim(Copy(Value,1,I-1)));
    if (I=0) or (Name='') or not TryStrToInt64(Trim(Copy(Value,I+1,MaxInt)),Number) then
      raise EArgumentException.Create('Conditional values require NAME=integer');
    for J:=1 to Length(Name) do
      if not (Name[J] in ['A'..'Z','_','0'..'9']) or ((J=1) and (Name[J] in ['0'..'9'])) then
        raise EArgumentException.Create('Invalid conditional value identifier');
    if (Name='TRUE') or (Name='FALSE') or (Name='COMPILERVERSION') or
      (Name='RTLVERSION') or (Name='DEFINED') or (Name='DECLARED') or (Name='SIZEOF') or
      (Name='HIGH') or (Name='LOW') or (Name='UNDEFINED') or
      (Name='NOT') or (Name='AND') or (Name='OR') or (Name='XOR') then
      raise EArgumentException.Create('Conditional value shadows a built-in: '+Name);
    for J:=0 to High(FConditionalValues) do
      if FConditionalValues[J].Name=Name then
        raise EArgumentException.Create('Duplicate conditional value: '+Name);
    N:=Length(FConditionalValues); SetLength(FConditionalValues,N+1);
    FConditionalValues[N].Name:=Name; FConditionalValues[N].Value:=Number;
    FConditionalValues[N].IsBoolean:=False;
    FConditionalValues[N].SourceDefined:=False;
  end;
end;

procedure TmwBasePasLex.SetCompilerSwitches(const Switches: TArray<string>);
var Value: string;
begin
  FillChar(FCompilerSwitches,SizeOf(FCompilerSwitches),0);
  FSwitchStack:=nil;
  for Value in Switches do
  begin
    if (Length(Value)<>2) or not (UpCase(Value[1]) in ['A'..'Z']) or
      not (Value[2] in ['+','-','?']) then
      raise EArgumentException.Create('Compiler switches require a letter and +, - or ?');
    if Value[2]='?' then FCompilerSwitches[Ord(UpCase(Value[1]))-Ord('A')]:=3
    else ApplySwitchDirective(Value);
  end;
end;

procedure TmwBasePasLex.ApplySwitchDirective(const Text: string);
var Value, Name, Setting: string; I, N: Integer; Snapshot: TBytes;
begin
  Value:=UpperCase(Trim(Text));
  if Value='PUSH' then
  begin
    SetLength(Snapshot,26);
    Move(FCompilerSwitches[0],Snapshot[0],26);
    N:=Length(FSwitchStack); SetLength(FSwitchStack,N+1); FSwitchStack[N]:=Snapshot;
    Exit;
  end;
  if Value='POP' then
  begin
    N:=Length(FSwitchStack);
    if N=0 then raise EConditionalExpressionError.Create('Compiler switch POP without PUSH');
    Move(FSwitchStack[N-1][0],FCompilerSwitches[0],26);
    SetLength(FSwitchStack,N-1); Exit;
  end;
  // Only known Boolean aliases alter IFOPT state; numeric layout directives do not.
  I:=Pos(' ',Value);
  if I>0 then
  begin
    Name:=Copy(Value,1,I-1); Setting:=Trim(Copy(Value,I+1,MaxInt));
    if Name='RANGECHECKS' then Value:='R'
    else if Name='OVERFLOWCHECKS' then Value:='Q'
    else if Name='OPTIMIZATION' then Value:='O'
    else if Name='ASSERTIONS' then Value:='C'
    else if Name='BOOLEVAL' then Value:='B'
    else if Name='IOCHECKS' then Value:='I'
    else if Name='LONGSTRINGS' then Value:='H'
    else if Name='TYPEDADDRESS' then Value:='T'
    else if Name='WRITEABLECONST' then Value:='J'
    else if Name='STACKFRAMES' then Value:='W'
    else Exit;
    if Setting='ON' then Value:=Value+'+'
    else if Setting='OFF' then Value:=Value+'-' else Exit;
  end;
  while Value<>'' do
  begin
    if (Length(Value)<2) or not (Value[1] in ['A'..'Z']) or
      not (Value[2] in ['+','-']) then Exit;
    I:=Ord(Value[1])-Ord('A');
    if FCompilerSwitches[I]<>3 then
      if Value[2]='+' then FCompilerSwitches[I]:=2 else FCompilerSwitches[I]:=1;
    Delete(Value,1,2); Value:=Trim(Value);
    if Value='' then Exit;
    if Value[1]<>',' then Exit;
    Delete(Value,1,1); Value:=Trim(Value);
  end;
end;

function TmwBasePasLex.EvaluateIfOpt(const Text: string): Boolean;
var Value: string; State: Byte;
begin
  Value:=UpperCase(Trim(Text));
  if (Length(Value)<>2) or not (Value[1] in ['A'..'Z']) or
    not (Value[2] in ['+','-']) then
    raise EConditionalExpressionError.Create('IFOPT requires a letter and + or -');
  State:=FCompilerSwitches[Ord(Value[1])-Ord('A')];
  if State=0 then raise EConditionalExpressionError.Create('IFOPT requires compiler switch context: '+Value[1]);
  Result:=(State<>3) and ((State=2)=(Value[2]='+'));
end;

procedure TmwBasePasLex.ClearDefines;
var I:Integer;
begin
  ResetConditionalStack;
  FDefines := nil;
  FTextMacros:=nil; FMacrosEnabled:=False;
  for I:=High(FConditionalValues) downto 0 do
    if FConditionalValues[I].SourceDefined then
    begin
      FConditionalValues[I]:=FConditionalValues[High(FConditionalValues)];
      SetLength(FConditionalValues,Length(FConditionalValues)-1);
    end;
end;

procedure TmwBasePasLex.CloneDefinesFrom(ALexer: TmwBasePasLex);
var
  Frame, LastFrame, SourceFrame: PDefineRec;
begin
  ClearDefines;
  FDefines := Copy(ALexer.FDefines);
  FTextMacros:=Copy(ALexer.FTextMacros); FIncludeValues:=Copy(ALexer.FIncludeValues);
  FFPCSyntax:=ALexer.FFPCSyntax; FMacrosEnabled:=ALexer.FMacrosEnabled;
  FNestedComments:=ALexer.FNestedComments;
  FSourceMode:=ALexer.FSourceMode; FCurrentRoutine:=ALexer.FCurrentRoutine;
  FUsedExpansion:=ALexer.FUsedExpansion; FExpandedCharacters:=ALexer.FExpandedCharacters;
  FConditionalValues := Copy(ALexer.FConditionalValues);
  FConditionalIntrinsics := Copy(ALexer.FConditionalIntrinsics);
  FCompilerSwitches := ALexer.FCompilerSwitches;
  FSwitchStack := Copy(ALexer.FSwitchStack);
  FTargetCompilerVersion := ALexer.FTargetCompilerVersion;
  FTargetRTLVersion := ALexer.FTargetRTLVersion;
  FUseDefines := ALexer.FUseDefines;
  FOnResolveDeclaration := ALexer.FOnResolveDeclaration;
  FIncludeHandler := ALexer.FIncludeHandler;
  FDefineStack := ALexer.FDefineStack;

  Frame := nil;
  LastFrame := nil;
  SourceFrame := ALexer.FTopDefineRec;
  while SourceFrame <> nil do
  begin
    New(Frame);
    if FTopDefineRec = nil then
      FTopDefineRec := Frame
    else
      LastFrame^.Next := Frame;
    Frame^.Defined := SourceFrame^.Defined;
    Frame^.ElseSeen := SourceFrame^.ElseSeen;
    Frame^.StartCount := SourceFrame^.StartCount;
    LastFrame := Frame;

    SourceFrame := SourceFrame^.Next;
  end;
  if Frame <> nil then
    Frame^.Next := nil;
end;

function TmwBasePasLex.GetPosXY: TTokenPoint;
begin
  Result.LineSeq := FLineSeq;
  Result.Y := FTokenLine + 1;
  Result.X := FTokenPos - FTokenLinePos + 1;
  if FBuffer.IsExpansion then
  begin Result.Y:=FBuffer.ExpansionLine; Result.X:=FBuffer.ExpansionColumn; end;
end;

function TmwBasePasLex.GetRunPos: Integer;
begin
  Result := FBuffer.Run;
end;

procedure TmwBasePasLex.InitIdent;
var
  I: Integer;
begin
  for I := 0 to 191 do
    case I of
      9: FIdentFuncTable[I] := Func9;
      15: FIdentFuncTable[I] := Func15;
      19: FIdentFuncTable[I] := Func19;
      20: FIdentFuncTable[I] := Func20;
      21: FIdentFuncTable[I] := Func21;
      23: FIdentFuncTable[I] := Func23;
      25: FIdentFuncTable[I] := Func25;
      27: FIdentFuncTable[I] := Func27;
      28: FIdentFuncTable[I] := Func28;
      29: FIdentFuncTable[I] := Func29;
      30: FIdentFuncTable[I] := Func30;
      32: FIdentFuncTable[I] := Func32;
      33: FIdentFuncTable[I] := Func33;
      35: FIdentFuncTable[I] := Func35;
      36: FIdentFuncTable[I] := Func36;
      37: FIdentFuncTable[I] := Func37;
      38: FIdentFuncTable[I] := Func38;
      39: FIdentFuncTable[I] := Func39;
      40: FIdentFuncTable[I] := Func40;
      41: FIdentFuncTable[I] := Func41;
      42: FIdentFuncTable[I] := Func42;
      43: FIdentFuncTable[I] := Func43;
      44: FIdentFuncTable[I] := Func44;
      45: FIdentFuncTable[I] := Func45;
      46: FIdentFuncTable[I] := Func46;
      47: FIdentFuncTable[I] := Func47;
      49: FIdentFuncTable[I] := Func49;
      52: FIdentFuncTable[I] := Func52;
      54: FIdentFuncTable[I] := Func54;
      55: FIdentFuncTable[I] := Func55;
      56: FIdentFuncTable[I] := Func56;
      57: FIdentFuncTable[I] := Func57;
      58: FIdentFuncTable[I] := Func58;
      59: FIdentFuncTable[I] := Func59;
      60: FIdentFuncTable[I] := Func60;
      61: FIdentFuncTable[I] := Func61;
      62: FIdentFuncTable[I] := Func62;
      63: FIdentFuncTable[I] := Func63;
      64: FIdentFuncTable[I] := Func64;
      65: FIdentFuncTable[I] := Func65;
      66: FIdentFuncTable[I] := Func66;
      69: FIdentFuncTable[I] := Func69;
      71: FIdentFuncTable[I] := Func71;
      72: FIdentFuncTable[I] := Func72;
      73: FIdentFuncTable[I] := Func73;
      75: FIdentFuncTable[I] := Func75;
      76: FIdentFuncTable[I] := Func76;
      78: FIdentFuncTable[I] := Func78;
      79: FIdentFuncTable[I] := Func79;
      81: FIdentFuncTable[I] := Func81;
      84: FIdentFuncTable[I] := Func84;
      85: FIdentFuncTable[I] := Func85;
      86: FIdentFuncTable[I] := Func86;
      87: FIdentFuncTable[I] := Func87;
      88: FIdentFuncTable[I] := Func88;
      89: FIdentFuncTable[I] := Func89;
      91: FIdentFuncTable[I] := Func91;
      92: FIdentFuncTable[I] := Func92;
      94: FIdentFuncTable[I] := Func94;
      95: FIdentFuncTable[I] := Func95;
      96: FIdentFuncTable[I] := Func96;
      97: FIdentFuncTable[I] := Func97;
      98: FIdentFuncTable[I] := Func98;
      99: FIdentFuncTable[I] := Func99;
      100: FIdentFuncTable[I] := Func100;
      101: FIdentFuncTable[I] := Func101;
      102: FIdentFuncTable[I] := Func102;
      103: FIdentFuncTable[I] := Func103;
      104: FIdentFuncTable[I] := Func104;
      105: FIdentFuncTable[I] := Func105;
      106: FIdentFuncTable[I] := Func106;
      107: FIdentFuncTable[I] := Func107;
      108: FIdentFuncTable[I] := Func108;
      112: FIdentFuncTable[I] := Func112;
      117: FIdentFuncTable[I] := Func117;
      123: FIdentFuncTable[I] := Func123;
      125: FIdentFuncTable[I] := Func125;
      126: FIdentFuncTable[I] := Func126;
      127: FIdentFuncTable[I] := Func127;
      128: FIdentFuncTable[I] := Func128;
      129: FIdentFuncTable[I] := Func129;
      130: FIdentFuncTable[I] := Func130;
      132: FIdentFuncTable[I] := Func132;
      133: FIdentFuncTable[I] := Func133;
      136: FIdentFuncTable[I] := Func136;
      141: FIdentFuncTable[I] := Func141;
      142: FIdentFuncTable[I] := Func142;
      143: FIdentFuncTable[I] := Func143;
      166: FIdentFuncTable[I] := Func166;
      167: FIdentFuncTable[I] := Func167;
      168: FIdentFuncTable[I] := Func168;
      191: FIdentFuncTable[I] := Func191;
    else
      FIdentFuncTable[I] := AltFunc;
    end;
end;

function TmwBasePasLex.KeyHash: Integer;
begin
  Result := 0;
  while IsIdentifiers(FBuffer.Buf[FBuffer.Run]) do
  begin
    Inc(Result, HashValue(FBuffer.Buf[FBuffer.Run]));
    Inc(FBuffer.Run);
  end;
end;

function TmwBasePasLex.KeyComp(const aKey: string): Boolean;
var
  I: Integer;
  Temp: PChar;
begin
  if Length(aKey) = TokenLen then
  begin
    Temp := FBuffer.Buf + FTokenPos;
    Result := True;
    for i := 1 to TokenLen do
    begin
      if mHashTable[Temp^] <> mHashTable[aKey[i]] then
      begin
        Result := False;
        Break;
      end;
      Inc(Temp);
    end;
  end
  else
    Result := False;
end;

function TmwBasePasLex.Func9: tptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Add') then
    FExID := ptAdd;
end;

function TmwBasePasLex.Func15: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('If') then Result := ptIf;
end;

function TmwBasePasLex.Func19: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Do') then Result := ptDo
  else if KeyComp('And') then Result := ptAnd;
end;

function TmwBasePasLex.Func20: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('As') and not (FFPCSyntax and ((FSourceMode='fpc') or (FSourceMode='tp') or (FSourceMode='iso') or (FSourceMode='extendedpascal'))) then Result := ptAs;
end;

function TmwBasePasLex.Func21: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Of') then Result := ptOf else
    if KeyComp('At') then FExID := ptAt;
end;

function TmwBasePasLex.Func23: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('End') then Result := ptEnd else
    if KeyComp('In') then Result := ptIn;
end;

function TmwBasePasLex.Func25: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Far') then FExID := ptFar;
end;

function TmwBasePasLex.Func27: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Cdecl') then FExID := ptCdecl;
end;

function TmwBasePasLex.Func28: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Read') then FExID := ptRead else
    if KeyComp('Case') then Result := ptCase else
      if KeyComp('Is') then Result := ptIs;
end;

function TmwBasePasLex.Func29: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('On') then FExID := ptOn;
end;

function TmwBasePasLex.Func30: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Char') then FExID := ptChar;
end;

function TmwBasePasLex.Func32: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('File') then Result := ptFile else
    if KeyComp('Label') then Result := ptLabel else
      if KeyComp('Mod') then Result := ptMod;
end;

function TmwBasePasLex.Func33: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Or') then Result := ptOr
  else if KeyComp('Name') then FExID := ptName
  else if KeyComp('Asm') then Result := ptAsm;
end;

function TmwBasePasLex.Func35: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Nil') then Result := ptNil else
    if KeyComp('To') then Result := ptTo else
      if KeyComp('Div') then Result := ptDiv;
end;

function TmwBasePasLex.Func36: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Real') then FExID := ptReal else
    if KeyComp('Real48') then FExID := ptReal48;
end;

function TmwBasePasLex.Func37: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Begin') then Result := ptBegin else
    if KeyComp('Break') then FExID := ptBreak;
end;

function TmwBasePasLex.Func38: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Near') then FExID := ptNear;
end;

function TmwBasePasLex.Func39: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('For') then Result := ptFor
  else if KeyComp('Shl') then Result := ptShl;
end;

function TmwBasePasLex.Func40: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Packed') then Result := ptPacked;
end;

function TmwBasePasLex.Func41: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Var') then Result := ptVar else
    if KeyComp('Else') then Result := ptElse else
      if KeyComp('Halt') then FExID := ptHalt;
end;

function TmwBasePasLex.Func42: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Final') then
    FExID := ptFinal; //TODO: Is this supposed to be an ExID?
end;

function TmwBasePasLex.Func43: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Int64') then FExID := ptInt64
  else if KeyComp('local') then FExID := ptLocal
  else if KeyComp('align') then FExID := ptAlign;
end;

function TmwBasePasLex.Func44: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Set') then Result := ptSet else
    if KeyComp('Package') then FExID := ptPackage;
end;

function TmwBasePasLex.Func45: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Shr') then Result := ptShr;
end;

function TmwBasePasLex.Func46: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('PChar') then FExID := ptPChar else
    if KeyComp('Sealed') then FExID := ptSealed;
end;

function TmwBasePasLex.Func47: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Then') then Result := ptThen else
    if KeyComp('Comp') then FExID := ptComp;
end;

function TmwBasePasLex.Func49: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Not') then Result := ptNot;
end;

function TmwBasePasLex.Func52: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Byte') then FExID := ptByte else
    if KeyComp('Raise') then Result := ptRaise else
      if KeyComp('Pascal') then FExID := ptPascal;
end;

function TmwBasePasLex.Func54: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Class') then
  begin
    if FFPCSyntax and (FSourceMode='macpas') then FExID:=ptClass
    else Result:=ptClass;
  end;
end;

function TmwBasePasLex.Func55: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Object') then Result := ptObject;
end;

function TmwBasePasLex.Func56: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Index') then FExID := ptIndex else
    if KeyComp('Out') then FExID := ptOut else // bug in Delphi's documentation: OUT is a directive
      if KeyComp('Abort') then FExID := ptAbort else
        if KeyComp('Delayed') then FExID := ptDelayed;
end;

function TmwBasePasLex.Func57: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('While') then Result := ptWhile
  else if KeyComp('Xor') then Result := ptXor
  else if KeyComp('Goto') then Result := ptGoto;
end;

function TmwBasePasLex.Func58: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Exit') then FExID := ptExit;
end;

function TmwBasePasLex.Func59: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Safecall') then FExID := ptSafecall else
    if KeyComp('Double') then FExID := ptDouble;
end;

function TmwBasePasLex.Func60: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('With') then Result := ptWith else
    if KeyComp('Word') then FExID := ptWord;
end;

function TmwBasePasLex.Func61: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Dispid') then FExID := ptDispid;
end;

function TmwBasePasLex.Func62: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Cardinal') then FExID := ptCardinal;
end;

function TmwBasePasLex.Func63: TptTokenKind;
begin
  Result := ptIdentifier;
  case FBuffer.Buf[FTokenPos] of
    'P', 'p': if KeyComp('Public') then FExID := ptPublic;
    'A', 'a': if KeyComp('Array') then Result := ptArray;
    'T', 't': if KeyComp('Try') then Result := ptTry;
    'R', 'r': if KeyComp('Record') then Result := ptRecord;
    'I', 'i': if KeyComp('Inline') then
              begin
                if not (FFPCSyntax and ((FSourceMode='fpc') or (FSourceMode='tp') or (FSourceMode='iso') or (FSourceMode='extendedpascal'))) then Result := ptInline;
                FExID := ptInline;
              end;
  end;
end;

function TmwBasePasLex.Func64: TptTokenKind;
begin
  Result := ptIdentifier;
  case FBuffer.Buf[FTokenPos] of
    'B', 'b': if KeyComp('Boolean') then FExID := ptBoolean;
    'D', 'd': if KeyComp('DWORD') then FExID := ptDWORD;
    'U', 'u': if KeyComp('Uses') then Result := ptUses else
                if KeyComp('Unit') then Result := ptUnit;
    'H', 'h': if KeyComp('Helper') then FExID := ptHelper;
  end;
end;

function TmwBasePasLex.Func65: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Repeat') then Result := ptRepeat;
end;

function TmwBasePasLex.Func66: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Single') then FExID := ptSingle else
    if KeyComp('Type') then Result := ptType else
      if KeyComp('Unsafe') then FExID := ptUnsafe;
end;

function TmwBasePasLex.Func69: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Default') then FExID := ptDefault else
    if KeyComp('Dynamic') then FExID := ptDynamic else
      if KeyComp('Message') then FExID := ptMessage;
end;

function TmwBasePasLex.Func71: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('WideChar') then FExID := ptWideChar else
    if KeyComp('Stdcall') then FExID := ptStdcall else
      if KeyComp('Const') then Result := ptConst;
end;

function TmwBasePasLex.Func72: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Static') then FExID := ptStatic else
    if KeyComp('WinApi') then FExID := ptWinApi;
end;

function TmwBasePasLex.Func73: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Except') then Result := ptExcept else
  if KeyComp('AnsiChar') then FExId := ptAnsiChar else
  if KeyComp('Extdecl') then FExID := ptExtdecl;
end;

function TmwBasePasLex.Func75: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Write') then FExID := ptWrite;
end;

function TmwBasePasLex.Func76: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Until') then Result := ptUntil;
end;

function TmwBasePasLex.Func78: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Integer') then FExID := ptInteger else
    if KeyComp('Remove') then FExID := ptRemove;
end;

function TmwBasePasLex.Func79: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Finally') then Result := ptFinally else
    if KeyComp('Reference') then FExID := ptReference;
end;

function TmwBasePasLex.Func81: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Extended') then FExID := ptExtended else
    if KeyComp('Stored') then FExID := ptStored else
      if KeyComp('Interface') then Result := ptInterface else
        if KeyComp('Deprecated') then FExID := ptDeprecated;
end;

function TmwBasePasLex.Func84: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Abstract') then FExID := ptAbstract;
end;

function TmwBasePasLex.Func85: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Library') then Result := ptLibrary else
    if KeyComp('Forward') then FExID := ptForward else
      if KeyComp('Variant') then FExID := ptVariant;
end;

function TmwBasePasLex.Func87: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('String') then Result := ptString;
end;

function TmwBasePasLex.Func88: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Program') then Result := ptProgram;
end;

function TmwBasePasLex.Func89: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Strict') then FExID := ptStrict;
end;

function TmwBasePasLex.Func91: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Downto') then Result := ptDownto else
    if KeyComp('Private') then FExID := ptPrivate else
      if KeyComp('Longint') then FExID := ptLongint;
end;

function TmwBasePasLex.Func92: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Inherited') then Result := ptInherited else
    if KeyComp('LongBool') then FExID := ptLongBool else
      if KeyComp('Overload') then FExID := ptOverload;
end;

function TmwBasePasLex.Func94: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Resident') then FExID := ptResident else
    if KeyComp('Readonly') then FExID := ptReadonly else
      if KeyComp('Assembler') then FExID := ptAssembler;
end;

function TmwBasePasLex.Func95: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Contains') then FExID := ptContains
  else if KeyComp('Absolute') then FExID := ptAbsolute
  else if KeyComp('Dependency') then FExID := ptDependency; //#240
end;

function TmwBasePasLex.Func96: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('ByteBool') then FExID := ptByteBool else
    if KeyComp('Override') then FExID := ptOverride else
      if KeyComp('Published') then FExID := ptPublished;
end;

function TmwBasePasLex.Func97: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Threadvar') then Result := ptThreadvar;
end;

function TmwBasePasLex.Func98: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Export') then FExID := ptExport else
    if KeyComp('Nodefault') then FExID := ptNodefault;
end;

function TmwBasePasLex.Func99: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('External') then FExID := ptExternal;
end;

function TmwBasePasLex.Func100: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Automated') then FExID := ptAutomated else
    if KeyComp('Smallint') then FExID := ptSmallint;
end;

function TmwBasePasLex.Func101: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Register') then FExID:= ptRegister
  else if KeyComp('Platform') then FExID:= ptPlatform
  else if KeyComp('Continue') then FExID:= ptContinue;
end;

function TmwBasePasLex.Func102: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Function') then Result := ptFunction;
end;

function TmwBasePasLex.Func103: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Virtual') then FExID := ptVirtual;
end;

function TmwBasePasLex.Func104: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('WordBool') then FExID := ptWordBool;
end;

function TmwBasePasLex.Func105: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Procedure') then Result := ptProcedure;
end;

function TmwBasePasLex.Func106: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Protected') then FExID := ptProtected;
end;

function TmwBasePasLex.Func107: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Currency') then FExID := ptCurrency;
end;

function TmwBasePasLex.Func108: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Longword') then FExID := ptLongword else
    if KeyComp('Operator') then FExID := ptOperator;
end;

function TmwBasePasLex.Func112: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Requires') then FExID := ptRequires;
end;

function TmwBasePasLex.Func117: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Exports') then Result:= ptExports
  else if KeyComp('OleVariant') then FExID:= ptOleVariant;
end;

function TmwBasePasLex.Func123: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Shortint') then FExID := ptShortint;
end;

function TmwBasePasLex.Func125: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('noreturn') then FExID := ptNoreturn;
end;

function TmwBasePasLex.Func126: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Implements') then FExID := ptImplements;
end;

function TmwBasePasLex.Func127: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Runerror') then FExID := ptRunError;
end;

function TmwBasePasLex.Func128: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('WideString') then FExID := ptWideString;
end;

function TmwBasePasLex.Func129: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Dispinterface') then Result := ptDispinterface
end;

function TmwBasePasLex.Func130: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('AnsiString') then begin
    FExID := ptAnsiString;
  end;
end;

function TmwBasePasLex.Func132: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Reintroduce') then FExID := ptReintroduce;
end;

function TmwBasePasLex.Func133: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Property') then
  begin
    if FFPCSyntax and (FSourceMode='macpas') then FExID:=ptProperty
    else Result:=ptProperty;
  end;
end;

function TmwBasePasLex.Func136: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Finalization') then Result := ptFinalization;
end;

function TmwBasePasLex.Func141: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Writeonly') then FExID := ptWriteonly;
end;

function TmwBasePasLex.Func142: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('experimental') then FExID := ptExperimental;
end;

function TmwBasePasLex.Func143: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Destructor') then Result := ptDestructor;
end;

function TmwBasePasLex.Func158: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Unicodestring') then begin
    FExID:= ptUnicodeString;
  end;
end;

function TmwBasePasLex.Func166: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Constructor') then Result:= ptConstructor
  else if KeyComp('Implementation') then Result:= ptImplementation;
end;

function TmwBasePasLex.Func167: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('ShortString') then FExID := ptShortString;
end;

function TmwBasePasLex.Func168: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Initialization') then Result := ptInitialization;
end;

function TmwBasePasLex.Func191: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Resourcestring') then Result:= ptResourcestring
  else if KeyComp('Stringresource') then FExID:= ptStringresource;
end;

function TmwBasePasLex.AltFunc: TptTokenKind;
begin
  Result := ptIdentifier;
end;

function TmwBasePasLex.IdentKind: TptTokenKind;
var
  HashKey: Integer;
begin
  HashKey := KeyHash;
  if HashKey < 192 then
    Result := FIdentFuncTable[HashKey]
  else
    Result := ptIdentifier;
end;

procedure TmwBasePasLex.MakeMethodTables;
var
  I: Char;
begin
  for I := #0 to #127 do
    case I of
      #0: FProcTable[I] := NullProc;
      #10: FProcTable[I] := LFProc;
      #13: FProcTable[I] := CRProc;
      #1..#9, #11, #12, #14..#32: FProcTable[I] := SpaceProc;
      '#': FProcTable[I] := AsciiCharProc;
      '$': FProcTable[I] := IntegerProc;
      '%': FProcTable[I] := BinaryIntegerProc;
      #39: FProcTable[I] := StringProc;
      '0'..'9': FProcTable[I] := NumberProc;
      'A'..'Z', 'a'..'z', '_': FProcTable[I] := IdentProc;
      '{': FProcTable[I] := BraceOpenProc;
      '}': FProcTable[I] := BraceCloseProc;
      '!', '"', '&', '('..'/', ':'..'@', '['..'^', '`', '~':
        begin
          case I of
            '(': FProcTable[I] := RoundOpenProc;
            ')': FProcTable[I] := RoundCloseProc;
            '*': FProcTable[I] := StarProc;
            '+': FProcTable[I] := PlusProc;
            ',': FProcTable[I] := CommaProc;
            '-': FProcTable[I] := MinusProc;
            '.': FProcTable[I] := PointProc;
            '/': FProcTable[I] := SlashProc;
            ':': FProcTable[I] := ColonProc;
            ';': FProcTable[I] := SemiColonProc;
            '<': FProcTable[I] := LowerProc;
            '=': FProcTable[I] := EqualProc;
            '>': FProcTable[I] := GreaterProc;
            '@': FProcTable[I] := AddressOpProc;
            '[': FProcTable[I] := SquareOpenProc;
            ']': FProcTable[I] := SquareCloseProc;
            '^': FProcTable[I] := PointerSymbolProc;
            '"': FProcTable[I] := StringDQProc;
            '&': FProcTable[I] := AmpersandOpProc;
          else
            FProcTable[I] := SymbolProc;
          end;
        end;
    else
      FProcTable[I] := UnknownProc;
    end;
end;

constructor TmwBasePasLex.Create;
begin
  inherited Create;
  FSourceMode:='delphi';
  FTargetCompilerVersion := CompilerVersion;
  FTargetRTLVersion := RTLVersion;
  InitIdent;
  MakeMethodTables;
  FExID := ptUnKnown;

  FUseDefines := True;
  FScopedEnums := False;
  FTopDefineRec := nil;
  ClearDefines;

  New(FBuffer);
  FillChar(FBuffer^, SizeOf(TBufferRec), 0);
end;

destructor TmwBasePasLex.Destroy;
var
  OldBuffer: PBufferRec;
begin
  while Assigned(FBuffer) do
  begin
    OldBuffer := FBuffer;
    FBuffer := FBuffer.Next;
    DisposeBuffer(OldBuffer);
  end;

  ClearDefines; //If we don't do this, we get a memory leak
  inherited Destroy;
end;

procedure TmwBasePasLex.DisposeBuffer(Buf: PBufferRec);
begin
  if Assigned(Buf.Buf) and not Buf.SharedBuffer then
    FreeMem(Buf.Buf);
  Dispose(Buf);
end;

procedure TmwBasePasLex.DoOnComment(const CommentText: string);
begin
  if not FUseDefines or (FDefineStack = 0) then
    FOnComment(Self, CommentText);
end;

procedure TmwBasePasLex.DoProcTable(AChar: Char);
begin
  if Ord(AChar) <= 127 then
    FProcTable[AChar]
  else
  begin
    IdentProc;
  end;
end;

procedure TmwBasePasLex.SetOrigin(const NewValue: string);
var
  OldBuffer: PBufferRec;
begin
  while Assigned(FBuffer.Next) do
  begin
    OldBuffer := FBuffer;
    FBuffer := FBuffer.Next;
    DisposeBuffer(OldBuffer);
  end;
  if not FBuffer.SharedBuffer and Assigned(FBuffer.Buf) then
    FreeMem(FBuffer.Buf);
  FBuffer.Buf := nil;
  FBuffer.SharedBuffer := False;
  BufferSize := (Length(NewValue) + 1) * SizeOf(Char);

  GetMem(FBuffer.Buf, BufferSize);
  StrPCopy(FBuffer.Buf, NewValue);
  FUsedExpansion:=False; FExpandedCharacters:=0; FCurrentRoutine:='';
  FNextSourceId := 1;
  FBuffer.SourceId := 1;
  FBuffer.PhysicalLength := Length(NewValue);

  Init;
  Next;
end;

procedure TmwBasePasLex.SetRunPos(const Value: Integer);
begin
  FBuffer.Run := Value;
  Next;
end;

procedure TmwBasePasLex.SetSharedBuffer(SharedBuffer: PBufferRec);
var
  FirstBuffer, LastBuffer, NewBuffer, SourceBuffer, OldBuffer: PBufferRec;
begin
  // Share only the immutable character storage. Lookahead owns its frame
  // records, including the saved positions and filenames of include parents.
  FirstBuffer := nil;
  LastBuffer := nil;
  SourceBuffer := SharedBuffer;
  try
    while Assigned(SourceBuffer) do
    begin
      New(NewBuffer);
      NewBuffer^ := SourceBuffer^;
      NewBuffer.SharedBuffer := True;
      NewBuffer.Next := nil;
      if LastBuffer = nil then
        FirstBuffer := NewBuffer
      else
        LastBuffer.Next := NewBuffer;
      LastBuffer := NewBuffer;
      SourceBuffer := SourceBuffer.Next;
    end;
  except
    while Assigned(FirstBuffer) do
    begin
      OldBuffer := FirstBuffer;
      FirstBuffer := FirstBuffer.Next;
      DisposeBuffer(OldBuffer);
    end;
    raise;
  end;

  while Assigned(FBuffer) do
  begin
    OldBuffer := FBuffer;
    FBuffer := FBuffer.Next;
    DisposeBuffer(OldBuffer);
  end;
  FBuffer := FirstBuffer;
end;

procedure TmwBasePasLex.AddDefine(const ADefine: string);
var
  len: Integer;
begin
  len := Length(FDefines);
  SetLength(FDefines, len + 1);
  FDefines[len] := ADefine;
end;

procedure TmwBasePasLex.AddressOpProc;
begin
  case FBuffer.Buf[FBuffer.Run + 1] of
    '@':
      begin
        FTokenID := ptDoubleAddressOp;
        Inc(FBuffer.Run, 2);
      end;
  else
    begin
      FTokenID := ptAddressOp;
      Inc(FBuffer.Run);
    end;
  end;
end;

procedure TmwBasePasLex.AsciiCharProc;
begin
  FTokenID := ptAsciiChar;
  Inc(FBuffer.Run);
  if FBuffer.Buf[FBuffer.Run] = '$' then
  begin
    Inc(FBuffer.Run);
    while CharInSet(FBuffer.Buf[FBuffer.Run], ['0'..'9', 'A'..'F', 'a'..'f']) do Inc(FBuffer.Run);
  end else
  begin
{$IFDEF SUPPORTS_INTRINSIC_HELPERS}
    while Char(FBuffer.Buf[FBuffer.Run]).IsDigit do
{$ELSE}
    while IsDigit(FBuffer.Buf[FBuffer.Run]) do
{$ENDIF}
      Inc(FBuffer.Run);
  end;
end;

procedure TmwBasePasLex.BraceCloseProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptError;
  if Assigned(FOnMessage) then
    FOnMessage(Self, meError, 'Illegal character', PosXY.X, PosXY.Y);
end;

procedure TmwBasePasLex.BinaryIntegerProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptIntegerConst;
  while CharInSet(FBuffer.Buf[FBuffer.Run], ['0', '1', '_']) do
    Inc(FBuffer.Run);
end;

procedure TmwBasePasLex.BorProc;
var
  BeginRun: Integer;
  CommentText: string;
begin
  FTokenID := ptBorComment;
  case FBuffer.Buf[FBuffer.Run] of
    #0:
      begin
        NullProc;
        if Assigned(FOnMessage) then
          FOnMessage(Self, meError, 'Unexpected file end', PosXY.X, PosXY.Y);
        Exit;
      end;
  end;

  BeginRun := FBuffer.Run;

  while FBuffer.Buf[FBuffer.Run] <> #0 do
    case FBuffer.Buf[FBuffer.Run] of
      '}':
        begin
          FCommentState := csNo;
          Inc(FBuffer.Run);
          Break;
        end;
      #10:
        begin
          Inc(FLineSeq);
          Inc(FBuffer.Run);
          Inc(FBuffer.LineNumber);
          FBuffer.LinePos := FBuffer.Run;
        end;
      #13:
        begin
          Inc(FLineSeq);
          Inc(FBuffer.Run);
          if FBuffer.Buf[FBuffer.Run] = #10 then Inc(FBuffer.Run);
          Inc(FBuffer.LineNumber);
          FBuffer.LinePos := FBuffer.Run;
        end;
    else
      Inc(FBuffer.Run);
    end;

  if Assigned(FOnComment) then
  begin
    SetString(CommentText, PChar(@FBuffer.Buf[BeginRun]), FBuffer.Run - BeginRun - 1);
    DoOnComment(CommentText);
  end;
end;

procedure TmwBasePasLex.BraceOpenProc;
var
  BeginRun: Integer;
  CommentText: string;
begin
  if FFPCSyntax and FNestedComments and (FBuffer.Buf[FBuffer.Run+1]<>'$') then
  begin ScanNestedComment(False); Exit; end;
  case FBuffer.Buf[FBuffer.Run + 1] of
    '$': FTokenID := GetDirectiveKind;
  else
    begin
      FTokenID := ptBorComment;
      FCommentState := csBor;
    end;
  end;

  Inc(FBuffer.Run);
  BeginRun := FBuffer.Run;
  while FBuffer.Buf[FBuffer.Run] <> #0 do
    case FBuffer.Buf[FBuffer.Run] of
      '}':
        begin
          FCommentState := csNo;
          Inc(FBuffer.Run);
          Break;
        end;
      #10:
        begin
          Inc(FLineSeq);
          Inc(FBuffer.Run);
          Inc(FBuffer.LineNumber);
          FBuffer.LinePos := FBuffer.Run;
        end;
      #13:
        begin
          Inc(FLineSeq);
          Inc(FBuffer.Run);
          if FBuffer.Buf[FBuffer.Run] = #10 then Inc(FBuffer.Run);
          Inc(FBuffer.LineNumber);
          FBuffer.LinePos := FBuffer.Run;
        end;
    else
      Inc(FBuffer.Run);
    end;
  if FTokenID = ptBorComment then
  begin
    if Assigned(FOnComment) then
    begin
      SetString(CommentText, PChar(@FBuffer.Buf[BeginRun]), FBuffer.Run - BeginRun - 1);
      DoOnComment(CommentText);
    end;
  end
  else
    ProcessDirective;
end;

procedure TmwBasePasLex.ProcessDirective;
var Text,Name,Param:string; Split:Integer;
begin
  // Both {$...} and (*$...*) have identical conditional semantics.
  if ((FBuffer.Buf[FTokenPos] = '{') and
      (FBuffer.Buf[FBuffer.Run - 1] <> '}')) or
    ((FBuffer.Buf[FTokenPos] = '(') and
      ((FBuffer.Run - FTokenPos < 5) or
       (FBuffer.Buf[FBuffer.Run - 2] <> '*') or
       (FBuffer.Buf[FBuffer.Run - 1] <> ')'))) then
    raise EConditionalExpressionError.Create('Unterminated compiler directive');

  if FFPCSyntax and FUseDefines and (FDefineStack=0) and (FTokenID=ptCompDirect) then
  begin
    Text:=Trim(Copy(GetCompilerDirective,2,MaxInt));
    Split:=1;
    while (Split<=Length(Text)) and not CharInSet(Text[Split],[#9,#10,#13,' ']) do Inc(Split);
    if Split>Length(Text) then Split:=0;
    Name:=Text; Param:='';
    if Split>0 then begin Name:=Copy(Text,1,Split-1); Param:=Trim(Copy(Text,Split+1,MaxInt)); end;
    if Name='MACRO' then FMacrosEnabled:=SameText(Param,'ON')
    else if Name='MODE' then SetSourceMode(Param)
    else if Name='NESTEDCOMMENTS' then FNestedComments:=SameText(Param,'ON')
    else if (Name='SETC') and (FSourceMode='macpas') then DefineScalar(Param);
  end;
  case FTokenID of
    ptCompDirect:
      begin
        if FUseDefines and (FDefineStack=0) then
          ApplySwitchDirective(Copy(GetCompilerDirective,2,MaxInt));
        if Assigned(FOnCompDirect) then FOnCompDirect(Self);
      end;
    ptDefineDirect:
      begin
        if FUseDefines and (FDefineStack = 0) then
          if FFPCSyntax then DefineText(GetRawDirectiveParam) else AddDefine(DirectiveParam);
        if Assigned(FOnDefineDirect) then
          FOnDefineDirect(Self);
      end;
    ptElseDirect:
      begin
        if FUseDefines then
        begin
          if FTopDefineRec = nil then
            raise EConditionalExpressionError.Create('ELSE without a matching IF');
          if FTopDefineRec^.ElseSeen then
            raise EConditionalExpressionError.Create('Duplicate ELSE directive');
          FTopDefineRec^.ElseSeen := True;
          FDefineStack := FTopDefineRec^.StartCount;
          if FTopDefineRec^.Defined then
            Inc(FDefineStack)
          else
            FTopDefineRec^.Defined := True;
        end;
        if Assigned(FOnElseDirect) then
          FOnElseDirect(Self);
      end;
    ptEndIfDirect:
      begin
        if FUseDefines then
          ExitDefineBlock;
        if Assigned(FOnEndIfDirect) then
          FOnEndIfDirect(Self);
      end;
    ptIfDefDirect:
      begin
        if FUseDefines then
          EnterDefineBlock(IsDefined(DirectiveParam));
        if Assigned(FOnIfDefDirect) then
          FOnIfDefDirect(Self);
      end;
    ptIfNDefDirect:
      begin
        if FUseDefines then
          EnterDefineBlock(not IsDefined(DirectiveParam));
        if Assigned(FOnIfNDefDirect) then
          FOnIfNDefDirect(Self);
      end;
    ptIfOptDirect:
      begin
        if FUseDefines then
          if FDefineStack=0 then EnterDefineBlock(EvaluateIfOpt(DirectiveParam))
          else EnterDefineBlock(False);
        if Assigned(FOnIfOptDirect) then
          FOnIfOptDirect(Self);
      end;
    ptIfDirect:
      begin
        if FUseDefines then
          if FDefineStack = 0 then
            EnterDefineBlock(EvaluateConditionalExpression(DirectiveParam))
          else
            EnterDefineBlock(False);
        if Assigned(FOnIfDirect) then
          FOnIfDirect(Self);
      end;
    ptIfEndDirect:
      begin
        if FUseDefines then
          ExitDefineBlock;
        if Assigned(FOnIfEndDirect) then
          FOnIfEndDirect(Self);
      end;
    ptElseIfDirect:
      begin
        if FUseDefines then
        begin
          if FTopDefineRec = nil then
            raise EConditionalExpressionError.Create('ELSEIF without a matching IF');
          if FTopDefineRec^.ElseSeen then
            raise EConditionalExpressionError.Create('ELSEIF after ELSE');
          FDefineStack := FTopDefineRec^.StartCount + 1;
          if (FTopDefineRec^.StartCount = 0) and not FTopDefineRec^.Defined then
            if EvaluateConditionalExpression(DirectiveParam) then
            begin
              FTopDefineRec^.Defined := True;
              FDefineStack := FTopDefineRec^.StartCount;
            end;
        end;
        if Assigned(FOnElseIfDirect) then
          FOnElseIfDirect(Self);
      end;
    ptIncludeDirect:
      begin
        if Assigned(FIncludeHandler) and (not FUseDefines or (FDefineStack = 0)) then
          IncludeFile
        else
          Next;
      end;
    ptResourceDirect:
      if Assigned(FOnResourceDirect) then
        FOnResourceDirect(Self);
    ptScopedEnumsDirect:
      if not FUseDefines or (FDefineStack = 0) then
        UpdateScopedEnums;
    ptUndefDirect:
      begin
        if FUseDefines and (FDefineStack = 0) then
          RemoveDefine(DirectiveParam);
        if Assigned(FOnUnDefDirect) then
          FOnUnDefDirect(Self);
      end;
  end;
end;

function TmwBasePasLex.EvaluateComparison(AValue1: Extended; const AOper: String; AValue2: Extended): Boolean;
begin
  if AOper = '=' then
    Result := AValue1 = AValue2
  else if AOper = '<>' then
    Result := AValue1 <> AValue2
  else if AOper = '<' then
    Result := AValue1 < AValue2
  else if AOper = '<=' then
    Result := AValue1 <= AValue2
  else if AOper = '>' then
    Result := AValue1 > AValue2
  else if AOper = '>=' then
    Result := AValue1 >= AValue2
  else
    raise EConditionalExpressionError.Create('Invalid comparison operator: ' + AOper);
end;

function TmwBasePasLex.EvaluateConditionalExpression(const AParams: string): Boolean;
type
  TExpressionToken = (etEnd, etIdentifier, etNumber, etOpen, etClose,
    etCompare, etPlus, etMinus, etDot, etMultiply);
  TValueKind = (vkBoolean, vkInteger, vkReal);
  TExpressionValue = record
    Kind: TValueKind;
    BooleanValue: Boolean;
    IntegerValue: Int64;
    RealValue: Extended;
  end;
var
  Text, TokenText: string;
  Position, TokenPosition, Depth: Integer;
  TokenKind: TExpressionToken;
  Settings: TFormatSettings;
  Value: TExpressionValue;

  procedure Fail(const Message: string);
  begin
    raise EConditionalExpressionError.CreateFmt(
      'Conditional expression at character %d: %s', [TokenPosition, Message]);
  end;

  function CurrentChar: Char;
  begin
    if Position <= Length(Text) then
      Result := Text[Position]
    else
      Result := #0;
  end;

  procedure NextToken;
  begin
    while CharInSet(CurrentChar, [#1..#32]) do
      Inc(Position);
    TokenPosition := Position;
    case CurrentChar of
      #0: TokenKind := etEnd;
      '(': begin TokenKind := etOpen; Inc(Position); end;
      ')': begin TokenKind := etClose; Inc(Position); end;
      '+': begin TokenKind := etPlus; Inc(Position); end;
      '-': begin TokenKind := etMinus; Inc(Position); end;
      '*': begin TokenKind := etMultiply; Inc(Position); end;
      '.': begin TokenKind := etDot; Inc(Position); end;
      '=', '<', '>':
        begin
          TokenKind := etCompare;
          Inc(Position);
          if ((Text[TokenPosition] = '<') and CharInSet(CurrentChar, ['=', '>'])) or
            ((Text[TokenPosition] = '>') and (CurrentChar = '=')) then
            Inc(Position);
        end;
      '0'..'9':
        begin
          TokenKind := etNumber;
          while CharInSet(CurrentChar, ['0'..'9']) do Inc(Position);
          if CurrentChar = '.' then
          begin
            Inc(Position);
            if not CharInSet(CurrentChar, ['0'..'9']) then
              Fail('Expected digits after the decimal point');
            while CharInSet(CurrentChar, ['0'..'9']) do Inc(Position);
          end;
          if CurrentChar = 'E' then
          begin
            Inc(Position);
            if CharInSet(CurrentChar, ['+', '-']) then Inc(Position);
            if not CharInSet(CurrentChar, ['0'..'9']) then
              Fail('Expected exponent digits');
            while CharInSet(CurrentChar, ['0'..'9']) do Inc(Position);
          end;
        end;
    else
      if IsIdentifiers(CurrentChar) then
      begin
        TokenKind := etIdentifier;
        repeat Inc(Position); until not IsIdentifiers(CurrentChar);
      end
      else
        Fail('Unsupported character "' + CurrentChar + '"');
    end;
    TokenText := Copy(Text, TokenPosition, Position - TokenPosition);
  end;

  function BooleanValue(AValue: Boolean): TExpressionValue;
  begin
    Result.Kind := vkBoolean;
    Result.BooleanValue := AValue;
    Result.IntegerValue := 0;
    Result.RealValue := 0;
  end;

  procedure NormalizeBoolean(var AValue:TExpressionValue);
  begin
    if FFPCSyntax and (AValue.Kind=vkInteger) and
      ((AValue.IntegerValue=0) or (AValue.IntegerValue=1)) then
    begin AValue.BooleanValue:=AValue.IntegerValue=1; AValue.Kind:=vkBoolean; end;
  end;

  procedure RequireBoolean(var AValue: TExpressionValue);
  begin
    NormalizeBoolean(AValue);
    if AValue.Kind <> vkBoolean then
      Fail('Expected a Boolean operand');
  end;

  procedure RequireInteger(var AValue:TExpressionValue);
  begin
    if FFPCSyntax and (AValue.Kind=vkBoolean) then
    begin AValue.IntegerValue:=Ord(AValue.BooleanValue); AValue.Kind:=vkInteger; end;
    if AValue.Kind<>vkInteger then Fail('Expected an integer operand');
  end;

  function AsReal(const AValue: TExpressionValue): Extended;
  begin
    if AValue.Kind = vkInteger then
      Result := AValue.IntegerValue
    else
      Result := AValue.RealValue;
  end;

  function ParseExpression(Evaluate: Boolean): TExpressionValue; forward;

  function CheckedProduct(Left,Right:Int64):Int64;
  begin
    if (Left=0) or (Right=0) then Exit(0);
    if Left>0 then
    begin
      if Right>0 then
      begin if Left>High(Int64) div Right then Fail('Conditional integer overflow'); end
      else if Right<Low(Int64) div Left then Fail('Conditional integer overflow');
    end
    else if Right>0 then
    begin if Left<Low(Int64) div Right then Fail('Conditional integer overflow'); end
    else if Left<High(Int64) div Right then Fail('Conditional integer overflow');
    Result:=Left*Right;
  end;

  function BuiltinSize(const Identifier: string): Int64;
  var
    Name: string;
    IntrinsicIndex:Integer;
    Bits32, Bits64, WindowsTarget, ArmTarget: Boolean;
  begin
    Name := Identifier;
    if Copy(Name, 1, 7) = 'SYSTEM.' then Delete(Name, 1, 7);
    if (Name = 'BYTE') or (Name = 'SHORTINT') or (Name = 'BOOLEAN') or
       (Name = 'BYTEBOOL') or (Name = 'ANSICHAR') then Exit(1);
    if (Name = 'WORD') or (Name = 'SMALLINT') or (Name = 'WORDBOOL') or
       (Name = 'WIDECHAR') then Exit(2);
    if Name = 'CHAR' then
    begin
      if FTargetCompilerVersion >= 20 then Exit(2) else Exit(1);
    end;
    if (Name = 'INTEGER') or (Name = 'CARDINAL') or (Name = 'FIXEDINT') or
       (Name = 'FIXEDUINT') or (Name = 'LONGBOOL') or (Name = 'SINGLE') then Exit(4);
    if (Name = 'INT64') or (Name = 'UINT64') or (Name = 'DOUBLE') or
       (Name = 'CURRENCY') or (Name = 'COMP') then Exit(8);
    if FFPCSyntax then
    begin
      if (Name='INT8') or (Name='UINT8') then Exit(1);
      if (Name='INT16') or (Name='UINT16') then Exit(2);
      if (Name='INT32') or (Name='UINT32') then Exit(4);
    end;
    // Never use SizeOf from the host executable for a selected target.
    Bits32 := IsDefined('CPU32BITS') or IsDefined('WIN32') or
      IsDefined('CPUX86') or IsDefined('CPU386') or IsDefined('CPUARM32');
    Bits64 := IsDefined('CPU64BITS') or IsDefined('WIN64') or
      IsDefined('CPUX64') or IsDefined('CPUARM64');
    WindowsTarget := IsDefined('MSWINDOWS') or IsDefined('WIN32') or IsDefined('WIN64');
    ArmTarget := IsDefined('CPUARM') or IsDefined('CPUARM32') or IsDefined('CPUARM64');
    if (Name = 'POINTER') or (Name = 'NATIVEINT') or (Name = 'NATIVEUINT') then
    begin
      if Bits32 = Bits64 then Fail('SIZEOF requires an unambiguous target bitness');
      if Bits64 then Exit(8) else Exit(4);
    end;
    if (Name = 'LONGINT') or (Name = 'LONGWORD') then
    begin
      if WindowsTarget or (Bits32 and not Bits64) then Exit(4);
      if Bits64 and not Bits32 and IsDefined('POSIX') then Exit(8);
      Fail('SIZEOF(' + Identifier + ') requires a supported target platform');
    end;
    if Name = 'EXTENDED' then
    begin
      if ArmTarget then Exit(8);
      if WindowsTarget and Bits64 and not Bits32 then Exit(8);
      if WindowsTarget and Bits32 and not Bits64 then Exit(10);
      if IsDefined('POSIX') and (IsDefined('CPUX64') or IsDefined('CPUX86')) then Exit(16);
      Fail('SIZEOF(EXTENDED) requires a supported target platform');
    end;
    for IntrinsicIndex:=0 to High(FConditionalIntrinsics) do
      if FConditionalIntrinsics[IntrinsicIndex].Name='SIZEOF('+Identifier+')' then
      begin
        if FConditionalIntrinsics[IntrinsicIndex].Value<0 then
          Fail('Invalid verified SIZEOF result');
        Exit(FConditionalIntrinsics[IntrinsicIndex].Value);
      end;
    Fail('Unsupported SIZEOF type "' + Identifier + '"');
    Result := 0;
  end;

  function ParseFactor(Evaluate: Boolean): TExpressionValue;
  var
    Name, Identifier: string;
    Negative, DeclaredValue, FoundValue, Parenthesized: Boolean;
    ValueIndex: Integer;
  begin
    Inc(Depth);
    try
      if Depth > 256 then
        Fail('Expression nesting is too deep');
      Result := BooleanValue(False);
      case TokenKind of
        etOpen:
          begin
            NextToken;
            Result := ParseExpression(Evaluate);
            if TokenKind <> etClose then Fail('Expected ")"');
            NextToken;
          end;
        etPlus, etMinus:
          begin
            Negative := TokenKind = etMinus;
            NextToken;
            Result := ParseFactor(Evaluate);
            if not Evaluate then
            begin Result.Kind:=vkInteger; Result.IntegerValue:=0; Exit; end;
            if FFPCSyntax and (Result.Kind=vkBoolean) then RequireInteger(Result);
            if Result.Kind = vkBoolean then Fail('Expected a numeric operand');
            if Negative then
              if Result.Kind = vkInteger then
              begin
                if Result.IntegerValue=Low(Int64) then Fail('Conditional integer overflow');
                Result.IntegerValue := -Result.IntegerValue
              end
              else
                Result.RealValue := -Result.RealValue;
          end;
        etNumber:
          begin
            if (Pos('.', TokenText) = 0) and (Pos('E', TokenText) = 0) then
            begin
              Result.Kind := vkInteger;
              if not TryStrToInt64(TokenText, Result.IntegerValue) then
                Fail('Integer literal is out of range');
            end
            else
            begin
              Result.Kind := vkReal;
              if not TryStrToFloat(TokenText, Result.RealValue, Settings) or
                IsNan(Result.RealValue) or IsInfinite(Result.RealValue) then
                Fail('Invalid or out-of-range real literal');
            end;
            NextToken;
          end;
        etIdentifier:
          begin
            Name := TokenText;
            NextToken;
            if Name = 'NOT' then
            begin
              Result := ParseFactor(Evaluate);
              NormalizeBoolean(Result);
              if FFPCSyntax and (Result.Kind=vkInteger) then
                Result.IntegerValue:=not Result.IntegerValue
              else
              begin
                RequireBoolean(Result);
                Result.BooleanValue := not Result.BooleanValue;
              end;
            end
            else if (Name = 'DEFINED') or (Name = 'DECLARED') or
              (FFPCSyntax and (FSourceMode='macpas') and (Name='UNDEFINED')) then
            begin
              Parenthesized:=TokenKind=etOpen;
              if Parenthesized then NextToken
              else if not FFPCSyntax then Fail('Expected "(" after '+Name);
              if TokenKind <> etIdentifier then Fail('Expected an identifier');
              Identifier := TokenText;
              NextToken;
              if Parenthesized then
              begin
                if TokenKind <> etClose then Fail('Expected ")" after identifier');
                NextToken;
              end;
              if Evaluate then
                if (Name = 'DEFINED') or (Name='UNDEFINED') then
                  Result := BooleanValue(IsDefined(Identifier) xor (Name='UNDEFINED'))
                else
                begin
                  DeclaredValue := IsDeclared(Identifier);
                  Result := BooleanValue(DeclaredValue);
                end;
            end
            else if (Name='HIGH') or (Name='LOW') then
            begin
              if TokenKind<>etOpen then Fail('Expected "(" after '+Name);
              NextToken;
              if TokenKind<>etIdentifier then Fail('Expected an intrinsic identifier');
              Identifier:=TokenText; NextToken;
              while TokenKind=etDot do
              begin
                NextToken;
                if TokenKind<>etIdentifier then Fail('Expected an identifier after "."');
                Identifier:=Identifier+'.'+TokenText; NextToken;
              end;
              if TokenKind<>etClose then Fail('Expected ")" after intrinsic identifier');
              NextToken; Result.Kind:=vkInteger;
              if Evaluate then
              begin
                FoundValue:=False;
                for ValueIndex:=0 to High(FConditionalIntrinsics) do
                  if FConditionalIntrinsics[ValueIndex].Name=Name+'('+Identifier+')' then
                  begin
                    Result.IntegerValue:=FConditionalIntrinsics[ValueIndex].Value;
                    FoundValue:=True; Break;
                  end;
                if not FoundValue then Fail('Missing verified conditional intrinsic '+Name+'('+Identifier+')');
              end;
            end
            else if Name = 'SIZEOF' then
            begin
              if TokenKind <> etOpen then Fail('Expected "(" after SIZEOF');
              NextToken;
              if TokenKind <> etIdentifier then Fail('Expected a type identifier');
              Identifier := TokenText;
              NextToken;
              while TokenKind = etDot do
              begin
                NextToken;
                if TokenKind <> etIdentifier then Fail('Expected a type identifier after "."');
                Identifier := Identifier + '.' + TokenText;
                NextToken;
              end;
              if TokenKind <> etClose then Fail('Expected ")" after type identifier');
              NextToken;
              Result.Kind := vkInteger;
              if Evaluate then Result.IntegerValue := BuiltinSize(Identifier);
            end
            else if Name = 'TRUE' then
              Result := BooleanValue(True)
            else if Name = 'FALSE' then
              Result := BooleanValue(False)
            else if (Name = 'COMPILERVERSION') or (Name = 'RTLVERSION') then
            begin
              Result.Kind := vkReal;
              if Name = 'COMPILERVERSION' then
                Result.RealValue := FTargetCompilerVersion
              else
                Result.RealValue := FTargetRTLVersion;
            end
            else
            begin
              FoundValue:=False;
              for ValueIndex:=0 to High(FConditionalValues) do
                if FConditionalValues[ValueIndex].Name=Name then
                begin
                  if FConditionalValues[ValueIndex].IsBoolean then
                    Result:=BooleanValue(FConditionalValues[ValueIndex].Value<>0)
                  else
                  begin
                    Result.Kind:=vkInteger;
                    Result.IntegerValue:=FConditionalValues[ValueIndex].Value;
                  end;
                  FoundValue:=True; Break;
                end;
              if not FoundValue and Evaluate then Fail('Unsupported constant or function "' + Name + '"');
            end;
          end;
      else
        Fail('Expected an operand');
      end;
    finally
      Dec(Depth);
    end;
  end;

  function ParseTerm(Evaluate: Boolean): TExpressionValue;
  var
    Right: TExpressionValue;
    Operation:string; Shift:Integer; IntegerLeft, RightEvaluated:Boolean;
  begin
    Result := ParseFactor(Evaluate);
    while ((TokenKind = etIdentifier) and ((TokenText = 'AND') or
      (FFPCSyntax and ((TokenText='SHL') or (TokenText='SHR') or (TokenText='DIV') or (TokenText='MOD'))))) or
      (FFPCSyntax and (TokenKind=etMultiply)) do
    begin
      Operation:=TokenText;
      if Operation='AND' then NormalizeBoolean(Result);
      IntegerLeft:=FFPCSyntax and (Result.Kind=vkInteger);
      if (Operation='AND') and not IntegerLeft then RequireBoolean(Result);
      NextToken;
      RightEvaluated:=Evaluate and (IntegerLeft or (Operation<>'AND') or Result.BooleanValue);
      Right := ParseFactor(RightEvaluated);
      if Operation<>'AND' then
      begin
        if Evaluate then
        begin
          RequireInteger(Result); RequireInteger(Right);
          if Operation='*' then Result.IntegerValue:=CheckedProduct(Result.IntegerValue,Right.IntegerValue)
          else if (Operation='DIV') or (Operation='MOD') then
          begin
            if Right.IntegerValue=0 then Fail('Conditional division by zero');
            if (Result.IntegerValue=Low(Int64)) and (Right.IntegerValue=-1) then
            begin
              if Operation='DIV' then Fail('Conditional integer overflow');
              Result.IntegerValue:=0;
            end
            else if Operation='DIV' then Result.IntegerValue:=Result.IntegerValue div Right.IntegerValue
            else Result.IntegerValue:=Result.IntegerValue mod Right.IntegerValue;
          end
          else
          begin
            if (Right.IntegerValue<0) or (Right.IntegerValue>63) then Fail('Shift count must be between 0 and 63');
            Shift:=Integer(Right.IntegerValue);
            if Result.IntegerValue<0 then Fail('Negative conditional shifts require explicit compiler results');
            if (Operation='SHL') and (Result.IntegerValue>(High(Int64) shr Shift)) then Fail('Conditional shift overflow');
            if Operation='SHL' then Result.IntegerValue:=Result.IntegerValue shl Shift
            else Result.IntegerValue:=Result.IntegerValue shr Shift;
          end;
        end;
        Result.Kind:=vkInteger;
      end
      else if IntegerLeft then
      begin
        if Evaluate then
        begin
          RequireInteger(Right);
          Result.IntegerValue:=Result.IntegerValue and Right.IntegerValue;
        end;
      end
      else
      begin
        if RightEvaluated then RequireBoolean(Right) else Right:=BooleanValue(False);
        Result.BooleanValue := Result.BooleanValue and Right.BooleanValue;
      end;
    end;
  end;

  function ParseSimpleExpression(Evaluate: Boolean): TExpressionValue;
  var
    Right: TExpressionValue;
    IsOr, IntegerLeft, RightEvaluated: Boolean;
    Operation:string;
  begin
    Result := ParseTerm(Evaluate);
    while ((TokenKind = etIdentifier) and ((TokenText = 'OR') or (TokenText = 'XOR'))) or
      (FFPCSyntax and (TokenKind in [etPlus,etMinus])) do
    begin
      Operation:=TokenText;
      if TokenKind in [etPlus,etMinus] then
      begin
        NextToken; Right:=ParseTerm(Evaluate);
        if Evaluate then
        begin
          RequireInteger(Result); RequireInteger(Right);
          if Operation='+' then
          begin
            if Right.IntegerValue>0 then
            begin if Result.IntegerValue>High(Int64)-Right.IntegerValue then Fail('Conditional integer overflow'); end
            else if Right.IntegerValue<0 then
            begin if Result.IntegerValue<Low(Int64)-Right.IntegerValue then Fail('Conditional integer overflow'); end;
            Result.IntegerValue:=Result.IntegerValue+Right.IntegerValue;
          end
          else
          begin
            if Right.IntegerValue>0 then
            begin if Result.IntegerValue<Low(Int64)+Right.IntegerValue then Fail('Conditional integer overflow'); end
            else if Right.IntegerValue<0 then
            begin if Result.IntegerValue>High(Int64)+Right.IntegerValue then Fail('Conditional integer overflow'); end;
            Result.IntegerValue:=Result.IntegerValue-Right.IntegerValue;
          end;
        end;
        Result.Kind:=vkInteger;
        Continue;
      end;
      NormalizeBoolean(Result);
      IntegerLeft:=FFPCSyntax and (Result.Kind=vkInteger);
      if not IntegerLeft then RequireBoolean(Result);
      IsOr := TokenText = 'OR';
      NextToken;
      RightEvaluated:=Evaluate and (IntegerLeft or not IsOr or not Result.BooleanValue);
      Right := ParseTerm(RightEvaluated);
      if IntegerLeft then
      begin
        if Evaluate then
        begin
          RequireInteger(Right);
          if IsOr then Result.IntegerValue:=Result.IntegerValue or Right.IntegerValue
          else Result.IntegerValue:=Result.IntegerValue xor Right.IntegerValue;
        end;
      end
      else
      begin
        if RightEvaluated then RequireBoolean(Right) else Right:=BooleanValue(False);
        if IsOr then Result.BooleanValue := Result.BooleanValue or Right.BooleanValue
        else Result.BooleanValue := Result.BooleanValue xor Right.BooleanValue;
      end;
    end;
  end;

  function ParseExpression(Evaluate: Boolean): TExpressionValue;
  var
    Right: TExpressionValue;
    Oper: string;
    Comparison: Integer;
  begin
    // Delphi precedence: NOT, AND, OR/XOR, then relational operators.
    // Parentheses around version comparisons are therefore significant.
    Result := ParseSimpleExpression(Evaluate);
    if TokenKind = etCompare then
    begin
      Oper := TokenText;
      NextToken;
      Right := ParseSimpleExpression(Evaluate);
      if not Evaluate then Exit(BooleanValue(False));
      if FFPCSyntax and (Result.Kind in [vkBoolean,vkInteger]) and
        (Right.Kind in [vkBoolean,vkInteger]) and (Result.Kind<>Right.Kind) then
      begin RequireInteger(Result); RequireInteger(Right); end;
      if (Result.Kind = vkBoolean) <> (Right.Kind = vkBoolean) then
        Fail('Incompatible comparison operands');
      Comparison := 0;
      if Result.Kind = vkBoolean then
      begin
        if Ord(Result.BooleanValue) < Ord(Right.BooleanValue) then Comparison := -1;
        if Ord(Result.BooleanValue) > Ord(Right.BooleanValue) then Comparison := 1;
      end
      else if (Result.Kind = vkInteger) and (Right.Kind = vkInteger) then
      begin
        if Result.IntegerValue < Right.IntegerValue then Comparison := -1;
        if Result.IntegerValue > Right.IntegerValue then Comparison := 1;
      end
      else
      begin
        if AsReal(Result) < AsReal(Right) then Comparison := -1;
        if AsReal(Result) > AsReal(Right) then Comparison := 1;
      end;
      Result := BooleanValue(EvaluateComparison(Comparison, Oper, 0));
    end;
  end;

begin
  Text := UpperCase(Trim(AParams));
  Position := 1;
  Depth := 0;
  Settings := FormatSettings;
  Settings.DecimalSeparator := '.';
  Settings.ThousandSeparator := #0;
  NextToken;
  Value := ParseExpression(True);
  if TokenKind <> etEnd then
    Fail('Unexpected token "' + TokenText + '"');
  RequireBoolean(Value);
  Result := Value.BooleanValue;
end;

procedure TmwBasePasLex.ColonProc;
begin
  case FBuffer.Buf[FBuffer.Run + 1] of
    '=':
      begin
        Inc(FBuffer.Run, 2);
        FTokenID := ptAssign;
      end;
  else
    begin
      Inc(FBuffer.Run);
      FTokenID := ptColon;
    end;
  end;
end;

procedure TmwBasePasLex.CommaProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptComma;
end;

procedure TmwBasePasLex.CRProc;
begin
  case FCommentState of
    csBor: FTokenID := ptCRLFCo;
    csAnsi: FTokenID := ptCRLFCo;
  else
    FTokenID := ptCRLF;
  end;

  case FBuffer.Buf[FBuffer.Run + 1] of
    #10: Inc(FBuffer.Run, 2);
  else
    Inc(FBuffer.Run);
  end;
  Inc(FLineSeq);
  Inc(FBuffer.LineNumber);
  FBuffer.LinePos := FBuffer.Run;
end;

procedure TmwBasePasLex.EnterDefineBlock(ADefined: Boolean);
var
  StackFrame: PDefineRec;
begin
  New(StackFrame);
  StackFrame^.Next := FTopDefineRec;
  StackFrame^.Defined := ADefined;
  StackFrame^.ElseSeen := False;
  StackFrame^.StartCount := FDefineStack;
  FTopDefineRec := StackFrame;
  if not ADefined then
    Inc(FDefineStack);
end;

procedure TmwBasePasLex.EqualProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptEqual;
end;

procedure TmwBasePasLex.ExitDefineBlock;
var
  StackFrame: PDefineRec;
begin
  StackFrame := FTopDefineRec;
  if StackFrame = nil then
    raise EConditionalExpressionError.Create('ENDIF/IFEND without a matching IF');
  FDefineStack := StackFrame^.StartCount;
  FTopDefineRec := StackFrame^.Next;
  Dispose(StackFrame);
end;

procedure TmwBasePasLex.GreaterProc;
begin
  case FBuffer.Buf[FBuffer.Run + 1] of
    '=':
      begin
        Inc(FBuffer.Run, 2);
        FTokenID := ptGreaterEqual;
      end;
  else
    begin
      Inc(FBuffer.Run);
      FTokenID := ptGreater;
    end;
  end;
end;

function TmwBasePasLex.HashValue(AChar: Char): Integer;
begin
  if AChar <= #127 then
    Result := mHashTable[FBuffer.Buf[FBuffer.Run]]
  else
    Result := Ord(AChar);
end;

procedure TmwBasePasLex.IdentProc;
var I: Integer; Name: string;
begin
  FTokenID := IdentKind;
  if FFPCSyntax and FMacrosEnabled and FUseDefines and (FDefineStack=0) then
  begin
    Name:=Token;
    for I:=0 to High(FTextMacros) do
      if SameText(FTextMacros[I].Name,Name) then
      begin PushExpansion(FTextMacros[I].Value,Name); Exit; end;
  end;
end;

procedure TmwBasePasLex.IntegerProc;
var HasDigit: Boolean;
begin
  Inc(FBuffer.Run);
  FTokenID := ptIntegerConst;
  HasDigit := False;
  while CharInSet(FBuffer.Buf[FBuffer.Run], ['0'..'9', 'A'..'F', 'a'..'f', '_']) do
  begin
    if FBuffer.Buf[FBuffer.Run] <> '_' then HasDigit := True;
    Inc(FBuffer.Run);
  end;
  if not HasDigit then
  begin
    FTokenID := ptError;
    if Assigned(FOnMessage) then
      FOnMessage(Self, meError, 'Hexadecimal digit expected', PosXY.X, PosXY.Y);
  end;
end;

function TmwBasePasLex.IsDefined(const ADefine: string): Boolean;
var
  i: Integer;
begin
  for i := 0 to High(FDefines) do
    if SameText(FDefines[i], ADefine) then
      Exit(True);
  Result := False;
end;

function TmwBasePasLex.IsDeclared(const ADefine: string): Boolean;
begin
  if not Assigned(FOnResolveDeclaration) then
    raise EConditionalExpressionError.CreateFmt(
      'Cannot evaluate DECLARED(%s): assign OnResolveDeclaration with current scope information',
      [ADefine]);
  Result := False;
  if not FOnResolveDeclaration(Self, ADefine, Result) then
    raise EConditionalExpressionError.CreateFmt(
      'Cannot resolve DECLARED(%s) in the current scope', [ADefine]);
end;

function TmwBasePasLex.IsIdentifiers(AChar: Char): Boolean;
begin
  {$IF DECLARED(TCharHelper) AND NOT DEFINED(FPC)}
  Result := AChar.IsLetterOrDigit or (AChar = '_')
    or ((Ord(AChar) > 127) and not AChar.IsHighSurrogate and not AChar.IsLowSurrogate);
  {$ELSE}
  // assuming Delphi identifier may include letters, digits, underscore symbol
  // and any character over 127 except surrogates
  {$IF RTLVersion >= 25}
  Result := AChar.IsLetterOrDigit or (AChar = '_')
    or ((Ord(AChar) > 127) and not AChar.IsHighSurrogate and not AChar.IsLowSurrogate);
  {$ELSE}
  Result := TCharacter.IsLetterOrDigit(AChar) or (AChar = '_')
    or ((Ord(AChar) > 127) and not TCharacter.IsHighSurrogate(AChar) and not TCharacter.IsLowSurrogate(AChar));
  {$IFEND}
  {$IFEND}
end;

procedure TmwBasePasLex.LFProc;
begin
  case FCommentState of
    csBor: FTokenID := ptCRLFCo;
    csAnsi: FTokenID := ptCRLFCo;
  else
    FTokenID := ptCRLF;
  end;
  Inc(FLineSeq);
  Inc(FBuffer.Run);
  Inc(FBuffer.LineNumber);
  FBuffer.LinePos := FBuffer.Run;
end;

procedure TmwBasePasLex.LowerProc;
begin
  case FBuffer.Buf[FBuffer.Run + 1] of
    '=':
      begin
        Inc(FBuffer.Run, 2);
        FTokenID := ptLowerEqual;
      end;
    '>':
      begin
        Inc(FBuffer.Run, 2);
        FTokenID := ptNotEqual;
      end
  else
    begin
      Inc(FBuffer.Run);
      FTokenID := ptLower;
    end;
  end;
end;

procedure TmwBasePasLex.MinusProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptMinus;
end;

procedure TmwBasePasLex.NullProc;
var
  OldBuffer: PBufferRec;
begin
  if Assigned(FBuffer.Next) then
  begin
    if Assigned(FOnSourceBoundary) then FOnSourceBoundary(Self, sbLeave);
    OldBuffer := FBuffer;
    FBuffer := FBuffer.Next;
    DisposeBuffer(OldBuffer);
    if Assigned(FOnSourceBoundary) then FOnSourceBoundary(Self, sbResume);

    Next;
  end else
  begin
    FTokenID := ptNull;
    if FUseDefines and (FTopDefineRec <> nil) then
      raise EConditionalExpressionError.Create('Unterminated conditional directive');
  end;
end;

procedure TmwBasePasLex.NumberProc;
var
  NextChar: Char;
  function HasExponentDigits(Position:Integer):Boolean;
  begin
    if CharInSet(FBuffer.Buf[Position],['+','-']) then Inc(Position);
    Result:=CharInSet(FBuffer.Buf[Position],['0'..'9']);
  end;
begin
  FTokenID := ptIntegerConst;
  while CharInSet(FBuffer.Buf[FBuffer.Run],['0'..'9','_']) do Inc(FBuffer.Run);
  if (FBuffer.Buf[FBuffer.Run]='.') and (FBuffer.Buf[FBuffer.Run+1]<>'.') then
  begin
    NextChar:=FBuffer.Buf[FBuffer.Run+1];
    if not IsIdentifiers(NextChar) or CharInSet(NextChar,['0'..'9']) then
    begin
      FTokenID:=ptFloat;
      Inc(FBuffer.Run);
      while CharInSet(FBuffer.Buf[FBuffer.Run],['0'..'9','_']) do Inc(FBuffer.Run);
    end;
  end;
  if CharInSet(FBuffer.Buf[FBuffer.Run],['e','E']) and HasExponentDigits(FBuffer.Run+1) then
  begin
    FTokenID:=ptFloat;
    Inc(FBuffer.Run);
    if CharInSet(FBuffer.Buf[FBuffer.Run],['+','-']) then Inc(FBuffer.Run);
    while CharInSet(FBuffer.Buf[FBuffer.Run],['0'..'9','_']) do Inc(FBuffer.Run);
  end;
end;

procedure TmwBasePasLex.PlusProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptPlus;
end;

procedure TmwBasePasLex.PointerSymbolProc;
const
  PointerChars = ['a'..'z', 'A'..'Z', '\', '!', '"', '#', '$', '%', '&', '''',
                  '?', '@', '_', '`', '|', '}', '~'];
                  // TODO: support ']', '), ''*', '+', ',', '-', '.', '/', ':', ';', '<', '=', '>', '{', '^', '(', '['
begin
  Inc(FBuffer.Run);
  FTokenID := ptPointerSymbol;

  //This is a wierd Pascal construct that rarely appears, but needs to be
  //supported. ^M is a valid char reference (#13, in this case)
  if CharInSet(FBuffer.Buf[FBuffer.Run], PointerChars) and not IsIdentifiers(FBuffer.Buf[FBuffer.Run+1]) then
  begin
    Inc(FBuffer.Run);
    FTokenID := ptAsciiChar;
  end;
end;

procedure TmwBasePasLex.PointProc;
begin
  if FFPCSyntax and (FSourceMode='macpas') and (FBuffer.Run>=2) and
    (FBuffer.Buf[FBuffer.Run-1]='.') and (FBuffer.Buf[FBuffer.Run-2]='.') then
  begin Inc(FBuffer.Run); FTokenID:=ptPoint; Exit; end;
  case FBuffer.Buf[FBuffer.Run + 1] of
    '.':
      begin
        Inc(FBuffer.Run, 2);
        FTokenID := ptDotDot;
      end;
    ')':
      begin
        Inc(FBuffer.Run, 2);
        FTokenID := ptSquareClose;
      end;
  else
    begin
      Inc(FBuffer.Run);
      FTokenID := ptPoint;
    end;
  end;
end;

procedure Delete(var values: TArray<string>; index: Integer);
var
  len: Integer;
  tailCount: Integer;
begin
  len := Length(values);
  if len = 0 then
    Exit;
  values[index] := '';
  tailCount := len - (index + 1);
  if tailCount > 0 then
    Move(values[index + 1], values[index], SizeOf(string) * tailCount);
  Pointer(values[len - 1]) := nil; // do not trigger string refcounting as we moved it
  SetLength(values, len - 1);
end;

procedure TmwBasePasLex.RemoveDefine(const ADefine: string);
var
  i: Integer;
begin
  for i:=High(FConditionalValues) downto 0 do
    if FConditionalValues[i].SourceDefined and SameText(FConditionalValues[i].Name,ADefine) then
    begin
      FConditionalValues[i]:=FConditionalValues[High(FConditionalValues)];
      SetLength(FConditionalValues,Length(FConditionalValues)-1);
    end;
  for i:=High(FTextMacros) downto 0 do
    if SameText(FTextMacros[i].Name,ADefine) then
    begin
      FTextMacros[i]:=FTextMacros[High(FTextMacros)];
      SetLength(FTextMacros,Length(FTextMacros)-1);
    end;
  for i := High(FDefines) downto 0 do
    if SameText(FDefines[i], ADefine) then
      Delete(FDefines, i);
end;

procedure TmwBasePasLex.RoundCloseProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptRoundClose;
end;

procedure TmwBasePasLex.AnsiProc;
var
  BeginRun: Integer;
  CommentText: string;
begin
  FTokenID := ptAnsiComment;
  case FBuffer.Buf[FBuffer.Run] of
    #0:
      begin
        NullProc;
        if Assigned(FOnMessage) then
          FOnMessage(Self, meError, 'Unexpected file end', PosXY.X, PosXY.Y);
        Exit;
      end;
  end;

  BeginRun := FBuffer.Run + 1;

  while FBuffer.Buf[FBuffer.Run] <> #0 do
    case FBuffer.Buf[FBuffer.Run] of
      '*':
        if FBuffer.Buf[FBuffer.Run + 1] = ')' then
        begin
          FCommentState := csNo;
          Inc(FBuffer.Run, 2);
          Break;
        end
        else Inc(FBuffer.Run);
      #10:
        begin
          Inc(FLineSeq);
          Inc(FBuffer.Run);
          Inc(FBuffer.LineNumber);
          FBuffer.LinePos := FBuffer.Run;
        end;
      #13:
        begin
          Inc(FLineSeq);
          Inc(FBuffer.Run);
          if FBuffer.Buf[FBuffer.Run] = #10 then Inc(FBuffer.Run);
          Inc(FBuffer.LineNumber);
          FBuffer.LinePos := FBuffer.Run;
        end;
    else
      Inc(FBuffer.Run);
    end;

  if Assigned(FOnComment) then
  begin
    SetString(CommentText, PChar(@FBuffer.Buf[BeginRun]), FBuffer.Run - BeginRun - 2);
    DoOnComment(CommentText);
  end;
end;

procedure TmwBasePasLex.RoundOpenProc;
var
  BeginRun: Integer;
  CommentText: string;
begin
  if FFPCSyntax and FNestedComments and (FBuffer.Buf[FBuffer.Run+1]='*') and
    (FBuffer.Buf[FBuffer.Run+2]<>'$') then
  begin ScanNestedComment(True); Exit; end;
  BeginRun := FBuffer.Run + 2;
  Inc(FBuffer.Run);
  case FBuffer.Buf[FBuffer.Run] of
    '*':
      begin
        FTokenID := ptAnsiComment;
        if FBuffer.Buf[FBuffer.Run + 1] = '$' then
          FTokenID := GetDirectiveKind
        else
          FCommentState := csAnsi;
        Inc(FBuffer.Run);
        while FBuffer.Buf[FBuffer.Run] <> #0 do
          case FBuffer.Buf[FBuffer.Run] of
            '*':
              if FBuffer.Buf[FBuffer.Run + 1] = ')' then
              begin
                FCommentState := csNo;
                Inc(FBuffer.Run, 2);
                Break;
              end
              else
                Inc(FBuffer.Run);
            #10:
              begin
                Inc(FLineSeq);
                Inc(FBuffer.Run);
                Inc(FBuffer.LineNumber);
                FBuffer.LinePos := FBuffer.Run;
              end;
            #13:
              begin
                Inc(FLineSeq);
                Inc(FBuffer.Run);
                if FBuffer.Buf[FBuffer.Run] = #10 then Inc(FBuffer.Run);
                Inc(FBuffer.LineNumber);
                FBuffer.LinePos := FBuffer.Run;
              end;
          else
            Inc(FBuffer.Run);
          end;
      end;
    '.':
      begin
        Inc(FBuffer.Run);
        FTokenID := ptSquareOpen;
      end;
  else
    FTokenID := ptRoundOpen;
  end;
  if FTokenID = ptAnsiComment then
  begin
    if Assigned(FOnComment) then
    begin
      SetString(CommentText, PChar(@FBuffer.Buf[BeginRun]), FBuffer.Run - BeginRun - 2);
      DoOnComment(CommentText);
    end;
  end
  else if not (FTokenID in [ptRoundOpen, ptSquareOpen]) then
    ProcessDirective;
end;

procedure TmwBasePasLex.SemiColonProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptSemiColon;
end;

procedure TmwBasePasLex.SlashProc;
var
  BeginRun: Integer;
  CommentText: string;
begin
  case FBuffer.Buf[FBuffer.Run + 1] of
    '/':
      begin
        Inc(FBuffer.Run, 2);

        BeginRun := FBuffer.Run;

        FTokenID := ptSlashesComment;
        while FBuffer.Buf[FBuffer.Run] <> #0 do
        begin
          case FBuffer.Buf[FBuffer.Run] of
            #10, #13: Break;
          end;
          Inc(FBuffer.Run);
        end;

        if Assigned(FOnComment) then
        begin
          SetString(CommentText, PChar(@FBuffer.Buf[BeginRun]), FBuffer.Run - BeginRun);
          DoOnComment(CommentText);
        end;
      end;
  else
    begin
      Inc(FBuffer.Run);
      FTokenID := ptSlash;
    end;
  end;
end;

procedure TmwBasePasLex.SpaceProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptSpace;
  while CharInSet(FBuffer.Buf[FBuffer.Run], [#1..#9, #11, #12, #14..#32]) do
    Inc(FBuffer.Run);
end;

procedure TmwBasePasLex.SquareCloseProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptSquareClose;
end;

procedure TmwBasePasLex.SquareOpenProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptSquareOpen;
end;

procedure TmwBasePasLex.StarProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptStar;
end;

procedure TmwBasePasLex.StringProc;
var
  StartQuoteCount, EndQuoteCount: Integer;
  NewLine: Boolean;
begin
  FTokenID := ptStringConst;

  StartQuoteCount := 0;
  while FBuffer.Buf[FBuffer.Run] = #39 do
  begin
    StartQuoteCount := StartQuoteCount + 1;
    Inc(FBuffer.Run);
  end;

  if StartQuoteCount mod 2 = 0 then
    Exit;

  if (StartQuoteCount > 1) and ((FBuffer.Buf[FBuffer.Run] = #10) or (FBuffer.Buf[FBuffer.Run] = #13)) then
  begin // multiline string
    NewLine := False;
    repeat
      case FBuffer.Buf[FBuffer.Run] of
        #10:
          begin
            NewLine := True;
            Inc(FLineSeq);
            Inc(FBuffer.Run);
            Inc(FBuffer.LineNumber);
            FBuffer.LinePos := FBuffer.Run;
          end;
        #13:
          begin
            NewLine := True;
            Inc(FLineSeq);
            Inc(FBuffer.Run);
            if FBuffer.Buf[FBuffer.Run] = #10 then Inc(FBuffer.Run);
            Inc(FBuffer.LineNumber);
            FBuffer.LinePos := FBuffer.Run;
          end;
        #0:
          begin
            FTokenID := ptError;
            if Assigned(FOnMessage) then
              FOnMessage(Self, meError, 'Unterminated string', PosXY.X, PosXY.Y);
            Break;
          end;
        #39:
          begin
            EndQuoteCount := 0;
            while (FBuffer.Buf[FBuffer.Run] = #39) do
            begin
              Inc(EndQuoteCount);
              Inc(FBuffer.Run);
            end;
            if EndQuoteCount = StartQuoteCount then
            begin
              if not NewLine then
              begin
                FTokenID := ptError;
                if Assigned(FOnMessage) then
                  FOnMessage(Self, meError, 'Non-whitespace characters before closing quotes', PosXY.X, PosXY.Y);
              end;
              Break;
            end;
            NewLine := False;
          end;
        else
          if NewLine and (FBuffer.Buf[FBuffer.Run] <> #9) and (FBuffer.Buf[FBuffer.Run] <> #32) then
            NewLine := False;
          Inc(FBuffer.Run);
      end;
    until False;
  end
  else
  begin // singleline string
    repeat
      case FBuffer.Buf[FBuffer.Run] of
        #0, #10, #13:
          begin
            FTokenID := ptError;
            if Assigned(FOnMessage) then
              FOnMessage(Self, meError, 'Unterminated string', PosXY.X, PosXY.Y);
            Exit;
          end;
        #39:
          begin
            if FBuffer.Buf[FBuffer.Run + 1] <> #39 then Break;
            Inc(FBuffer.Run);
          end;
      end;
      Inc(FBuffer.Run);
    until False;
    if FBuffer.Buf[FBuffer.Run] = #39 then
    begin
      Inc(FBuffer.Run);
      if TokenLen = 3 then
      begin
        FTokenID := ptAsciiChar;
      end;
    end;
  end;
end;

procedure TmwBasePasLex.SymbolProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptSymbol;
end;

procedure TmwBasePasLex.UnknownProc;
begin
  Inc(FBuffer.Run);
  FTokenID := ptUnknown;
  if Assigned(FOnMessage) then
   FOnMessage(Self, meError, 'Unknown Character', PosXY.X, PosXY.Y);
end;

procedure TmwBasePasLex.Next;
begin
  if FAdvancing then
  begin
    FAdvanceRequested := True;
    Exit;
  end;
  FAdvancing := True;
  FSkipRequested := skNone;
  try
    repeat
      FAdvanceRequested := False;
      FExID := ptUnKnown;
      FTokenPos := FBuffer.Run;
      FTokenLine := FBuffer.LineNumber;
      FTokenLinePos := FBuffer.LinePos;
      case FCommentState of
        csNo: DoProcTable(FBuffer.Buf[FBuffer.Run]);
        csBor: BorProc;
        csAnsi: AnsiProc;
      end;
      if not FAdvanceRequested then
        case FSkipRequested of
          skJunk: FAdvanceRequested := IsJunk;
          skAssemblyJunk: FAdvanceRequested := IsJunkAssembly;
          skSpace: FAdvanceRequested := IsSpace;
        end;
    until not FAdvanceRequested;
  finally
    FAdvancing := False;
    FAdvanceRequested := False;
    FSkipRequested := skNone;
  end;
end;

function TmwBasePasLex.GetIsJunk: Boolean;
begin
  Result := IsTokenIDJunk(FTokenID) or (FUseDefines and (FDefineStack > 0) and (TokenID <> ptNull));
end;

function TmwBasePasLex.GetIsJunkAssembly: Boolean;
begin
  Result := not(FTokenID in [ptCRLF]) and (
    IsTokenIDJunk(FTokenID) or (FUseDefines and (FDefineStack > 0) and (TokenID <> ptNull))
    );
end;

function TmwBasePasLex.GetIsSpace: Boolean;
begin
  Result := FTokenID in [ptCRLF, ptSpace];
end;

function TmwBasePasLex.GetToken: string;
begin
  SetString(Result, FBuffer.Buf + FTokenPos, TokenLen);
end;

function TmwBasePasLex.GetTokenLen: Integer;
begin
  Result := FBuffer.Run - FTokenPos;
end;

procedure TmwBasePasLex.NextNoJunk;
begin
  if FAdvancing then
  begin
    FSkipRequested := skJunk;
    FAdvanceRequested := True;
    Exit;
  end;
  repeat
    Next;
  until not IsJunk;
end;

procedure TmwBasePasLex.NextNoJunkAssembly;
begin
  if FAdvancing then
  begin
    FSkipRequested := skAssemblyJunk;
    FAdvanceRequested := True;
    Exit;
  end;
  repeat
    Next
  until not IsJunkAssembly;
end;

procedure TmwBasePasLex.NextNoSpace;
begin
  if FAdvancing then
  begin
    FSkipRequested := skSpace;
    FAdvanceRequested := True;
    Exit;
  end;
  repeat
    Next;
  until not IsSpace;
end;

function TmwBasePasLex.FirstInLine: Boolean;
var
  RunBack: Integer;
begin
  Result := True;
  if FTokenPos = 0 then Exit;
  RunBack := FTokenPos;
  Dec(RunBack);
  while CharInSet(FBuffer.Buf[RunBack], [#1..#9, #11, #12, #14..#32]) do
    Dec(RunBack);
  if RunBack = 0 then Exit;
  case FBuffer.Buf[RunBack] of
    #10, #13: Exit;
  else
    begin
      Result := False;
      Exit;
    end;
  end;
end;

function TmwBasePasLex.GetCompilerDirective: string;
var
  DirectLen: Integer;
begin
  if TokenID <> ptCompDirect then
    Result := ''
  else
    case FBuffer.Buf[FTokenPos] of
      '(':
        begin
          DirectLen := FBuffer.Run - FTokenPos - 4;
          SetString(Result, (FBuffer.Buf + FTokenPos + 2), DirectLen);
          Result := UpperCase(Result);
        end;
      '{':
        begin
          DirectLen := FBuffer.Run - FTokenPos - 2;
          SetString(Result, (FBuffer.Buf + FTokenPos + 1), DirectLen);
          Result := UpperCase(Result);
        end;
    end;
end;

function TmwBasePasLex.GetDirectiveKind: TptTokenKind;
var
  TempPos: Integer;
begin
  case FBuffer.Buf[FTokenPos] of
    '(': FBuffer.Run := FTokenPos + 3;
    '{': FBuffer.Run := FTokenPos + 2;
  end;
  FDirectiveParamOrigin := FBuffer.Buf + FTokenPos;
  TempPos := FTokenPos;
  FTokenPos := FBuffer.Run;
  FExId:= ptCompDirect; //Always register the fact that we are in a directive.
  case KeyHash of
    9:
      if KeyComp('I') and (not CharInSet(FBuffer.Buf[FBuffer.Run], ['+', '-'])) then
        Result := ptIncludeDirect else
        Result := ptCompDirect;
    15:
      if KeyComp('IF') then
        Result := ptIfDirect else
        Result := ptCompDirect;
    18:
      if KeyComp('R') then
      begin
        if not CharInSet(FBuffer.Buf[FBuffer.Run], ['+', '-']) then
          Result := ptResourceDirect else Result := ptCompDirect;
      end else Result := ptCompDirect;
    30:
      if KeyComp('IFDEF') then
        Result := ptIfDefDirect else
        Result := ptCompDirect;
    38:
      if KeyComp('ENDIF') then
        Result := ptEndIfDirect else
      if KeyComp('IFEND') then
        Result := ptIfEndDirect else
        Result := ptCompDirect;
    41:
      if KeyComp('ELSE') then
        Result := ptElseDirect else
        Result := ptCompDirect;
    43:
      if KeyComp('DEFINE') then
        Result := ptDefineDirect else
        Result := ptCompDirect;
    44:
      if KeyComp('IFNDEF') then
        Result := ptIfNDefDirect else
        Result := ptCompDirect;
    50:
      if KeyComp('UNDEF') then
        Result := ptUndefDirect else
        Result := ptCompDirect;
    56:
      if KeyComp('ELSEIF') then
        Result := ptElseIfDirect else
        Result := ptCompDirect;
    66:
      if KeyComp('IFOPT') then
        Result := ptIfOptDirect else
        Result := ptCompDirect;
    68:
      if KeyComp('INCLUDE') then
        Result := ptIncludeDirect else
        Result := ptCompDirect;
    104:
      if KeyComp('Resource') then
        Result := ptResourceDirect else
        Result := ptCompDirect;
    134:
      if KeyComp('SCOPEDENUMS') then
        Result := ptScopedEnumsDirect else
        Result := ptCompDirect;
  else Result := ptCompDirect;
  end;
  if FFPCSyntax and (FSourceMode='macpas') then
  begin
    if KeyComp('IFC') then Result:=ptIfDirect
    else if KeyComp('ELIFC') then Result:=ptElseIfDirect
    else if KeyComp('ELSEC') then Result:=ptElseDirect
    else if KeyComp('ENDC') then Result:=ptEndIfDirect;
  end;
  FTokenPos := TempPos;
  Dec(FBuffer.Run);
end;

function TmwBasePasLex.GetRawDirectiveParam: string;
var
  EndPos: Integer;
  ParamLen: Integer;
begin
  case FBuffer.Buf[FTokenPos] of
    '(':
      begin
        TempRun := FTokenPos + 3;
        EndPos := FBuffer.Run - 2;
      end;
    '{':
      begin
        TempRun := FTokenPos + 2;
        EndPos := FBuffer.Run - 1;
      end;
  else
    EndPos := 0;
  end;
  while (TempRun < EndPos) and IsIdentifiers(FBuffer.Buf[TempRun]) do
    Inc(TempRun);
  while (TempRun < EndPos) and CharInSet(FBuffer.Buf[TempRun], ['+', ',', '-']) do
  begin
    Inc(TempRun);
    while (TempRun < EndPos) and IsIdentifiers(FBuffer.Buf[TempRun]) do
      Inc(TempRun);
    if CharInSet(FBuffer.Buf[TempRun - 1], ['+', ',', '-']) and (FBuffer.Buf[TempRun] = ' ')
      then Inc(TempRun);
  end;

  while (TempRun < EndPos) and CharInSet(FBuffer.Buf[TempRun], [' ', #9]) do Inc(TempRun);
  while (EndPos > TempRun) and CharInSet(FBuffer.Buf[EndPos - 1], [' ', #9]) do Dec(EndPos);

  if EndPos < TempRun then
    raise EConditionalExpressionError.Create('Malformed compiler directive');
  ParamLen := EndPos - TempRun;
  SetString(Result, (FBuffer.Buf + TempRun), ParamLen);
end;

function TmwBasePasLex.GetDirectiveParam: string;
begin
  Result:=UpperCase(GetRawDirectiveParam);
end;

procedure TmwBasePasLex.SetFileName(const Value: string);
begin
  FBuffer.FileName := Value;
end;

function TmwBasePasLex.GetFileName: string;
begin
  Result := FBuffer.FileName;
end;

function TmwBasePasLex.GetIncludeFileNameFromToken(const IncludeToken: string): string;
var
  Start, Current: Integer;
  Text: string;
  Quoted: Boolean;
begin
  Text := Trim(IncludeToken);
  if Text.EndsWith('}') then System.Delete(Text, Length(Text), 1)
  else if Text.EndsWith('*)') then System.Delete(Text, Length(Text)-1, 2)
  else raise EIncludeError.Create('Unterminated include directive');
  Current := 1;
  while (Current <= Length(Text)) and (Text[Current] > #32) do Inc(Current);
  while (Current <= Length(Text)) and (Text[Current] <= #32) do Inc(Current);
  if Current > Length(Text) then raise EIncludeError.Create('Missing include filename');
  Quoted := Text[Current] = #39;
  if Quoted then Inc(Current);
  Start := Current;
  while (Current <= Length(Text)) and (Text[Current] <> #39) and
    ((Text[Current] > #32) or Quoted) do Inc(Current);
  if Quoted and ((Current > Length(Text)) or (Text[Current] <> #39)) then
    raise EIncludeError.Create('Unterminated include filename');
  Result := Copy(Text, Start, Current - Start);
  if Result = '' then raise EIncludeError.Create('Missing include filename');
end;

procedure TmwBasePasLex.IncludeFile;
var
  IncludeName, IncludeDirective, Content, FileName: string;
  NewBuffer, Ancestor: PBufferRec;
  Depth: Integer;
begin
  IncludeDirective := Token;
  IncludeName := GetIncludeFileNameFromToken(IncludeDirective);
  if FFPCSyntax and (Length(IncludeName)>2) and (IncludeName[1]='%') and (IncludeName[Length(IncludeName)]='%') then
  begin
    if not TryIncludeValue(Copy(IncludeName,2,Length(IncludeName)-2),Content) then
      raise EIncludeError.Create('Missing compiler include value: '+IncludeName);
    PushExpansion(QuotedStr(Content),'%'+IncludeName); Exit;
  end;
  // Guards may legitimately re-enter a file before skipping its body. Bound the
  // active stack instead of rejecting repeated names or keeping a global set.
  // This also protects recovery mode, where conditional guards are disabled.
  Depth := 0;
  Ancestor := FBuffer;
  while Assigned(Ancestor) do
  begin
    Inc(Depth);
    if Depth > 64 then raise EIncludeError.Create('Include nesting limit (64) exceeded');
    Ancestor := Ancestor.Next;
  end;
  if Assigned(FOnSourceBoundary) then FOnSourceBoundary(Self, sbInclude);

  if FIncludeHandler.GetIncludeFileContent(FBuffer.FileName, IncludeName, Content, FileName) then
  begin
    if not FUseDefines then
    begin
      Ancestor := FBuffer;
      while Assigned(Ancestor) do
      begin
        if SameFileName(ExpandFileName(Ancestor.FileName), ExpandFileName(FileName)) then
          raise EIncludeError.Create('Recursive include with conditional processing disabled');
        Ancestor := Ancestor.Next;
      end;
    end;
    New(NewBuffer);
    Inc(FNextSourceId);
    NewBuffer.IsExpansion:=False;
    NewBuffer.SourceId := FNextSourceId;
    NewBuffer.PhysicalLength := Length(Content);
    Content := Content + #13#10;
    NewBuffer.SharedBuffer := False;
    NewBuffer.Next := FBuffer;
    NewBuffer.LineNumber := 0;
    NewBuffer.LinePos := 0;
    NewBuffer.Run := 0;
    NewBuffer.FileName := FileName;
    GetMem(NewBuffer.Buf, (Length(Content) + 1) * SizeOf(Char));
    StrPCopy(NewBuffer.Buf, Content);
    NewBuffer.Buf[Length(Content)] := #0;

    FBuffer := NewBuffer;
    if Assigned(FOnSourceBoundary) then FOnSourceBoundary(Self, sbEnter);
  end;

  Next;
end;

procedure TmwBasePasLex.Init;
begin
  ResetConditionalStack;
  FCommentState := csNo;
  FBuffer.LineNumber := 0;
  FBuffer.LinePos := 0;
  FBuffer.Run := 0;
  FLineSeq := 0;
end;

procedure TmwBasePasLex.InitFrom(ALexer: TmwBasePasLex);
begin
  if ALexer = Self then
    Exit;
  // Copy the current token without executing the following directive speculatively.
  SetSharedBuffer(ALexer.FBuffer);
  FCommentState := ALexer.FCommentState;
  FAsmCode := ALexer.FAsmCode;
  FScopedEnums := ALexer.ScopedEnums;
  FTokenPos := ALexer.FTokenPos;
  FTokenLine := ALexer.FTokenLine;
  FTokenLinePos := ALexer.FTokenLinePos;
  FLineSeq := ALexer.FLineSeq;
  FTokenID := ALexer.TokenID;
  FExID := ALexer.ExID;
  CloneDefinesFrom(ALexer);
end;

procedure ValidateTargetVersion(Value: Double);
begin
  if IsNan(Value) or IsInfinite(Value) or (Value < 0) or (Value > 999.9) then
    raise EArgumentException.Create('Target version must be finite and between 0 and 999.9');
end;

procedure TmwBasePasLex.SetTargetCompilerVersion(Value: Double);
begin
  ValidateTargetVersion(Value);
  FTargetCompilerVersion := Value;
end;

procedure TmwBasePasLex.SetTargetRTLVersion(Value: Double);
begin
  ValidateTargetVersion(Value);
  FTargetRTLVersion := Value;
end;

procedure TmwBasePasLex.InitDefinesForCompilerVersion(AVersion: Double);
var
  VersionNumber: Integer;
begin
  ValidateTargetVersion(AVersion);
  if AVersion = 0 then
    raise EArgumentException.Create('A positive Delphi compiler version is required');
  VersionNumber := Round(AVersion * 10);
  if Abs(AVersion * 10 - VersionNumber) > 0.000001 then
    raise EArgumentException.Create('Compiler versions must use at most one decimal place');
  ClearDefines;
  FTargetCompilerVersion := AVersion;
  FTargetRTLVersion := AVersion;
  // Versions are alternatives, not a cumulative set of all older compilers.
  AddDefine('VER' + IntToStr(VersionNumber));
  if VersionNumber = 185 then
    AddDefine('VER180'); // Delphi 2007 also defines its binary-compatible predecessor.
  if AVersion >= 14 then
    AddDefine('CONDITIONALEXPRESSIONS');
  if AVersion >= 20 then
    AddDefine('UNICODE');
  if AVersion >= 34 then
    AddDefine('MANAGED_RECORD');
  // Platform, CPU and build-mode symbols are supplied explicitly by the caller.
end;

procedure TmwBasePasLex.InitDefinesDefinedByCompiler;
begin
  // Legacy standalone parsing follows the compiler that built the lexer.
  // Explicit contexts replace this complete state with the selected toolchain snapshot.
  FCompilerSwitches[0]:={$IFOPT A+}2{$ELSE}{$IFOPT A-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[1]:={$IFOPT B+}2{$ELSE}{$IFOPT B-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[2]:={$IFOPT C+}2{$ELSE}{$IFOPT C-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[3]:={$IFOPT D+}2{$ELSE}{$IFOPT D-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[4]:={$IFOPT E+}2{$ELSE}{$IFOPT E-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[5]:={$IFOPT F+}2{$ELSE}{$IFOPT F-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[6]:={$IFOPT G+}2{$ELSE}{$IFOPT G-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[7]:={$IFOPT H+}2{$ELSE}{$IFOPT H-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[8]:={$IFOPT I+}2{$ELSE}{$IFOPT I-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[9]:={$IFOPT J+}2{$ELSE}{$IFOPT J-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[10]:={$IFOPT K+}2{$ELSE}{$IFOPT K-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[11]:={$IFOPT L+}2{$ELSE}{$IFOPT L-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[12]:={$IFOPT M+}2{$ELSE}{$IFOPT M-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[13]:={$IFOPT N+}2{$ELSE}{$IFOPT N-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[14]:={$IFOPT O+}2{$ELSE}{$IFOPT O-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[15]:={$IFOPT P+}2{$ELSE}{$IFOPT P-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[16]:={$IFOPT Q+}2{$ELSE}{$IFOPT Q-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[17]:={$IFOPT R+}2{$ELSE}{$IFOPT R-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[18]:={$IFOPT S+}2{$ELSE}{$IFOPT S-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[19]:={$IFOPT T+}2{$ELSE}{$IFOPT T-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[20]:={$IFOPT U+}2{$ELSE}{$IFOPT U-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[21]:={$IFOPT V+}2{$ELSE}{$IFOPT V-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[22]:={$IFOPT W+}2{$ELSE}{$IFOPT W-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[23]:={$IFOPT X+}2{$ELSE}{$IFOPT X-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[24]:={$IFOPT Y+}2{$ELSE}{$IFOPT Y-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FCompilerSwitches[25]:={$IFOPT Z+}2{$ELSE}{$IFOPT Z-}1{$ELSE}3{$ENDIF}{$ENDIF};
  FTargetCompilerVersion := CompilerVersion;
  FTargetRTLVersion := RTLVersion;
  //Set up the defines that are defined by the compiler
  {$IFDEF VER90}
  AddDefine('VER90'); // 2
  {$ENDIF}
  {$IFDEF VER100}
  AddDefine('VER100'); // 3
  {$ENDIF}
  {$IFDEF VER120}
  AddDefine('VER120'); // 4
  {$ENDIF}
  {$IFDEF VER130}
  AddDefine('VER130'); // 5
  {$ENDIF}
  {$IFDEF VER140} // 6
  AddDefine('VER140');
  {$ENDIF}
  {$IFDEF VER150} // 7/7.1
  AddDefine('VER150');
  {$ENDIF}
  {$IFDEF VER160} // 8
  AddDefine('VER160');
  {$ENDIF}
  {$IFDEF VER170} // 2005
  AddDefine('VER170');
  {$ENDIF}
  {$IFDEF VER180} // 2007
  AddDefine('VER180');
  {$ENDIF}
  {$IFDEF VER185} // 2007
  AddDefine('VER185');
  {$ENDIF}
  {$IFDEF VER190} // 2007.NET
  AddDefine('VER190');
  {$ENDIF}
  {$IFDEF CONDITIONALEXPRESSIONS}
    {$IF COMPILERVERSION > 19.0}
    AddDefine('VER' + IntToStr(Round(10*CompilerVersion)));
    {$IFEND}
  {$ENDIF}
  {$IFDEF WIN32}
  AddDefine('WIN32');
  {$ENDIF}
  {$IFDEF WIN64}
  AddDefine('WIN64');
  {$ENDIF}
  {$IFDEF LINUX}
  AddDefine('LINUX');
  {$ENDIF}
  {$IFDEF LINUX32}
  AddDefine('LINUX32');
  {$ENDIF}
  {$IFDEF LINUX64}
  AddDefine('LINUX64');
  {$ENDIF}
  {$IFDEF POSIX}
  AddDefine('POSIX');
  {$ENDIF}
  {$IFDEF POSIX32}
  AddDefine('POSIX32');
  {$ENDIF}
  {$IFDEF POSIX64}
  AddDefine('POSIX64');
  {$ENDIF}
  {$IFDEF CPUARM}
  AddDefine('CPUARM');
  {$ENDIF}
  {$IFDEF CPUARM32}
  AddDefine('CPUARM32');
  {$ENDIF}
  {$IFDEF CPUARM64}
  AddDefine('CPUARM64');
  {$ENDIF}
  {$IFDEF CPU386}
  AddDefine('CPU386');
  {$ENDIF}
  {$IFDEF CPUX86}
  AddDefine('CPUX86');
  {$ENDIF}
  {$IFDEF CPUX64}
  AddDefine('CPUX64');
  {$ENDIF}
  {$IFDEF CPU32BITS}
  AddDefine('CPU32BITS');
  {$ENDIF}
  {$IFDEF CPU64BITS}
  AddDefine('CPU64BITS');
  {$ENDIF}
  {$IFDEF MSWINDOWS}
  AddDefine('MSWINDOWS');
  {$ENDIF}
  {$IFDEF MACOS}
  AddDefine('MACOS');
  {$ENDIF}
  {$IFDEF MACOS32}
  AddDefine('MACOS32');
  {$ENDIF}
  {$IFDEF MACOS64}
  AddDefine('MACOS64');
  {$ENDIF}
  {$IFDEF IOS}
  AddDefine('IOS');
  {$ENDIF}
  {$IFDEF IOS32}
  AddDefine('IOS32');
  {$ENDIF}
  {$IFDEF IOS64}
  AddDefine('IOS64');
  {$ENDIF}
  {$IFDEF ANDROID}
  AddDefine('ANDROID');
  {$ENDIF}
  {$IFDEF ANDROID32}
  AddDefine('ANDROID32');
  {$ENDIF}
  {$IFDEF ANDROID64}
  AddDefine('ANDROID64');
  {$ENDIF}
  {$IFDEF CONSOLE}
  AddDefine('CONSOLE');
  {$ENDIF}
  {$IFDEF NATIVECODE}
  AddDefine('NATIVECODE');
  {$ENDIF}
  {$IFDEF CONDITIONALEXPRESSIONS}
  AddDefine('CONDITIONALEXPRESSIONS');
  {$ENDIF}
  {$IFDEF UNICODE}
  AddDefine('UNICODE');
  {$ENDIF}
  {$IFDEF ALIGN_STACK}
  AddDefine('ALIGN_STACK');
  {$ENDIF}
  {$IFDEF ARM_NO_VFP_USE}
  AddDefine('ARM_NO_VFP_USE');
  {$ENDIF}
  {$IFDEF ASSEMBLER}
  AddDefine('ASSEMBLER');
  {$ENDIF}
  {$IFDEF AUTOREFCOUNT}
  AddDefine('AUTOREFCOUNT');
  {$ENDIF}
  {$IFDEF EXTERNALLINKER}
  AddDefine('EXTERNALLINKER');
  {$ENDIF}
  {$IFDEF ELF}
  AddDefine('ELF');
  {$ENDIF}
  {$IFDEF MANAGED_RECORD}
  AddDefine('MANAGED_RECORD');
  {$ENDIF}
  {$IFDEF NEXTGEN}
  AddDefine('NEXTGEN');
  {$ENDIF}
  {$IFDEF PC_MAPPED_EXCEPTIONS}
  AddDefine('PC_MAPPED_EXCEPTIONS');
  {$ENDIF}
  {$IFDEF PIC}
  AddDefine('PIC');
  {$ENDIF}
  {$IFDEF UNDERSCOREIMPORTNAME}
  AddDefine('UNDERSCOREIMPORTNAME');
  {$ENDIF}
  {$IFDEF WEAKREF}
  AddDefine('WEAKREF');
  {$ENDIF}
  {$IFDEF WEAKINSTREF}
  AddDefine('WEAKINSTREF');
  {$ENDIF}
  {$IFDEF WEAKINTFREF}
  AddDefine('WEAKINTFREF');
  {$ENDIF}
end;

function TmwBasePasLex.GetStringContent: string;
var
  TempString: string;
  sEnd: Integer;
begin
  if TokenID <> ptStringConst then
    Result := ''
  else
  begin
    TempString := Token;
    sEnd := Length(TempString);
    if TempString[sEnd] <> #39 then Inc(sEnd);
    Result := Copy(TempString, 2, sEnd - 2);
    TempString := '';
  end;
end;

function TmwBasePasLex.GetIsOrdIdent: Boolean;
begin
  if FTokenID = ptIdentifier then
    Result := FExID in [ptBoolean, ptByte, ptChar, ptDWord, ptInt64, ptInteger,
      ptLongInt, ptLongWord, ptPChar, ptShortInt, ptSmallInt, ptWideChar, ptWord]
  else
    Result := False;
end;

function TmwBasePasLex.GetIsOrdinalType: Boolean;
begin
  Result := GetIsOrdIdent or (FTokenID in [ptAsciiChar, ptIntegerConst]);
end;

function TmwBasePasLex.GetIsRealType: Boolean;
begin
  if FTokenID = ptIdentifier then
    Result := FExID in [ptComp, ptCurrency, ptDouble, ptExtended, ptReal, ptReal48, ptSingle]
  else
    Result := False;
end;

function TmwBasePasLex.GetIsStringType: Boolean;
begin
  if FTokenID = ptIdentifier then
    Result := FExID in [ptAnsiString, ptShortString, ptWideString, ptUnicodeString]
  else
    Result := FTokenID in [ptString, ptStringConst];
end;

function TmwBasePasLex.GetIsVariantType: Boolean;
begin
  if FTokenID = ptIdentifier then
    Result := FExID in [ptOleVariant, ptVariant]
  else
    Result := False;
end;

function TmwBasePasLex.GetOrigin: string;
begin
  Result := FBuffer.Buf;
end;

function TmwBasePasLex.GetIsAddOperator: Boolean;
begin
  Result := FTokenID in [ptMinus, ptOr, ptPlus, ptXor];
end;

function TmwBasePasLex.GetIsMulOperator: Boolean;
begin
  Result := FTokenID in [ptAnd, ptAs, ptDiv, ptMod, ptShl, ptShr, ptSlash, ptStar];
end;

function TmwBasePasLex.GetIsRelativeOperator: Boolean;
begin
  Result := FTokenID in [ptAs, ptEqual, ptGreater, ptGreaterEqual, ptLower, ptLowerEqual,
    ptIn, ptIs, ptNotEqual];
end;

function TmwBasePasLex.GetIsCompilerDirective: Boolean;
begin
  Result := FTokenID in [ptCompDirect, ptDefineDirect, ptElseDirect,
    ptEndIfDirect, ptIfDefDirect, ptIfNDefDirect, ptIfOptDirect,
    ptIncludeDirect, ptResourceDirect, ptScopedEnumsDirect, ptUndefDirect];
end;

function TmwBasePasLex.GetGenID: TptTokenKind;
begin
  Result := FTokenID;
  if FTokenID = ptIdentifier then
    if FExID <> ptUnknown then Result := FExID;
end;

{ TmwPasLex }

constructor TmwPasLex.Create;
begin
  inherited Create;
  FAheadLex := TmwBasePasLex.Create;
end;

destructor TmwPasLex.Destroy;
begin
  FAheadLex.Free;
  inherited Destroy;
end;

procedure TmwPasLex.AheadNext;
begin
  FAheadLex.NextNoJunk;
end;

function TmwPasLex.GetAheadExID: TptTokenKind;
begin
  Result := FAheadLex.ExID;
end;

function TmwPasLex.GetAheadGenID: TptTokenKind;
begin
  Result := FAheadLex.GenID;
end;

function TmwPasLex.GetAheadToken: string;
begin
  Result := FAheadLex.Token;
end;

function TmwPasLex.GetAheadTokenID: TptTokenKind;
begin
  Result := FAheadLex.TokenID;
end;

procedure TmwPasLex.InitAhead;
begin
  FAheadLex.InitFrom(Self);
  FAheadLex.Next;
  while FAheadLex.IsJunk do
    FAheadLex.Next;
end;

procedure TmwPasLex.SetOrigin(const NewValue: string);
begin
  inherited SetOrigin(NewValue);
  FAheadLex.InitFrom(Self);
  FAheadLex.Next;
end;

function TmwBasePasLex.Func86: TptTokenKind;
begin
  Result := ptIdentifier;
  if KeyComp('Varargs') then FExID := ptVarargs;
end;

procedure TmwBasePasLex.StringDQProc;
begin
  if not FAsmCode then
  begin
    SymbolProc;
    Exit;
  end;
  FTokenID := ptStringDQConst;
  repeat
    Inc(FBuffer.Run);
    case FBuffer.Buf[FBuffer.Run] of
      #0, #10, #13:
        begin
          if Assigned(FOnMessage) then
            FOnMessage(Self, meError, 'Unterminated string', PosXY.X, PosXY.Y);
          Break;
        end;
      '\':
        begin
          Inc(FBuffer.Run);
          if CharInSet(FBuffer.Buf[FBuffer.Run], [#32..#127]) then Inc(FBuffer.Run);
        end;
    end;
  until FBuffer.Buf[FBuffer.Run] = '"';
  if FBuffer.Buf[FBuffer.Run] = '"' then
    Inc(FBuffer.Run);
end;

procedure TmwBasePasLex.AmpersandOpProc;
begin
  FTokenID := ptAmpersand;
  Inc(FBuffer.Run);
  while CharInSet(FBuffer.Buf[FBuffer.Run], ['a'..'z', 'A'..'Z','0'..'9', '_', '&']) do
    Inc(FBuffer.Run);
  FTokenID := ptIdentifier;
end;

procedure TmwBasePasLex.UpdateScopedEnums;
begin
  FScopedEnums := SameText(DirectiveParam, 'ON');
end;

initialization
  MakeIdentTable;
end.

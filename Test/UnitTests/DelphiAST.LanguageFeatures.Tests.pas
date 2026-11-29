unit DelphiAST.LanguageFeatures.Tests;
{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}
interface
procedure RunLanguageFeaturesTests;
implementation
uses SysUtils, Classes, DelphiAST, DelphiAST.Context, DelphiAST.Classes,
  DelphiAST.Consts, DelphiAST.Source, DelphiAST.Serialize.Binary, DelphiAST.Writer,
  DelphiAST.TestSupport, DelphiAST.TestFramework, SimpleParser.Lexer, SimpleParser.Lexer.Types;
type
  TLanguageIncludes=class(TInterfacedObject,IIncludeHandler)
    function GetIncludeFileContent(const ParentFileName,IncludeName:string;
      out Content,FileName:string):Boolean;
  end;
  TLanguageDeclarations=class
    function Resolve(Sender:TmwBasePasLex; const Name:string; out Declared:Boolean):Boolean;
  end;
function TLanguageDeclarations.Resolve(Sender:TmwBasePasLex; const Name:string; out Declared:Boolean):Boolean;
begin
  Result:=SameText(Name,'TLocal') or SameText(Name,'LocalValue') or SameText(Name,'ParameterValue');
  Declared:=False;
end;
function TLanguageIncludes.GetIncludeFileContent(const ParentFileName,IncludeName:string;
  out Content,FileName:string):Boolean;
begin
  Result:=IncludeName='api.inc'; FileName:='api.inc';
  Content:='{$macro on}{$define CALL_API:=cdecl; external LibraryName}';
end;
function ParseLanguage(const Source:string; const Mode:string='objfpc';
  const Values:TArray<string>=nil; const Intrinsics:TArray<string>=nil;
  const Scalars:TArray<string>=nil):TSyntaxNode;
var B:TPasSyntaxTreeBuilder; C:TPasParserContext; S:TStringStream;
begin
  B:=TPasSyntaxTreeBuilder.Create; C:=nil; S:=nil;
  try
    C:=TPasParserContext.Create(36,36,['FPC'],nil,nil,False,nil,Scalars,True,Mode,Values,False,Intrinsics);
    C.ApplyTo(B); B.IncludeHandler:=TLanguageIncludes.Create;
    S:=TStringStream.Create(Source); Result:=B.Run(S,'Language.pas');
  finally S.Free; B.Free; C.Free; end;
end;
function Named(Node:TSyntaxNode; Kind:TSyntaxNodeType; const Name:string):TSyntaxNode;
var Child:TSyntaxNode;
begin
  Result:=nil;
  if Node.Typ=Kind then
    if (Node.GetAttribute(anName)=Name) or
      (Assigned(Node.FindNode(ntName)) and (Node.FindNode(ntName).GetAttribute(anName)=Name)) then Exit(Node);
  if (Node.Typ=Kind) and Assigned(Node.FindNode(ntName)) and (Node.FindNode(ntName) is TValuedSyntaxNode) and
    (TValuedSyntaxNode(Node.FindNode(ntName)).Value=Name) then Exit(Node);
  for Child in Node.ChildNodes do begin Result:=Named(Child,Kind,Name); if Assigned(Result) then Exit; end;
end;
procedure TestMacrosAndPhysicalSelection;
var Root,Method,Cloned:TSyntaxNode; Source:string;
begin
  Source:='unit Example; interface const LibraryName=''example''; {$I api.inc}'+
    'procedure Visible; CALL_API; implementation const AfterExpansion=7; end.';
  Root:=ParseLanguage(Source);
  try
    Method:=Named(Root,ntMethod,'Visible'); AssertNotNil(Method);
    AssertTrue(Method.SelectionSpan.IsValid);
    AssertEquals('Visible',Copy(Source,Method.SelectionSpan.StartOffset+1,
      Method.SelectionSpan.EndOffset-Method.SelectionSpan.StartOffset));
    AssertEquals(Ord(srPartial),Ord(Root.SourceRangeKind));
    AssertNotNil(Named(Root,ntConstant,'AfterExpansion'));
    Cloned:=Root.Clone;
    try AssertEquals(Method.SelectionSpan.StartOffset,Named(Cloned,ntMethod,'Visible').SelectionSpan.StartOffset);
    finally Cloned.Free; end;
  finally Root.Free; end;
end;
procedure TestGeneratedNamesAreNotPhysicalSelections;
var Root,Decl:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example; {$macro on}{$define DECL:=type TGenerated=class end;} DECL begin end.');
  try
    Decl:=Named(Root,ntTypeDecl,'TGenerated');
    AssertNotNil(Decl);
    AssertTrue(not Decl.SelectionSpan.IsValid,'An expanded name has no physical spelling at the invocation');
    AssertEquals(Ord(srPartial),Ord(Root.SourceRangeKind));
  finally Root.Free; end;
end;
procedure TestMacroStateAndQuotedText;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example; {$macro on}{$define VALUE:=17}'+
    '{$ifdef NEVER}{$define VALUE:=broken !!!}{$endif}'+
    '{$macro off}var VALUE:Integer;{$macro on}const Selected=VALUE;'+
    'LiteralText=''VALUE'';{$undef VALUE}{$ifdef VALUE}invalid !!!{$endif}begin end.');
  try AssertNotNil(Named(Root,ntConstant,'Selected'));
    AssertEquals('VALUE',TValuedSyntaxNode(FindDescendant(Named(Root,ntConstant,'LiteralText'),ntLiteral)).Value);
  finally Root.Free; end;
end;
procedure TestIncludeValuesAndNestedRoutines;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example; const VersionText={$I %FPCVERSION%};'+
    'procedure Outer; procedure Inner; const InnerName={$I %CurrentRoutine%}; begin end;'+
    'const OuterName={$I %CurrentRoutine%}; begin Inner; end;'+
    'const MainName={$I %CurrentRoutine%}; LineText={$I %LINE%}; FileText={$I %FILE%}; begin Outer; end.',
    'objfpc',['FPCVERSION=9.8.7']);
  try
    AssertEquals(2,CountDescendants(Root,ntMethod));
    AssertEquals('9.8.7',TValuedSyntaxNode(FindDescendant(Named(Root,ntConstant,'VersionText'),ntLiteral)).Value);
    AssertEquals('Inner',TValuedSyntaxNode(FindDescendant(Named(Root,ntConstant,'InnerName'),ntLiteral)).Value);
    AssertEquals('Outer',TValuedSyntaxNode(FindDescendant(Named(Root,ntConstant,'OuterName'),ntLiteral)).Value);
    AssertEquals('$main',TValuedSyntaxNode(FindDescendant(Named(Root,ntConstant,'MainName'),ntLiteral)).Value);
    AssertEquals('Language.pas',TValuedSyntaxNode(FindDescendant(Named(Root,ntConstant,'FileText'),ntLiteral)).Value);
  finally Root.Free; end;
end;
procedure TestRecursiveMacroIsBounded;
var Root:TSyntaxNode; Failed:Boolean;
begin
  Root:=nil; Failed:=False;
  try
    try Root:=ParseLanguage('program Example; {$macro on}{$define A:=B}{$define B:=A}const Value=A;begin end.');
    except on E:ESyntaxTreeException do Failed:=Pos('macro expansion',E.Message)>0; end;
    AssertTrue(Failed);
  finally Root.Free; end;
end;
procedure TestConstRefImportsAndVariableLinkage;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('unit Example; interface function Apply(constref Value:Integer):Integer;'+
    '[public,alias:''apply_export'']; var Shared:Integer; cvar; external name ''shared_value'';'+
    'implementation function Apply(constref Value:Integer):Integer; begin Result:=Value; end; end.');
  try AssertEquals(2,CountDescendants(Root,ntMethod)); AssertNotNil(FindDescendant(Root,ntExternal));
  finally Root.Free; end;
end;
procedure TestGlobalAndClassOperators;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example; type TRecord=record Value:Integer;'+
    'class operator =(const Left,Right:TRecord):Boolean; end;'+
    'operator :=(Value:Integer) ResultValue:TRecord; begin ResultValue.Value:=Value; end;'+
    'class operator TRecord.=(const Left,Right:TRecord):Boolean; begin Result:=Left.Value=Right.Value;end;begin end.');
  try AssertEquals(3,CountDescendants(Root,ntMethod)); AssertNotNil(Named(Root,ntMethod,'TRecord.='));
  finally Root.Free; end;
end;
procedure TestNestedCommentsAndShiftRanges;
var Root,Shift:TSyntaxNode; Source:string;
begin
  Source:='program Example; { outer (* inner { nested } *) ignored text }'+
    '(* outer (* nested *) ignored text { brace } *)'+
    '(* unmatched other-style { delimiter *) { unmatched other-style (* delimiter }'+
    'const Value=(1<<3) or (16>>2);begin end.';
  Root:=ParseLanguage(Source);
  try
    AssertEquals(1,CountDescendants(Root,ntShl)); AssertEquals(1,CountDescendants(Root,ntShr));
    Shift:=FindDescendant(Root,ntShl);
    AssertEquals('<<',Copy(Source,Shift.SelectionSpan.StartOffset+1,
      Shift.SelectionSpan.EndOffset-Shift.SelectionSpan.StartOffset));
  finally Root.Free; end;
end;
procedure TestModeSpecificIdentifiersAndGlobalProperty;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example; var as:Integer; inline:Integer;begin as:=1; inline:=as;end.','fpc');
  try AssertEquals(2,CountDescendants(Root,ntAssign)); finally Root.Free; end;
  Root:=ParseLanguage('unit Example; interface function Fetch:Integer; property Value:Integer read Fetch;'+
    'implementation function Fetch:Integer;begin Result:=1;end;end.');
  try AssertEquals(1,CountDescendants(Root,ntProperty)); finally Root.Free; end;
end;
procedure TestMissingIncludeValueIsDiagnostic;
var Root:TSyntaxNode; Failed:Boolean;
begin
  Root:=nil; Failed:=False;
  try
    try Root:=ParseLanguage('program Example; const Stamp={$I %DATE%};begin end.');
    except on E:ESyntaxTreeException do Failed:=Pos('Missing compiler include value',E.Message)>0; end;
    AssertTrue(Failed,'Clock/environment substitutions must be supplied in a fingerprinted context');
  finally Root.Free; end;
end;
procedure TestGenericTypesAndRoutines;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example; type generic TBox<T>=record Value:T; end;'+
    'TInner=specialize TBox<Integer>; TOuter=specialize TBox<specialize TBox<Integer>>;'+
    'generic procedure Apply<T>(constref Value:T);begin end;begin end.');
  try AssertNotNil(Named(Root,ntTypeDecl,'TBox')); AssertNotNil(Named(Root,ntTypeDecl,'TOuter'));
    AssertEquals(1,CountDescendants(Root,ntMethod));
  finally Root.Free; end;
end;
procedure TestBitpackedAndPointerQualifiers;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example; type TBits=bitpacked array[0..7]of Boolean;'+
    'PFar=^Byte;far; PHuge=^Byte;huge; var SegmentByte:Byte absolute $0:$0;'+
    'Shared:Integer; section ''example_section'';begin Shared:=Mem[0:1];end.','fpc');
  try AssertNotNil(Named(Root,ntTypeDecl,'TBits')); AssertNotNil(Named(Root,ntVariable,'SegmentByte'));
  finally Root.Free; end;
end;
procedure TestEnumAndAssemblerExtensions;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example;type TChoice=(First,Second:=9);'+
    'begin asm nop end [''eax'',''memory''];end.');
  try AssertNotNil(Named(Root,ntTypeDecl,'TChoice')); AssertNotNil(FindDescendant(Root,ntStatements));
  finally Root.Free; end;
end;
procedure TestFinalizationWithoutInitialization;
var Root:TSyntaxNode;
begin
  Root:=ParseSource('unit Example;interface implementation finalization Halt(0);end.');
  try AssertNotNil(FindDescendant(Root,ntFinalization)); finally Root.Free; end;
end;
procedure TestMacPasConditionals;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example;{$setc LEVEL:=7}{$setc COPIED:=LEVEL}'+
    '{$ifc COPIED<>7}invalid !!!{$endc}{$setc CHOSEN:=LEVEL>3}'+
    '{$ifc CHOSEN}const Selected=1;{$elifc 1}invalid !!!{$elsec}invalid !!!{$endc}'+
    '{$ifc 0}invalid !!!{$elsec}const Alternative=2;{$endc}begin end.','macpas');
  try AssertNotNil(Named(Root,ntConstant,'Selected')); AssertNotNil(Named(Root,ntConstant,'Alternative'));
  finally Root.Free; end;
end;
procedure TestMacroBudgetsAndEmptyExpansion;
var Root:TSyntaxNode; Failed:Boolean;
begin
  Root:=ParseLanguage('program Example;{$macro on}{$define EMPTY:=}'+
    StringReplace(StringOfChar('x',20000),'x','EMPTY ',[rfReplaceAll])+'begin end.');
  Root.Free;
  Root:=nil; Failed:=False;
  try
    try Root:=ParseLanguage('program Example;{$macro on}{$define HUGE:='''+StringOfChar('x',1048577)+'''}const Value=HUGE;begin end.');
    except on E:ESyntaxTreeException do Failed:=Pos('size limit',E.Message)>0; end;
    AssertTrue(Failed);
  finally Root.Free; end;
end;
procedure TestOptInAndInvalidScalarNames;
var Root:TSyntaxNode; Failed:Boolean;
begin
  Root:=nil; Failed:=False;
  try
    try Root:=ParseSource('program Example;procedure Apply(constref Value:Integer);begin end;begin end.');
    except on E:ESyntaxTreeException do Failed:=True; end;
    AssertTrue(Failed,'FPC parameter grammar must be opt-in');
  finally Root.Free; end;
  Root:=nil; Failed:=False;
  try
    try Root:=ParseLanguage('program Example;{$setc TRUE:=0}begin end.','macpas');
    except on E:ESyntaxTreeException do Failed:=Pos('shadows a built-in',E.Message)>0; end;
    AssertTrue(Failed);
  finally Root.Free; end;
  Root:=nil; Failed:=False;
  try
    try Root:=ParseLanguage('program Example;{$setc VALUE:=2 or 4}begin end.','macpas');
    except on E:ESyntaxTreeException do Failed:=Pos('Boolean operand',E.Message)>0; end;
    AssertTrue(Failed,'Unsupported integer SETC must not silently become Boolean 1');
  finally Root.Free; end;
end;
procedure TestDeclarationTrackingAndReuse;
var B:TPasSyntaxTreeBuilder; C:TPasParserContext; Resolver:TLanguageDeclarations;
  S:TStringStream; Root:TSyntaxNode; Failed:Boolean;
  procedure Run(const Text:string);
  begin
    S:=TStringStream.Create(Text);
    try Root:=B.Run(S,'Example.pas'); finally S.Free; end;
    Root.Free;
  end;
begin
  B:=TPasSyntaxTreeBuilder.Create; C:=nil; Resolver:=TLanguageDeclarations.Create;
  try
    C:=TPasParserContext.Create(36,36,nil,nil,nil,False,nil,nil,True,'objfpc',nil,True);
    C.ApplyTo(B); B.Lexer.Lexer.OnResolveDeclaration:=Resolver.Resolve;
    Run('program Example;{$if declared(TLocal)}invalid !!!{$endif}'+
      'type TLocal=record Value:Integer;end;{$if not declared(TLocal)}invalid !!!{$endif}'+
      'procedure Apply(ParameterValue:Integer);const LocalValue=1;'+
      '{$if not declared(ParameterValue)}invalid !!!{$endif}'+
      '{$if not declared(LocalValue)}invalid !!!{$endif}begin end;'+
      '{$if declared(LocalValue) or declared(ParameterValue)}invalid !!!{$endif}begin end.');
    Run('program Other;{$if declared(TLocal)}invalid !!!{$endif}begin end.');
    Run('program Prototype;procedure Apply(ParameterValue:Integer);forward;'+
      '{$if declared(ParameterValue)}invalid !!!{$endif}begin end.');
    Run('program Imported;procedure Apply(ParameterValue:Integer);external ''example'';'+
      '{$if declared(ParameterValue)}invalid !!!{$endif}begin end.');
    Run('unit Example; interface procedure Apply(ParameterValue:Integer);'+
      '{$if declared(ParameterValue)}invalid !!!{$endif}'+
      'type TLocal=class procedure Method(ParameterValue:Integer);'+
      '{$if declared(ParameterValue)}invalid !!!{$endif}end;implementation end.');
    Failed:=False;
    try Run('program Broken;{$if declared(UnknownExternal)}begin{$endif}end.');
    except on E:ESyntaxTreeException do Failed:=Pos('Cannot resolve DECLARED',E.Message)>0; end;
    AssertTrue(Failed);
    Run('program Reused;{$if declared(TLocal)}invalid !!!{$endif}begin end.');
  finally C.Free; B.Free; Resolver.Free; end;
end;
procedure TestExpansionSerializationAndUTF16;
var Root,Restored,Decl:TSyntaxNode; Serializer:TBinarySerializer; Stream:TMemoryStream; Source:string;
begin
  Source:='program Example; { '+#$D83D+#$DE00+' } {$macro on}{$define VALUE:=17}'+
    'const Expanded=VALUE; AfterExpansion=8;begin end.';
  Root:=ParseLanguage(Source); Restored:=nil; Serializer:=TBinarySerializer.Create; Stream:=TMemoryStream.Create;
  try
    Decl:=Named(Root,ntConstant,'AfterExpansion'); AssertTrue(Decl.SelectionSpan.IsValid);
    AssertEquals(Pos('AfterExpansion',Source)-1,Decl.SelectionSpan.StartOffset);
    AssertTrue(Serializer.Write(Stream,Root)); Stream.Position:=0;
    AssertTrue(Serializer.Read(Stream,Restored));
    AssertEquals(Ord(srPartial),Ord(Restored.SourceRangeKind));
    AssertEquals(Decl.SelectionSpan.StartOffset,Named(Restored,ntConstant,'AfterExpansion').SelectionSpan.StartOffset);
  finally Stream.Free; Serializer.Free; Restored.Free; Root.Free; end;
end;
procedure TestRoutineIncludeUsesUnqualifiedName;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example;type TExample=class procedure Alpha;end;'+
    'procedure TExample.Alpha;const RoutineName={$I %CurrentRoutine%};begin end;begin end.');
  try AssertEquals('Alpha',TValuedSyntaxNode(FindDescendant(Named(Root,ntConstant,'RoutineName'),ntLiteral)).Value);
  finally Root.Free; end;
end;
procedure TestVerifiedConditionalIntrinsics;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example;{$if (HIGH(TLayout)=31) and (LOW(UnitScope.TLayout)=0)'+
    ' and (SIZEOF(TLayout)=8) and (SIZEOF(UnitScope.Inner.TLarge)>2147483647)}'+
    'const Selected=1;{$else}invalid !!!{$endif}begin end.',
    'objfpc',nil,['HIGH(TLayout)=31','LOW(UnitScope.TLayout)=0','SIZEOF(TLayout)=8',
    'SIZEOF(UnitScope.Inner.TLarge)=4294967296']);
  try AssertNotNil(Named(Root,ntConstant,'Selected')); finally Root.Free; end;
end;
procedure TestMissingIntrinsicAndValidation;
var Root:TSyntaxNode; Failed:Boolean; Lex:TmwBasePasLex;
begin
  Root:=nil; Failed:=False;
  try
    try Root:=ParseLanguage('program Example;{$if HIGH(TUnavailable)>0}begin{$endif}end.');
    except on E:ESyntaxTreeException do Failed:=Pos('Missing verified conditional intrinsic',E.Message)>0; end;
    AssertTrue(Failed);
  finally Root.Free; end;
  Lex:=TmwBasePasLex.Create;
  try
    Failed:=False;
    try Lex.SetConditionalIntrinsics(['HIGH(T)=1','high( T )=2']);
    except on E:EArgumentException do Failed:=True; end;
    AssertTrue(Failed);
    Failed:=False;
    try Lex.SetConditionalIntrinsics(['HIGH(T..Value)=1']);
    except on E:EArgumentException do Failed:=True; end;
    AssertTrue(Failed);
    Failed:=False;
    try Lex.SetConditionalIntrinsics(['RUN(T)=1']);
    except on E:EArgumentException do Failed:=True; end;
    AssertTrue(Failed);
    Failed:=False;
    try Lex.SetConditionalIntrinsics(['SIZEOF(T)=-1']);
    except on E:EArgumentException do Failed:=True; end;
    AssertTrue(Failed);
  finally Lex.Free; end;
end;
procedure TestIntegerConditionals;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example;{$if ((1 shl SHIFT)=32) and ((127 and 15)=15)'+
    ' and ((8 or 2)=10) and ((15 xor 7)=8) and ((not 7)=-8)'+
    ' and ((not 0)=1) and ((not 1)=0) and (true+2=3) and ((2 and true)=0)'+
    ' and ((1 or 2)=1) and ((0 and 2)=0)'+
    ' and ((32 shr 2)=8) and ((OFFSET+7-2)=25) and ((3*8 div 4 mod 5)=1)}const Selected=1;'+
    '{$else}invalid !!!{$endif}begin end.','objfpc',nil,nil,['SHIFT=5','OFFSET=20']);
  try AssertNotNil(Named(Root,ntConstant,'Selected')); finally Root.Free; end;
end;
procedure TestShortCircuitUnknownValues;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example;{$if false and UnknownValue}invalid !!!{$endif}'+
    '{$if true or (HIGH(TUnavailable)>0)}const Selected=1;{$endif}'+
    '{$ifc not undefined MISSING and MISSING}invalid !!!{$endc}'+
    '{$if false and ((1 and UNKNOWN)=3)}invalid !!!{$endif}'+
    '{$if false and (-UNKNOWN>0)}invalid !!!{$endif}begin end.','macpas');
  try AssertNotNil(Named(Root,ntConstant,'Selected')); finally Root.Free; end;
end;
procedure TestSetcDefinitionAndBooleanType;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example;{$setc FLAG:=false}'+
    '{$ifndef FLAG}invalid !!!{$endif}{$ifc FLAG}invalid !!!{$endc}'+
    '{$setc FLAG:=true}{$ifc not defined FLAG or not FLAG}invalid !!!{$endc}'+
    '{$setc COPY:=FLAG}{$ifc not COPY}invalid !!!{$endc}'+
    '{$undef FLAG}{$ifdef FLAG}invalid !!!{$endif}'+
    '{$ifc defined FLAG and FLAG}invalid !!!{$endc}begin end.','macpas');
  Root.Free;
end;
procedure TestTypedConstantLinkage;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example;const Exported:Pointer=nil;public name ''example_export'';'+
    'begin end.');
  try AssertNotNil(Named(Root,ntConstant,'Exported')); finally Root.Free; end;
end;
procedure TestMixedRoutineDirectives;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('unit Example;interface procedure Work; iocheck;'+
    '[public,alias:''example_work'']; nostackframe;implementation '+
    'procedure Work; iocheck; [public,alias:''example_work'']; nostackframe;begin end;end.');
  try AssertEquals(2,CountDescendants(Root,ntMethod)); finally Root.Free; end;
end;
procedure TestSpecializedExpression;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('program Example;type generic TBox<T>=record Value:T;end;'+
    'var Value:Integer;begin specialize TBox<Integer>(Value).Value:=1;end.');
  try AssertEquals(1,CountDescendants(Root,ntAssign)); finally Root.Free; end;
end;
procedure TestMacPasBindingSyntax;
var Root:TSyntaxNode;
begin
  Root:=ParseLanguage('unit Example;interface type TCallback=reference to procedure(Value:Integer);cblock;'+
    'procedure Apply(property:Pointer; Class:Pointer; out:Pointer); external name ''apply'';'+
    'function FormatText(Text:PChar;...):Integer;external name ''format_text'';implementation end.','macpas');
  try AssertNotNil(Named(Root,ntTypeDecl,'TCallback')); AssertEquals(2,CountDescendants(Root,ntMethod));
  finally Root.Free; end;
end;
procedure TestConditionalArithmeticBounds;
var Root:TSyntaxNode; Expression:string; Failed:Boolean;
begin
  for Expression in TArray<string>.Create('MAXIMUM+1','MINIMUM-1','MAXIMUM*2',
    'MINIMUM*-1','-MINIMUM','MINIMUM div -1','1 div 0','1 mod 0','1 shl 64','1 shl -1','1 and 2') do
  begin
    Failed:=False; Root:=nil;
    try
      try Root:=ParseLanguage('program Example;{$if ('+Expression+')=0}begin{$else}begin{$endif}end.',
        'objfpc',nil,nil,['MAXIMUM=9223372036854775807','MINIMUM=-9223372036854775808']);
      except on E:ESyntaxTreeException do Failed:=True; end;
      AssertTrue(Failed,'Invalid arithmetic must diagnose: '+Expression);
    finally Root.Free; end;
  end;
  Root:=ParseLanguage('program Example;{$if (MINIMUM mod -1)=0}const Selected=1;'+
    '{$else}invalid !!!{$endif}begin end.','objfpc',nil,nil,['MINIMUM=-9223372036854775808']);
  try AssertNotNil(Named(Root,ntConstant,'Selected')); finally Root.Free; end;
end;
procedure TestSetcClearPreservesContextValues;
var B:TPasSyntaxTreeBuilder; C:TPasParserContext; S:TStringStream; Root:TSyntaxNode;
begin
  B:=TPasSyntaxTreeBuilder.Create; C:=nil; S:=nil;
  try
    C:=TPasParserContext.Create(36,36,nil,nil,nil,False,nil,['EXTERNAL_COUNT=7'],True,'macpas');
    C.ApplyTo(B);
    S:=TStringStream.Create('program First;{$setc FLAG:=true}begin end.');
    Root:=B.Run(S); Root.Free; FreeAndNil(S); B.ClearDefines;
    S:=TStringStream.Create('program Second;{$ifdef FLAG}invalid !!!{$endif}'+
      '{$undef EXTERNAL_COUNT}{$if EXTERNAL_COUNT<>7}invalid !!!{$endif}begin end.');
    Root:=B.Run(S); Root.Free;
  finally S.Free; C.Free; B.Free; end;
end;
procedure RunLanguageFeaturesTests;
begin
  RunTest('Language.MacroPhysicalSelection',TestMacrosAndPhysicalSelection);
  RunTest('Language.GeneratedNameSelection',TestGeneratedNamesAreNotPhysicalSelections);
  RunTest('Language.MacroStateAndQuotes',TestMacroStateAndQuotedText);
  RunTest('Language.IncludeValuesAndRoutineScopes',TestIncludeValuesAndNestedRoutines);
  RunTest('Language.RecursiveMacro',TestRecursiveMacroIsBounded);
  RunTest('Language.ConstRefImportsAndVariables',TestConstRefImportsAndVariableLinkage);
  RunTest('Language.Operators',TestGlobalAndClassOperators);
  RunTest('Language.CommentsAndShifts',TestNestedCommentsAndShiftRanges);
  RunTest('Language.ModeAndGlobalProperty',TestModeSpecificIdentifiersAndGlobalProperty);
  RunTest('Language.MissingIncludeValue',TestMissingIncludeValueIsDiagnostic);
  RunTest('Language.Generics',TestGenericTypesAndRoutines);
  RunTest('Language.PackedAndSegmentedTypes',TestBitpackedAndPointerQualifiers);
  RunTest('Language.EnumAndAssembler',TestEnumAndAssemblerExtensions);
  RunTest('Language.FinalizationOnly',TestFinalizationWithoutInitialization);
  RunTest('Language.MacPasConditionals',TestMacPasConditionals);
  RunTest('Language.DeclarationScopesAndReuse',TestDeclarationTrackingAndReuse);
  RunTest('Language.ExpansionSerializationUTF16',TestExpansionSerializationAndUTF16);
  RunTest('Language.RoutineIncludeName',TestRoutineIncludeUsesUnqualifiedName);
  RunTest('Language.MacroBudgetsAndEmpty',TestMacroBudgetsAndEmptyExpansion);
  RunTest('Language.OptInAndInvalidScalars',TestOptInAndInvalidScalarNames);
  RunTest('Language.VerifiedIntrinsics',TestVerifiedConditionalIntrinsics);
  RunTest('Language.IntrinsicValidation',TestMissingIntrinsicAndValidation);
  RunTest('Language.IntegerConditionals',TestIntegerConditionals);
  RunTest('Language.ShortCircuitUnknownValues',TestShortCircuitUnknownValues);
  RunTest('Language.SetcDefinitionAndType',TestSetcDefinitionAndBooleanType);
  RunTest('Language.TypedConstantLinkage',TestTypedConstantLinkage);
  RunTest('Language.MixedRoutineDirectives',TestMixedRoutineDirectives);
  RunTest('Language.SpecializedExpression',TestSpecializedExpression);
  RunTest('Language.MacPasBindings',TestMacPasBindingSyntax);
  RunTest('Language.ConditionalArithmeticBounds',TestConditionalArithmeticBounds);
  RunTest('Language.SetcClearAndContext',TestSetcClearPreservesContextValues);
end;
end.

unit DelphiAST;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}

interface

uses
  SysUtils, Classes, Generics.Collections, SimpleParser, SimpleParser.Lexer,
  SimpleParser.Lexer.Types, DelphiAST.Classes, DelphiAST.Consts, DelphiAST.SimpleParserEx, DelphiAST.Source;

type
  TPasFragmentKind = (pfNone, pfInterfaceDeclarations, pfImplementationDeclarations, pfStatements);

  ESyntaxTreeException = class(EParserException)
  strict private
    FSyntaxTree: TSyntaxNode;
  public
    constructor Create(Line, Col: Integer; const FileName, Msg: string; SyntaxTree: TSyntaxNode); reintroduce;
    destructor Destroy; override;

    property SyntaxTree: TSyntaxNode read FSyntaxTree write FSyntaxTree;
  end;

  TNodeStack = class
  strict private
    FLexer: TPasLexer;
    FStack: TStack<TSyntaxNode>;
    FMarkers: TDictionary<TSyntaxNode, Integer>;

    function GetCount: Integer; inline;
  public
    constructor Create(Lexer: TPasLexer);
    destructor Destroy; override;

    function AddChild(Typ: TSyntaxNodeType): TSyntaxNode; overload;
    function AddChild(Node: TSyntaxNode): TSyntaxNode; overload;
    function AddValuedChild(Typ: TSyntaxNodeType; const Value: string): TSyntaxNode;

    procedure Clear; inline;
    function Peek: TSyntaxNode; inline;
    // Inlining managed source-frame finalization triggers an FPC compiler ICE.
    function Pop: TSyntaxNode;
    function SuspendTop: TSyntaxNode;
    procedure RestoreTop(Node: TSyntaxNode);

    function Push(Typ: TSyntaxNodeType): TSyntaxNode; overload;
    function Push(Node: TSyntaxNode): TSyntaxNode; overload;
    function PushCompoundSyntaxNode(Typ: TSyntaxNodeType): TSyntaxNode;
    function PushValuedNode(Typ: TSyntaxNodeType; const Value: string): TSyntaxNode;

    property Count: Integer read GetCount;
  end;

  TPasSyntaxTreeBuilder = class(TmwSimplePasParEx)
  private type
    TTreeBuilderMethod = procedure of object;
    TDeclarationScope = class(TDictionary<string, Boolean>)
      PreviousRoutine: string;
      Prototype: Boolean;
      Routine: Boolean;
    end;
    TDeclarationScopes = TObjectList<TDeclarationScope>;
  private
    FTrackDeclarations:Boolean;
    FDeclarationScopes:TDeclarationScopes;
    FExternalResolver:TResolveDeclarationEvent;
    FFragmentKind: TPasFragmentKind;
    procedure EnterDeclarationScope(Prototype:Boolean=False; Routine:Boolean=False);
    procedure LeaveDeclarationScope;
    procedure DeclareLocal(const Name:string; ParentScope:Boolean=False);
    function ResolveLocalDeclaration(Sender:TmwBasePasLex; const Identifier:string; out Declared:Boolean):Boolean;
    procedure BuildExpressionTree(ExpressionMethod: TTreeBuilderMethod);
    procedure BuildParametersList(ParametersListMethod: TTreeBuilderMethod);
    procedure RearrangeVarSection(const VarSect: TSyntaxNode);
    procedure ParserMessage(Sender: TObject; const Typ: TMessageEventType; const Msg: string; X, Y: Integer);
    function NodeListToString(NamesNode: TSyntaxNode): string;
    procedure MoveMembersToVisibilityNodes(TypeNode: TSyntaxNode);
    procedure CallInheritedConstantExpression; inline;
    procedure CallInheritedExpression; inline;
    procedure CallInheritedFormalParameterList; inline;
    procedure CallInheritedPropertyParameterList; inline;
    procedure SetCurrentCompoundNodesEndPosition; inline;
    procedure DoOnComment(Sender: TObject; const Text: string);
    function DequoteString(const S: string): string;
    function GetMainSection(Node: TSyntaxNode): TSyntaxNode;
  protected
    FStack: TNodeStack;
    FComments: TObjectList<TCommentNode>;
    FClassPrefix: Boolean;
    procedure AccessSpecifier; override;
    procedure AdditiveOperator; override;
    procedure AddressOp; override;
    procedure AlignmentParameter; override;
    procedure AnonymousMethod; override;
    procedure AnonymousMethodType; override;
    procedure AnonymousMethodTypeFunction; override;
    procedure AnonymousMethodTypeProcedure; override;
    procedure ArrayBounds; override;
    procedure ArrayConstant; override;
    procedure ArrayDimension; override;
    procedure ArrayOfConst; override;
    procedure AsmFragment; override;
    procedure AsmLabelAt; override;
    procedure AsmStatement; override;
    procedure AsmStatements; override;
    procedure AsOp; override;
    procedure AssignOp; override;
    procedure AtExpression; override;
    procedure CaseElseStatement; override;
    procedure CaseLabel; override;
    procedure CaseLabelList; override;
    procedure CaseSelector; override;
    procedure CaseStatement; override;
    procedure ClassClass; override;
    procedure ClassConstraint; override;
    procedure ClassField; override;
    procedure ClassForward; override;
    procedure ClassFunctionHeading; override;
    procedure ClassOperatorHeading; override;
    procedure ClassHelper; override;
    procedure ClassMethod; override;
    procedure ClassMethodResolution; override;
    procedure ClassMethodHeading; override;
    procedure ClassMethodOrProperty; override;
    procedure ClassProcedureHeading; override;
    procedure ClassProperty; override;
    procedure ClassReferenceType; override;
    procedure ClassType; override;
    procedure CompilerDirective; override;
    procedure CompoundStatement; override;
    procedure FPCBitpackedType; override;
    procedure FPCParameterLocation; override;
    procedure FPCVarargsParameter; override;
    procedure FPCRoutineDirective; override;
    procedure FPCOperatorHeading; override;
    procedure FPCOperatorName; override;
    procedure FPCOperatorSymbol; override;
    procedure FPCImportDirective; override;
    procedure ConstParameter; override;
    procedure ConstantDeclaration; override;
    procedure ConstantExpression; override;
    procedure ConstantName; override;
    procedure ConstraintList; override;
    procedure ConstSection; override;
    procedure ConstantValue; override;
    procedure ConstantValueTyped; override;
    procedure ConstructorConstraint; override;
    procedure ConstructorName; override;
    procedure ContainsClause; override;
    procedure DestructorName; override;
    procedure DirectiveAbstract; override;
    procedure DirectiveBinding; override;
    procedure DirectiveBindingMessage; override;
    procedure DirectiveCalling; override;
    procedure DirectiveDeprecated; override;
    procedure DirectiveExperimental; override;
    procedure DirectiveInline; override;
    procedure DirectiveLibrary; override;
    procedure DirectivePlatform; override;
    procedure DirectiveSealed; override;
    procedure DirectiveVarargs; override;
    procedure DispInterfaceForward; override;
    procedure DoubleAddressOp; override;
    procedure DotOp; override;
    procedure ElseExpression; override;
    procedure ElseStatement; override;
    procedure EmptyStatement; override;
    procedure EnumeratedType; override;
    procedure ExceptBlock; override;
    procedure ExceptionBlockElseBranch; override;
    procedure ExceptionHandler; override;
    procedure ExceptionVariable; override;
    procedure ExplicitType; override;
    procedure ExportedHeading; override;
    procedure ExportsClause; override;
    procedure ExportsElement; override;
    procedure ExportsName; override;
    procedure ExportsNameId; override;
    procedure Expression; override;
    procedure ExpressionList; override;
    procedure ExternalDirective; override;
    procedure ExternalDependency; override;
    procedure FieldList; override;
    procedure FieldName; override;
    procedure FinalizationSection; override;
    procedure FinallyBlock; override;
    procedure FormalParameterList; override;
    procedure ForStatement; override;
    procedure ForStatementDownTo; override;
    procedure ForStatementFrom; override;
    procedure ForStatementIn; override;
    procedure ForStatementTo; override;
    procedure ForwardDeclaration; override;
    procedure FunctionHeading; override;
    procedure FunctionMethodDeclaration; override;
    procedure FunctionMethodName; override;
    procedure FunctionProcedureName; override;
    procedure GotoStatement; override;
    procedure TernaryOp; override;
    procedure IfStatement; override;
    procedure Identifier; override;
    procedure ImplementationSection; override;
    procedure ImplementsSpecifier; override;
    procedure IndexSpecifier; override;
    procedure IndexOp; override;
    procedure InheritedStatement; override;
    procedure InheritedVariableReference; override;
    procedure InitializationSection; override;
    procedure InlineVarDeclaration; override;
    procedure InlineVarSection; override;
    procedure InterfaceForward; override;
    procedure InterfaceGUID; override;
    procedure InterfaceSection; override;
    procedure InterfaceType; override;
    procedure IsNotOp; override;
    procedure LabelDeclarationSection; override;
    procedure LabeledStatement; override;
    procedure LabelId; override;
    procedure LibraryFile; override;
    procedure MainUsesClause; override;
    procedure MainUsedUnitStatement; override;
    procedure MethodKind; override;
    procedure MultiplicativeOperator; override;
    procedure NotInOp; override;
    procedure NameSpecifier; override;
    procedure NotOp; override;
    procedure NilToken; override;
    procedure Number; override;
    procedure ObjectField; override;
    procedure ObjectMethodHeading; override;
    procedure ObjectProperty; override;
    procedure ObjectForward; override;
    procedure ObjectNameOfMethod; override;
    procedure ObjectType; override;
    procedure OutParameter; override;
    procedure PackageFile; override;
    procedure ParseFile; override;
    procedure Semicolon; override;
    procedure ParameterFormal; override;
    procedure ParameterName; override;
    procedure RoutineBodyEnd; override;
    procedure PointerSymbol; override;
    procedure PointerType; override;
    procedure ProceduralDirectiveOf; override;
    procedure ProceduralType; override;
    procedure ProcedureHeading; override;
    procedure ProcedureMethodName; override;
    procedure ProcedureDeclarationSection; override;
    procedure ProcedureProcedureName; override;
    procedure ProgramFile; override;
    procedure PropertyName; override;
    procedure PropertyParameterList; override;
    procedure RaiseStatement; override;
    procedure RecordAlignValue; override;
    procedure RecordConstraint; override;
    procedure RecordConstant; override;
    procedure RecordFieldConstant; override;
    procedure RecordType; override;
    procedure RecordVariant; override;
    procedure RecordVariantSection; override;
    procedure RecordVariantTag; override;
    procedure RelativeOperator; override;
    procedure RepeatStatement; override;
    procedure ResourceDeclaration; override;
    procedure ResourceValue; override;
    procedure RequiresClause; override;
    procedure RequiresIdentifier; override;
    procedure RequiresIdentifierId; override;
    procedure Resident; override;
    procedure ReturnType; override;
    procedure RoundClose; override;
    procedure RoundOpen; override;
    procedure SetConstructor; override;
    procedure SetElement; override;
    procedure SimpleStatement; override;
    procedure SimpleType; override;
    procedure StatementList; override;
    procedure StorageDefault; override;
    procedure StringConst; override;
    procedure StringConstSimple; override;
    procedure StringStatement; override;
    procedure StructuredType; override;
    procedure SubrangeType; override;
    procedure ThenExpression; override;
    procedure TagField; override;
    procedure TagFieldTypeName; override;
    procedure ThenStatement; override;
    procedure TryStatement; override;
    procedure TypeArgs; override;
    procedure TypeDeclaration; override;
    procedure TypeId; override;
    procedure TypeParamDecl; override;
    procedure TypeParams; override;
    procedure TypeSection; override;
    procedure TypeSimple; override;
    procedure UnaryMinus; override;
    procedure UnitFile; override;
    procedure UnitName; override;
    procedure UnitId; override;
    procedure UsesClause; override;
    procedure UsedUnitName; override;
    procedure VarAbsolute; override;
    procedure VarDeclaration; override;
    procedure VarName; override;
    procedure VarParameter; override;
    procedure VarSection; override;
    procedure VisibilityAutomated; override;
    procedure VisibilityPrivate; override;
    procedure VisibilityProtected; override;
    procedure VisibilityPublic; override;
    procedure VisibilityPublished; override;
    procedure VisibilityStrictPrivate; override;
    procedure VisibilityStrictProtected; override;
    procedure WhileStatement; override;
    procedure WithExpressionList; override;
    procedure WithStatement; override;

    procedure AttributeSections; override;
    procedure Attribute; override;
    procedure AttributeName; override;
    procedure AttributeArguments; override;
    procedure PositionalArgument; override;
    procedure NamedArgument; override;
    procedure AttributeArgumentName; override;
    procedure AttributeArgumentExpression; override;
  public
    constructor Create; override;
    destructor Destroy; override;
    function Run(SourceStream: TStream): TSyntaxNode; reintroduce; overload; virtual;
    function Run(SourceStream: TStream; const SourceFileName: string): TSyntaxNode; reintroduce; overload;
    class function Run(const FileName: string; InterfaceOnly: Boolean = False;
      IncludeHandler: IIncludeHandler = nil;
      OnHandleString: TStringEvent = nil): TSyntaxNode; reintroduce; overload; static;
    class function Run(const FileName: string; InterfaceOnly: Boolean;
      IncludeHandler: IIncludeHandler; ACompilerVersion: Double;
      OnHandleString: TStringEvent = nil): TSyntaxNode; reintroduce; overload; static;
    procedure InitDefinesForCompilerVersion(AVersion: Double);
    property Comments: TObjectList<TCommentNode> read FComments;
    /// Explicit standalone context; the default still requires a complete module.
    property TrackDeclarations:Boolean read FTrackDeclarations write FTrackDeclarations;
    property FragmentKind: TPasFragmentKind read FFragmentKind write FFragmentKind;
  end;

implementation

uses
  TypInfo, StrUtils;

{$IFDEF FPC}
  type
    TStringStreamHelper = class helper for TStringStream
      class function Create: TStringStream; overload;
      procedure LoadFromFile(const FileName: string);
    end;

  { TStringStreamHelper }

  class function TStringStreamHelper.Create: TStringStream;
  begin
    Result := TStringStream.Create('');
  end;

  procedure TStringStreamHelper.LoadFromFile(const FileName: string);
  begin
    Self.Size:=0;
    Self.WriteString(ReadSourceFile(FileName));
    Self.Position:=0;
  end;
{$ENDIF}

// do not use const strings here to prevent allocating new strings every time

type
  TAttributeValue = (atAsm, atTrue, atFunction, atProcedure, atOperator, atClass_Of, atClass,
    atConst, atConstructor, atDestructor, atEnum, atInterface, atNil, atNumeric,
    atOut, atPointer, atName, atString, atSubRange, atVar, atDispInterface, atType{ExplicitType},
    atObject, atSealed, atAbstract, atBegin, atOf_Object{procedure of object},
    atVarargs, atExternal{Varargs and external are mutually exclusive},
    atStatic, atAbsolute);
var
  AttributeValues: array[TAttributeValue] of string;

procedure InitAttributeValues;
var
  value: TAttributeValue;
  AttributeStr: string;
begin
  for value := Low(TAttributeValue) to High(TAttributeValue) do begin
    AttributeStr:= Copy(LowerCase(GetEnumName(TypeInfo(TAttributeValue), Ord(value))), 3);
    AttributeStr:= StringReplace(AttributeStr, '_', ' ', [rfReplaceAll]);
    AttributeValues[value] := AttributeStr;
  end;
end;

procedure FinalizeSourceRanges(Node: TSyntaxNode);
var Child: TSyntaxNode;
begin
  for Child in Node.ChildNodes do FinalizeSourceRanges(Child);
  if Node.HasChildren and (Node.SourceRangeKind in [srUnknown,srToken,srDerived]) then
    Node.DeriveSourceSpans;
end;

procedure MarkPartialSourceRanges(Node: TSyntaxNode);
var Child: TSyntaxNode;
begin
  for Child in Node.ChildNodes do MarkPartialSourceRanges(Child);
  if Node.SourceRangeKind in [srExact,srDerived] then
    Node.SetSourceSpans(Node.SourceSpans,srPartial);
end;

procedure AssignLexerPositionToNode(const Lexer: TPasLexer; const Node: TSyntaxNode);
var Spans: TSourceSpans; Span: TSourceSpan;
begin
  Node.LineSeq := Lexer.PosXY.LineSeq;
  Node.Col := Lexer.PosXY.X;
  Node.Line := Lexer.PosXY.Y;
  Node.FileName := Lexer.FileName;
  Span := Lexer.SourceTracker.Current;
  if Span.IsValid and (Lexer.Lexer.TokenID <> ptNull) then
  begin SetLength(Spans,1); Spans[0]:=Span; Node.SetSourceSpans(Spans,srToken); Node.SelectionSpan:=Span; end;
end;

{ TNodeStack }

function TNodeStack.AddChild(Typ: TSyntaxNodeType): TSyntaxNode;
begin
  Result := FStack.Peek.AddChild(TSyntaxNode.Create(Typ));
  AssignLexerPositionToNode(FLexer, Result);
end;

function TNodeStack.AddChild(Node: TSyntaxNode): TSyntaxNode;
begin
  Result := FStack.Peek.AddChild(Node);
end;

function TNodeStack.AddValuedChild(Typ: TSyntaxNodeType;
  const Value: string): TSyntaxNode;
begin
  Result := FStack.Peek.AddChild(TValuedSyntaxNode.Create(Typ));
  AssignLexerPositionToNode(FLexer, Result);

  TValuedSyntaxNode(Result).Value := Value;
end;

procedure TNodeStack.Clear;
begin
  FStack.Clear;
  FMarkers.Clear;
  FMarkers.TrimExcess;
end;

constructor TNodeStack.Create(Lexer: TPasLexer);
begin
  FLexer := Lexer;
  FStack := TStack<TSyntaxNode>.Create;
  FMarkers := TDictionary<TSyntaxNode,Integer>.Create;
end;

destructor TNodeStack.Destroy;
begin
  FMarkers.Free;
  FStack.Free;
  inherited;
end;

function TNodeStack.GetCount: Integer;
begin
  Result := FStack.Count;
end;

function TNodeStack.Peek: TSyntaxNode;
begin
  Result := FStack.Peek;
end;

function TNodeStack.Pop: TSyntaxNode;
var Marker: Integer; Spans: TSourceSpans;
begin
  Result := FStack.Pop;
  if FMarkers.TryGetValue(Result,Marker) then
  begin
    FMarkers.Remove(Result);
    Spans := FLexer.SourceTracker.Ranges(Marker,
      (Result.Typ in [ntTypeDecl,ntConstant,ntField,ntFields,ntVariable,ntVariables,ntMethod,ntProperty]) and
      (FLexer.Lexer.TokenID=ptSemiColon));
    if Length(Spans)>0 then Result.SetSourceSpans(Spans,srExact)
    else if Result.SourceRangeKind<>srExact then Result.DeriveSourceSpans;
  end;
end;

function TNodeStack.SuspendTop: TSyntaxNode;
begin
  // Temporary section lookup preserves this frame's source marker.
  Result := FStack.Pop;
end;

function TNodeStack.Push(Node: TSyntaxNode): TSyntaxNode;
begin
  if (Node.Typ=ntUnknown) and (FStack.Count=0) then
  begin
    FStack.Push(Node); FMarkers.AddOrSetValue(Node,0); Exit(Node);
  end;
  FStack.Push(Node);
  Result := Node;
  AssignLexerPositionToNode(FLexer, Result);
  Result.SetSourceSpans(nil);
  FMarkers.AddOrSetValue(Node,FLexer.SourceTracker.Mark);
end;

procedure TNodeStack.RestoreTop(Node: TSyntaxNode);
begin
  FStack.Push(Node);
end;

function TNodeStack.PushCompoundSyntaxNode(Typ: TSyntaxNodeType): TSyntaxNode;
begin
  Result := Push(Peek.AddChild(TCompoundSyntaxNode.Create(Typ)));
end;

function TNodeStack.PushValuedNode(Typ: TSyntaxNodeType;
  const Value: string): TSyntaxNode;
begin
  Result := Push(Peek.AddChild(TValuedSyntaxNode.Create(Typ)));
  TValuedSyntaxNode(Result).Value := Value;
end;

function TNodeStack.Push(Typ: TSyntaxNodeType): TSyntaxNode;
begin
  Result := FStack.Peek.AddChild(TSyntaxNode.Create(Typ));
  Push(Result);
end;

{ TPasSyntaxTreeBuilder }

procedure TPasSyntaxTreeBuilder.AccessSpecifier;
begin
  case ExID of
    ptRead:
      FStack.Push(ntRead);
    ptWrite:
      FStack.Push(ntWrite);
    else
      FStack.Push(ntUnknown);
  end;
  try
    inherited AccessSpecifier;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.AdditiveOperator;
begin
  case TokenID of
    ptMinus: FStack.AddChild(ntSub);
    ptOr: FStack.AddChild(ntOr);
    ptPlus: FStack.AddChild(ntAdd);
    ptXor: FStack.AddChild(ntXor);
  end;

  inherited;
end;

procedure TPasSyntaxTreeBuilder.AddressOp;
begin
  FStack.Push(ntAddr);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.AlignmentParameter;
begin
  FStack.Push(ntAlignmentParam);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.AnonymousMethod;
begin
  FStack.Push(ntAnonymousMethod).Attribute[anKind]:= Lexer.Token;  //function or procedure
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.AnonymousMethodType;
begin
  FStack.Push(ntAnonymousMethodType);
  try
    inherited;
  finally
    FStack.Pop
  end;
end;

procedure TPasSyntaxTreeBuilder.AnonymousMethodTypeProcedure;
begin
  FStack.Peek.Attribute[anKind]:= Lexer.Token; //procedure
  inherited;
end;

procedure TPasSyntaxTreeBuilder.AnonymousMethodTypeFunction;
begin
  FStack.Peek.Attribute[anKind]:= Lexer.Token; //function
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ArrayBounds;
begin
  FStack.Push(ntBounds);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ArrayConstant;
begin
  FStack.Push(ntExpressions);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ArrayDimension;
begin
  FStack.Push(ntDimension);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ArrayOfConst;
begin
  //do not fill the name attribute. const is a keyword, not a type.
  FStack.Push(ntType).Attribute[anKind]:= AttributeValues[atConst];
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.AsmFragment;
begin
  FStack.AddValuedChild(ntAsmFragment, Lexer.Token);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.AsmLabelAt;
begin
  FStack.AddValuedChild(ntAsmFragment, Lexer.Token);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.AsmStatement;
var
  Node, Child: TSyntaxNode;
  ValuedNode: TValuedSyntaxNode absolute Node;
  ValuedChild: TValuedSyntaxNode absolute Child;
  Optional: string;
  Previous: char;
begin
  Node:= FStack.PushValuedNode(ntAsmStatement,'');
  try
    inherited;
    Optional:= '';
    Previous:= ' ';
    for Child in Node.ChildNodes do begin
      //Store the whole statement as well as the parts.
      if (ValuedChild.Value[1] in [',', '+', '*', ']', ')', ' ','-',':']) or (Previous in ['(','[',',','+','*','-','@']) then Optional:= '';
      Previous:= ValuedChild.Value[1];
      ValuedNode.Value:= ValuedNode.Value + Optional + ValuedChild.Value;
      Optional:= ' ';
    end;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.AsmStatements;
begin
  FStack.PushCompoundSyntaxNode(ntStatements).Attribute[anKind]:= AttributeValues[atAsm];
  try
    inherited;
    SetCurrentCompoundNodesEndPosition;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.AsOp;
begin
  FStack.AddChild(ntAs);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.AssignOp;
begin
  FStack.AddChild(ntAssign);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.AtExpression;
begin
  FStack.Push(ntAt);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.Attribute;
begin
  FStack.Push(ntAttribute);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.AttributeArgumentExpression;
begin
  FStack.Push(ntValue);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.AttributeArgumentName;
begin
  //FStack.AddValuedChild(ntName, Lexer.Token);
  FStack.AddChild(ntName).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.AttributeArguments;
begin
  FStack.Push(ntArguments);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.AttributeName;
begin
  //FStack.AddValuedChild(ntName, Lexer.Token);
  FStack.AddChild(ntname).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.AttributeSections;
begin
  FStack.Push(ntAttributes);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.BuildExpressionTree(
  ExpressionMethod: TTreeBuilderMethod);
var
  RawExprNode: TSyntaxNode;
  ExprNode: TSyntaxNode;

  NodeList: TList<TSyntaxNode>;
  Node: TSyntaxNode;
  Col, Line, LineSeq: Integer;
  FileName: string;
begin
  LineSeq := Lexer.PosXY.LineSeq;
  Line := Lexer.PosXY.Y;
  Col := Lexer.PosXY.X;
  FileName := Lexer.FileName;

  RawExprNode := TSyntaxNode.Create(ntExpression);
  try
    FStack.Push(RawExprNode);
    try
      ExpressionMethod;
    finally
      FStack.Pop;
    end;

    if RawExprNode.HasChildren then
    begin
      ExprNode := FStack.Push(ntExpression);
      ExprNode.SetSourceSpans(RawExprNode.SourceSpans,RawExprNode.SourceRangeKind);
      ExprNode.SelectionSpan:=RawExprNode.SelectionSpan;
      try
        ExprNode.LineSeq := LineSeq;
        ExprNode.Line := Line;
        ExprNode.Col := Col;
        ExprNode.FileName := FileName;

        NodeList := TList<TSyntaxNode>.Create;
        try
          for Node in RawExprNode.ChildNodes do
            NodeList.Add(Node);
          TExpressionTools.RawNodeListToTree(RawExprNode, NodeList, ExprNode);
        finally
          NodeList.Free;
        end;
      finally
        FStack.Pop;
      end;
    end;
  finally
    RawExprNode.Free;
  end;
end;

//ExtractChild causes corruption of the childlist. need to investigate why.
//procedure TPasSyntaxTreeBuilder.BuildParametersList(
//  ParametersListMethod: TTreeBuilderMethod);
//var
//  Params, Temp: TSyntaxNode;
//  Attributes: TSyntaxNode;
//  ParamList, Param, TypeInfo, ParamExpr: TSyntaxNode;
//  ParamKind: string;
//begin
//  Params := TSyntaxNode.Create(ntUnknown);
//  try
//    FStack.Push(ntParameters);
//
//    FStack.Push(Params);
//    try
//      ParametersListMethod;
//    finally
//      FStack.Pop;
//    end;
//
//    for ParamList in Params.ChildNodes do
//    begin
//      TypeInfo := ParamList.ExtractChild(ntType);
//      ParamKind := ParamList.Attribute[anKind];
//      ParamExpr := ParamList.ExtractChild(ntExpression);
//      Attributes:= ParamList.ExtractChild(ntAttributes);
//
//      for Param in ParamList.ChildNodes do
//      begin
//        if Param.Typ = ntName then begin
//
//          Temp:= FStack.Push(ntParameter);
//          if ParamKind <> '' then Temp.Attribute[anKind]:= ParamKind;
//
//          Temp.Col:= Param.Col;
//          Temp.Line:= Param.Line;
//
//          if Assigned(Attributes) then FStack.AddChild(Attributes);
//
//          FStack.AddChild(Param.Clone);
//          if Assigned(TypeInfo) then FStack.AddChild(TypeInfo);
//
//          if Assigned(ParamExpr) then FStack.AddChild(ParamExpr);
//
//          FStack.Pop;
//        end;
//      end;
//    end;
//    FStack.Pop;
//  finally
//    Params.Free;
//  end;
//end;

procedure TPasSyntaxTreeBuilder.BuildParametersList(
  ParametersListMethod: TTreeBuilderMethod);
var
  Params, Temp, Attributes: TSyntaxNode;
  ParamList, Param, TypeInfo, ParamExpr: TSyntaxNode;
  ParamKind: string;
begin
  Params := TSyntaxNode.Create(ntUnknown);
  try
    FStack.Push(ntParameters);

    FStack.Push(Params);
    try
      ParametersListMethod;
    finally
      FStack.Pop;
    end;

    for ParamList in Params.ChildNodes do
    begin
      TypeInfo := ParamList.FindNode(ntType);
      ParamKind := ParamList.Attribute[anKind];
      ParamExpr := ParamList.FindNode(ntExpression);
      Attributes:= ParamList.FindNode(ntAttributes);

      for Param in ParamList.ChildNodes do
      begin
        if Param.Typ <> ntName then
          Continue;

        Temp := FStack.Push(ntParameter);
        if ParamKind <> '' then
          Temp.Attribute[anKind]:= ParamKind;

        Temp.Col := Param.Col;
        Temp.Line := Param.Line;

        if Assigned(Attributes) then
          FStack.AddChild(Attributes.Clone);

        FStack.AddChild(Param.Clone);
        if Assigned(TypeInfo) then
          FStack.AddChild(TypeInfo.Clone);

        if Assigned(ParamExpr) then
          FStack.AddChild(ParamExpr.Clone);

        FStack.Pop;
      end;
    end;
    FStack.Pop;
  finally
    Params.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.CaseElseStatement;
begin
  FStack.Push(ntCaseElse);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.CaseLabel;
begin
  FStack.Push(ntCaseLabel);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.CaseLabelList;
begin
  FStack.Push(ntCaseLabels);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.CaseSelector;
begin
  FStack.Push(ntCaseSelector);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.CaseStatement;
begin
  FStack.Push(ntCase);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.RecordVariant;
begin
  FStack.Push(ntRecordVariant);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ClassClass;
begin
  if FStack.Peek.Typ in [ntMethod, ntProperty] then
    FStack.Peek.Attribute[anClass] := AttributeValues[atTrue]
  else FClassPrefix := True;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ClassMethodOrProperty;
begin
  FClassPrefix := False;
  try
    inherited;
  finally
    FClassPrefix := False;
  end;
end;

procedure TPasSyntaxTreeBuilder.ClassField;
var
  Fields, Temp: TSyntaxNode;
  Field, TypeInfo, TypeArgs: TSyntaxNode;
  IsClassVarSection: boolean;
begin
  IsClassVarSection := FClassPrefix;
  Fields := TSyntaxNode.Create(ntFields);
  try
    FStack.Push(Fields);
    try
      inherited;
    finally
      FStack.Pop;
    end;

    TypeInfo := Fields.FindNode(ntType);
    TypeArgs := Fields.FindNode(ntTypeArgs);
    for Field in Fields.ChildNodes do
    begin
      if Field.Typ <> ntName then
        Continue;

      Temp := FStack.Push(ntField);
      if (IsClassVarSection) then Temp.Attribute[anClass]:= AttributeValues[atTrue];
      try
        Temp.AssignPositionFrom(Field);
        Temp.SetSourceSpans(Fields.SourceSpans,Fields.SourceRangeKind);

        FStack.AddChild(Field.Clone);
        TypeInfo := TypeInfo.Clone;
        if Assigned(TypeArgs) then
          TypeInfo.AddChild(TypeArgs.Clone);
        FStack.AddChild(TypeInfo);
      finally
        FStack.Pop;
      end;
    end;
  finally
    Fields.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.ObjectField;
var
  Fields, Temp: TSyntaxNode;
  Field, TypeInfo, TypeArgs: TSyntaxNode;
  IsClassVarSection: boolean;
begin
  IsClassVarSection:= FStack.Peek.HasAttribute(anClass);
  Fields := TSyntaxNode.Create(ntFields);
  try
    FStack.Push(Fields);
    try
      inherited;
    finally
      FStack.Pop;
    end;

    TypeInfo := Fields.FindNode(ntType);
    TypeArgs := Fields.FindNode(ntTypeArgs);
    for Field in Fields.ChildNodes do
    begin
      if Field.Typ <> ntName then
        Continue;

      Temp := FStack.Push(ntField);
      if (IsClassVarSection) then Temp.Attribute[anClass]:= AttributeValues[atTrue];
      try
        Temp.AssignPositionFrom(Field);
        Temp.SetSourceSpans(Fields.SourceSpans,Fields.SourceRangeKind);

        FStack.AddChild(Field.Clone);
        TypeInfo := TypeInfo.Clone;
        if Assigned(TypeArgs) then
          TypeInfo.AddChild(TypeArgs.Clone);
        FStack.AddChild(TypeInfo);
      finally
        FStack.Pop;
      end;
    end;
  finally
    Fields.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.ClassForward;
begin
  FStack.Peek.Attribute[anForwarded]:= AttributeValues[atTrue];
  FStack.Peek.Attribute[anType]:= AttributeValues[atClass];
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ClassOperatorHeading;
begin
  FStack.Peek.Attribute[anKind] := 'operator';
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ClassFunctionHeading;
begin
  if (Lexer.Token = 'operator') then FStack.Peek.Attribute[anKind]:= AttributeValues[atOperator]
  else FStack.Peek.Attribute[anKind]:= AttributeValues[atFunction];
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ClassHelper;
begin
  FStack.Push(ntHelper);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ClassMethod;
begin
  FStack.Peek.Attribute[anClass]:= AttributeValues[atTrue];
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ClassMethodResolution;
var
  PrevNode: TSyntaxNode;
begin
  PrevNode:= FStack.Peek; //Get the ntMethod node above
  PrevNode.Attribute[anKind]:= Lexer.Token;
  FStack.Push(ntResolutionClause);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ClassMethodHeading;
var PreviousRoutine:string; ScopeDepth:Integer;
begin
  PreviousRoutine:=Lexer.Lexer.CurrentRoutine;
  ScopeDepth:=0;
  if Assigned(FDeclarationScopes) then ScopeDepth:=FDeclarationScopes.Count;
  EnterDeclarationScope(True);
  try
    FStack.PushCompoundSyntaxNode(ntMethod);
    try
      inherited;
      SetCurrentCompoundNodesEndPosition;
    finally
      FStack.Pop;
    end;
  finally
    if Assigned(FDeclarationScopes) and (FDeclarationScopes.Count>ScopeDepth) then LeaveDeclarationScope;
    Lexer.Lexer.CurrentRoutine:=PreviousRoutine;
  end;
end;

procedure TPasSyntaxTreeBuilder.ClassProcedureHeading;
begin
  FStack.Peek.Attribute[anKind]:= AttributeValues[atProcedure];
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ClassProperty;
begin
  FStack.Push(ntProperty);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ClassReferenceType;
begin
  FStack.Push(ntType).Attribute[anType]:= AttributeValues[atClass_of];
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ClassType;
begin
  EnterDeclarationScope;
  try
    FStack.Push(ntType).Attribute[anType]:= AttributeValues[atClass];
    try
      inherited;
    finally
      MoveMembersToVisibilityNodes(FStack.Pop);
    end;
  finally LeaveDeclarationScope; end;
end;

procedure TPasSyntaxTreeBuilder.MoveMembersToVisibilityNodes(TypeNode: TSyntaxNode);
var
  child, vis: TSyntaxNode;
  i: Integer;
  extracted: Boolean;
begin
  vis := nil;
  i := 0;
  while i < Length(TypeNode.ChildNodes) do
  begin
    child := TypeNode.ChildNodes[i];
    extracted := false;
    if child.HasAttribute(anVisibility) then
      vis := child
    else if Assigned(vis) then
    begin
      TypeNode.ExtractChild(child);
      vis.AddChild(child);
      extracted := true;
    end;
    if not extracted then
      inc(i);
  end;
end;

procedure TPasSyntaxTreeBuilder.EnterDeclarationScope(Prototype, Routine:Boolean);
var Scope:TDeclarationScope;
begin
  if Assigned(FDeclarationScopes) then
  begin
    Scope:=TDeclarationScope.Create;
    Scope.PreviousRoutine:=Lexer.Lexer.CurrentRoutine;
    Scope.Prototype:=Prototype;
    Scope.Routine:=Routine;
    FDeclarationScopes.Add(Scope);
  end;
end;

procedure TPasSyntaxTreeBuilder.LeaveDeclarationScope;
begin
  if Assigned(FDeclarationScopes) and (FDeclarationScopes.Count>0) then
  begin
    Lexer.Lexer.CurrentRoutine:=FDeclarationScopes.Last.PreviousRoutine;
    FDeclarationScopes.Delete(FDeclarationScopes.Count-1);
  end;
end;

procedure TPasSyntaxTreeBuilder.DeclareLocal(const Name:string; ParentScope:Boolean);
var I:Integer;
begin
  if not Assigned(FDeclarationScopes) or (FDeclarationScopes.Count=0) then Exit;
  I:=FDeclarationScopes.Count-1;
  if ParentScope and (I>0) then Dec(I);
  FDeclarationScopes[I].AddOrSetValue(UpperCase(Name),True);
end;

function TPasSyntaxTreeBuilder.ResolveLocalDeclaration(Sender:TmwBasePasLex;
  const Identifier:string; out Declared:Boolean):Boolean;
var I:Integer;
begin
  for I:=FDeclarationScopes.Count-1 downto 0 do
    if FDeclarationScopes[I].ContainsKey(UpperCase(Identifier)) then
    begin Declared:=True; Exit(True); end;
  Result:=Assigned(FExternalResolver) and FExternalResolver(Sender,Identifier,Declared);
end;

procedure TPasSyntaxTreeBuilder.FPCBitpackedType;
begin
  FStack.Push(ntType).Attribute[anKind]:='bitpacked';
  try inherited; finally FStack.Pop; end;
end;

procedure TPasSyntaxTreeBuilder.FPCParameterLocation;
begin
  FStack.Push(ntExternal).Attribute[anKind]:='parameter-location';
  try inherited; finally FStack.Pop; end;
end;

procedure TPasSyntaxTreeBuilder.FPCVarargsParameter;
begin
  FStack.Push(ntParameters).Attribute[anKind]:='varargs';
  try inherited; finally FStack.Pop; end;
end;

procedure TPasSyntaxTreeBuilder.FPCRoutineDirective;
begin
  FStack.Push(ntExternal).Attribute[anKind]:=LowerCase(Lexer.Token);
  try inherited; finally FStack.Pop; end;
end;

procedure TPasSyntaxTreeBuilder.FPCOperatorHeading;
begin
  FStack.Peek.Attribute[anKind]:='operator';
  inherited;
end;

procedure TPasSyntaxTreeBuilder.FPCOperatorName;
var NameNode:TSyntaxNode;
begin
  NameNode:=FStack.Push(ntName);
  try
    inherited;
    NameNode.Attribute[anName]:=ParsedFPCOperatorName;
  finally FStack.Pop; end;
  FStack.Peek.SelectionSpan:=NameNode.SelectionSpan;
  Lexer.Lexer.CurrentRoutine:='';
end;

procedure TPasSyntaxTreeBuilder.FPCOperatorSymbol;
var Span:TSourceSpan;
begin
  Span:=Lexer.SourceTracker.Current;
  if Span.IsValid and (TokenID=ptStar) and (Lexer.Lexer.Buffer.Buf[Lexer.Lexer.RunPos]='*') then
  begin Inc(Span.EndOffset); Inc(Span.EndCharacter); Inc(Span.EndSequence); end;
  FStack.Peek.SelectionSpan:=Span;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.FPCImportDirective;
begin
  FStack.Push(ntExternal).Attribute[anKind]:='fpc-import';
  try inherited; finally FStack.Pop; end;
end;

procedure TPasSyntaxTreeBuilder.ConstParameter;
begin
  FStack.Push(ntParameters).Attribute[anKind]:= AttributeValues[atConst];
  if Lexer.Lexer.FPCSyntax and SameText(Lexer.Token,'constref') then FStack.Peek.Attribute[anKind]:='constref';
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ConstructorName;
var
  Temp: TSyntaxNode;
begin
  Temp := FStack.Peek;
  Temp.Attribute[anKind]:= AttributeValues[atConstructor];
  Temp.SelectionSpan:=Lexer.SourceTracker.Current;
  Temp.Attribute[anName]:= Lexer.Token;
  inherited;
end;

function TPasSyntaxTreeBuilder.GetMainSection(Node: TSyntaxNode): TSyntaxNode;
var
  Temp: TSyntaxNode;
begin
  if not Assigned(Node.ParentNode) and (FStack.Count > 1) then begin
    // Raw expressions and statements are temporarily detached. Directives
    // belong to the containing section, never to their operand lists.
    Temp:= FStack.SuspendTop;
    try
      Result:=GetMainSection(FStack.Peek);
    finally
      // Restoring the stack must not overwrite the original source position.
      FStack.RestoreTop(Temp);
    end;
    Exit;
  end;
  if not(Assigned(Node.ParentNode)) then Exit(Node); //return the root node.
  while Assigned(Node.ParentNode.ParentNode) do Node:= Node.ParentNode;
  if (Node.ParentNode.Typ in [ntProgram, ntLibrary, ntPackage]) then Exit(Node.ParentNode);
  Result:= Node;
end;

procedure TPasSyntaxTreeBuilder.CompilerDirective;
var
  Directive: string;
  Node: TValuedSyntaxNode;
  Part2: integer;
  Root: TSyntaxNode;
begin
  Directive := Lexer.Token;
  if not (Directive.EndsWith('}') or Directive.EndsWith('*)')) then
    raise ESyntaxTreeException.Create(Lexer.PosXY.Y, Lexer.PosXY.X,
      Lexer.FileName, 'Unterminated compiler directive', nil);
  //Always place the compiler directive directly under the `ntInterface` or `ntImplementation` node
  //or in the main section in a library, program or package.
  Root:= GetMainSection(FStack.Peek);
  Node:= TValuedSyntaxNode.Create(ntCompilerDirective);
  AssignLexerPositionToNode(Lexer, Node);
  Node.Value:= Directive;
  Root.AddChild(Node);
  //Parse the directive
  if (Directive.StartsWith('(*$')) then begin
    Delete(Directive, 1, 3);
    Directive := StringReplace(Directive,'*)','}',[]);
  end else begin
    Delete(Directive, 1, 2);
  end;
  Part2:= 1;
  while (Part2 <= Length(Directive)) and
    not CharInSet(Directive[Part2],[#9, #10, #13, ' ', '+', '-', '}']) do begin
    Inc(Part2);
  end;
  Node.Attribute[anType] := UpperCase(LeftStr(Directive, Part2-1));
  Delete(Directive, 1, Part2-1);
  Delete(Directive, Length(Directive), 1);
  Directive:= Trim(Directive);
  Node.Attribute[anKind]:= Directive;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.CompoundStatement;
begin
  FStack.PushCompoundSyntaxNode(ntStatements).Attribute[anKind]:= AttributeValues[atBegin];
  try
    inherited;
    SetCurrentCompoundNodesEndPosition;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ConstantDeclaration;
begin
  FStack.Push(ntConstant);
  try
    if FClassPrefix then FStack.Peek.SetAttribute(anClass, AttributeValues[atTrue]);
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ConstantExpression;
var
  ExpressionMethod: TTreeBuilderMethod;
begin
  ExpressionMethod := CallInheritedConstantExpression;
  BuildExpressionTree(ExpressionMethod);
end;

procedure TPasSyntaxTreeBuilder.CallInheritedFormalParameterList;
begin
  inherited FormalParameterList;
end;

procedure TPasSyntaxTreeBuilder.CallInheritedConstantExpression;
begin
  inherited ConstantExpression;
end;

procedure TPasSyntaxTreeBuilder.ConstantName;
begin
  DeclareLocal(Lexer.Token);
  //FStack.AddValuedChild(ntName, Lexer.Token);
  FStack.AddChild(ntName).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ConstantValue;
begin
  FStack.Push(ntValue);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ConstantValueTyped;
begin
  FStack.Push(ntValue);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ConstraintList;
begin
  FStack.Push(ntConstraints);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ClassConstraint;
begin
  FStack.Push(ntClassConstraint);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ConstructorConstraint;
begin
  FStack.Push(ntConstructorConstraint);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.RecordConstant;
begin
  FStack.Push(ntRecordConstant);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.RecordConstraint;
begin
  FStack.Push(ntRecordConstraint);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.RecordAlignValue;
begin
  FStack.Peek.SetAttribute(anAlign, Lexer.Token);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ConstSection;
var
  ConstSect, Temp: TSyntaxNode;
  ConstList, Constant, TypeInfo, Value: TSyntaxNode;
  NamesRemaining: Integer;
begin
  ConstSect := TSyntaxNode.Create(ntConstants);
  try
    FStack.Push(ntConstants).Attribute[anKind]:= Lexer.Token; //resourcestring or const

    FStack.Push(ConstSect);
    try
      inherited;
    finally
      FStack.Pop;
    end;

    for ConstList in ConstSect.ChildNodes do
    begin
      TypeInfo := ConstList.FindNode(ntType);
      Value := ConstList.FindNode(ntValue);
      NamesRemaining := 0;
      for Constant in ConstList.ChildNodes do
        if Constant.Typ = ntName then Inc(NamesRemaining);
      for Constant in ConstList.ChildNodes do
      begin
        if Constant.Typ <> ntName then
          Continue;

        Temp := FStack.Push(ConstList.Typ);
        try
          Temp.AssignPositionFrom(Constant);
          Temp.SetSourceSpans(ConstList.SourceSpans,ConstList.SourceRangeKind);

          FStack.AddChild(Constant.Clone);
          Dec(NamesRemaining);
          if NamesRemaining = 0 then
          begin
            // Transfer the final owner's subtrees instead of briefly retaining
            // two complete copies of potentially huge typed constant tables.
            if Assigned(TypeInfo) then FStack.AddChild(ConstList.ExtractChild(TypeInfo));
            FStack.AddChild(ConstList.ExtractChild(Value));
          end
          else
          begin
            if Assigned(TypeInfo) then FStack.AddChild(TypeInfo.Clone);
            FStack.AddChild(Value.Clone);
          end;
        finally
          FStack.Pop;
        end;
      end;
    end;
    FStack.Pop;
  finally
    ConstSect.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.ContainsClause;
begin
  FStack.Push(ntContains);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

constructor TPasSyntaxTreeBuilder.Create;
begin
  inherited;
  FStack := TNodeStack.Create(Lexer);
  FComments := TObjectList<TCommentNode>.Create(True);
  OnComment := DoOnComment;
end;

function TPasSyntaxTreeBuilder.DequoteString(const S: string): string;
var
  QuoteCount, I: Integer;
begin
  QuoteCount := 0;
  for I := 1 to Length(S) do
    if S[I] = '''' then
      Inc(QuoteCount)
    else
      Break;

  if (QuoteCount = 1) or (QuoteCount mod 2 = 0) then
  begin
    Result := AnsiDequotedStr(S, '''');
    Exit;
  end;

  Result := Copy(S, QuoteCount + 1, Length(S) - QuoteCount * 2);
end;

destructor TPasSyntaxTreeBuilder.Destroy;
begin
  FStack.Free;
  FComments.Free;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.DestructorName;
var
  Temp: TSyntaxNode;
begin
  Temp := FStack.Peek;
  Temp.Attribute[anKind]:= AttributeValues[atDestructor];
  Temp.SelectionSpan:=Lexer.SourceTracker.Current;
  Temp.Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.DirectiveAbstract;
begin
  //anAbstract Attribute can contain either 'sealed' or 'abstract' or `final`
  FStack.Peek.Attribute[anAbstract]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.DirectiveBinding;
var
  Token: string;
begin
  token := Lexer.Token;
  // Method bindings:
  if SameText(Token, 'override') or SameText(token, 'virtual')
    or SameText(Token, 'dynamic') or SameText(Token, 'static')
  then
    FStack.Peek.Attribute[anMethodBinding]:= Token
  // Other directives
  else if SameText(token, 'reintroduce') then
    FStack.Peek.Attribute[anReintroduce]:= AttributeValues[atTrue]
  else if SameText(Token, 'overload') then
    FStack.Peek.Attribute[anOverload]:=  AttributeValues[atTrue]
  else if SameText(Token, 'abstract') or SameText(Token, 'final') then
    FStack.Peek.Attribute[anAbstract]:= Token;

  inherited;
end;

procedure TPasSyntaxTreeBuilder.DirectiveBindingMessage;
begin
  //message is a method binding directive, for correctness we should record this.
  FStack.Peek.Attribute[anMethodBinding]:= 'message';
  FStack.Push(ntMessage);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.DirectiveCalling;
begin
  FStack.Peek.Attribute[anCallingConvention]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.DirectiveDeprecated;
begin
  FStack.Push(ntDeprecated);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.DirectiveExperimental;
begin
  FStack.Push(ntExperimental);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.DirectiveInline;
begin
  //'inline' and 'assembler' are both inline directives.
  FStack.Peek.Attribute[anInline]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.DirectiveVarargs;
begin
  FStack.Push(ntExternal).Attribute[anKind]:= AttributeValues[atVarArgs];
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.DirectiveLibrary;
begin
  FStack.Push(ntLibrary);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.DirectivePlatForm;
begin
  FStack.Push(ntPlatform);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.DirectiveSealed;
begin
  //hack, must go to a better attributeType, however sealed, abstract cannot coexist
  //Perhaps sealed, abstract and final should all share a attribute type called anInheritance
  FStack.Peek.Attribute[anAbstract]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.DispInterfaceForward;
begin
  FStack.Peek.Attribute[anForwarded]:= AttributeValues[atTrue];
  inherited;
end;

procedure TPasSyntaxTreeBuilder.DotOp;
begin
  FStack.AddChild(ntDot);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ElseExpression;
begin
  FStack.Push(ntElse);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.DoubleAddressOp;
begin
  FStack.Push(ntDoubleAddr);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ElseStatement;
begin
  FStack.Push(ntElse);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.EmptyStatement;
begin
  FStack.Push(ntEmptyStatement);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.EnumeratedType;
var
  TypeNode: TSyntaxNode;
begin
  TypeNode := FStack.Push(ntType);
  try
    TypeNode.Attribute[anType]:= AttributeValues[atEnum];
    if ScopedEnums then
      TypeNode.Attribute[anVisibility]:= 'scoped';
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ExceptBlock;
begin
  FStack.Push(ntExcept);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ExceptionBlockElseBranch;
begin
  FStack.Push(ntExceptElse); //#223
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ExceptionHandler;
begin
  FStack.Push(ntExceptionHandler);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ExceptionVariable;
begin
  FStack.Push(ntVariable);
  //FStack.AddValuedChild(ntName, Lexer.Token);
  FStack.AddChild(ntName).Attribute[anName]:= Lexer.Token;
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ExplicitType;  //#220+#181
begin
  FStack.Peek.Attribute[anKind]:= AttributeValues[atType];
  FStack.Peek.SetAttribute(anType, 'strong');
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ExportedHeading;
var PreviousRoutine:string; ScopeDepth:Integer;
begin
  PreviousRoutine:=Lexer.Lexer.CurrentRoutine;
  ScopeDepth:=0;
  if Assigned(FDeclarationScopes) then ScopeDepth:=FDeclarationScopes.Count;
  EnterDeclarationScope(True);
  try
    FStack.PushCompoundSyntaxNode(ntMethod);
    try
      inherited;
      SetCurrentCompoundNodesEndPosition;
    finally
      FStack.Pop;
    end;
  finally
    if Assigned(FDeclarationScopes) and (FDeclarationScopes.Count>ScopeDepth) then LeaveDeclarationScope;
    Lexer.Lexer.CurrentRoutine:=PreviousRoutine;
  end;
end;

procedure TPasSyntaxTreeBuilder.ExportsClause;
begin
  FStack.Push(ntExports);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ExportsElement;
begin
  FStack.Push(ntElement);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ExportsName;
var
  NamesNode: TSyntaxNode;
begin
  NamesNode := TSyntaxNode.Create(ntUnknown);
  try
    FStack.Push(NamesNode);
    try
      inherited;
    finally
      FStack.Pop;
    end;

    FStack.Peek.Attribute[anName]:= NodeListToString(NamesNode);
    FStack.Peek.SelectionSpan:=NamesNode.SelectionSpan;
  finally
    NamesNode.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.ExportsNameId;
begin
  FStack.AddChild(ntUnknown).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.Expression;
var
  ExpressionMethod: TTreeBuilderMethod;
begin
  ExpressionMethod := CallInheritedExpression;
  BuildExpressionTree(ExpressionMethod);
end;

procedure TPasSyntaxTreeBuilder.SetCurrentCompoundNodesEndPosition;
var
  Temp: TCompoundSyntaxNode;
begin
  Temp := TCompoundSyntaxNode(FStack.Peek);
  Temp.EndCol := Lexer.PosXY.X;
  Temp.EndLine := Lexer.PosXY.Y;
end;

procedure TPasSyntaxTreeBuilder.CallInheritedExpression;
begin
  inherited Expression;
end;

procedure TPasSyntaxTreeBuilder.CallInheritedPropertyParameterList;
begin
  inherited PropertyParameterList;
end;

procedure TPasSyntaxTreeBuilder.ExpressionList;
begin
  FStack.Push(ntExpressions);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ExternalDependency;
begin
  FStack.Push(ntDependency);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ExternalDirective;
begin
  FStack.Push(ntExternal).Attribute[anKind]:= AttributeValues[atExternal];
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.FieldList;
var
  Fields, Temp: TSyntaxNode;
  Field, TypeInfo, TypeArgs: TSyntaxNode;
  IsClassVarSection: boolean;
begin
  IsClassVarSection:= FStack.Peek.HasAttribute(anClass);
  Fields := TSyntaxNode.Create(ntFields);
  try
    FStack.Push(Fields);
    try
      inherited;
    finally
      FStack.Pop;
    end;

    TypeInfo := Fields.FindNode(ntType);
    TypeArgs := Fields.FindNode(ntTypeArgs);
    for Field in Fields.ChildNodes do
    begin
      if Field.Typ <> ntName then
        Continue;

      Temp := FStack.Push(ntField);
      if (IsClassVarSection) then Temp.Attribute[anClass]:= AttributeValues[atTrue];
      try
        Temp.AssignPositionFrom(Field);
        Temp.SetSourceSpans(Fields.SourceSpans,Fields.SourceRangeKind);

        FStack.AddChild(Field.Clone);
        TypeInfo := TypeInfo.Clone;
        if Assigned(TypeArgs) then
          TypeInfo.AddChild(TypeArgs.Clone);
        FStack.AddChild(TypeInfo);
      finally
        FStack.Pop;
      end;
    end;
  finally
    Fields.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.FieldName;
begin
  DeclareLocal(Lexer.Token);
  //FStack.AddValuedChild(ntName, Lexer.Token);
  FStack.AddChild(ntname).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.FinalizationSection;
begin
  FStack.PushCompoundSyntaxNode(ntFinalization);
  try
    inherited;
    SetCurrentCompoundNodesEndPosition;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.FinallyBlock;
begin
  FStack.Push(ntFinally);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.FormalParameterList;
var
  TreeBuilderMethod: TTreeBuilderMethod;
begin
  TreeBuilderMethod := CallInheritedFormalParameterList;
  BuildParametersList(TreeBuilderMethod);
end;

procedure TPasSyntaxTreeBuilder.ForStatement;
begin
  FStack.Push(ntFor);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ForStatementDownTo;
begin
  FStack.Push(ntDownTo);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ForStatementFrom;
begin
  FStack.Push(ntFrom);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ForStatementIn;
begin
  FStack.Push(ntIn);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ForStatementTo;
begin
  FStack.Push(ntTo);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ForwardDeclaration;
begin
  if FStack.Peek.ParentNode.Typ = ntImplementation then begin  //#166
    FStack.Peek.Attribute[anForwarded]:= AttributeValues[atTrue];
  end;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.FunctionMethodDeclaration;
begin
  if ExID = ptOperator then FStack.Peek.Attribute[anKind] := 'operator';
  inherited;
end;

procedure TPasSyntaxTreeBuilder.FunctionHeading;
begin
  FStack.Peek.Attribute[anKind]:= AttributeValues[atFunction];
  inherited;
end;

procedure TPasSyntaxTreeBuilder.FunctionMethodName;
begin
  FStack.Peek.SelectionSpan:=Lexer.SourceTracker.Current;
  //FStack.AddValuedChild(ntName, Lexer.Token);
  FStack.AddChild(ntName).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.FunctionProcedureName;   //#221  record method type params explicitly, keep the full name as well.
var
  ChildNode, NameNode, TypeParam: TSyntaxNode;
  FullName, Dot, Comma, LastName: string;
  NameParts: Integer;
begin
  //Temp:= FStack.Peek;
  NameNode:= FStack.Push(ntName);
  try
    inherited;
  finally
    FStack.Pop;
  end;
  //Traverse the name node and reconstruct the full name
  Assert(NameNode.HasChildren);
  Dot:= '';
  NameParts:=0;
  for ChildNode in NameNode.ChildNodes do begin
    case ChildNode.Typ of
      ntName: begin
        Inc(NameParts); LastName:=ChildNode.Attribute[anName];
        FullName:= Fullname + Dot + ChildNode.Attribute[anName];
        Dot:= '.';
      end; {ntName}
      ntTypeParams: begin
        Comma:= '';
        Fullname:= Fullname + '<';
        for TypeParam in ChildNode.ChildNodes do begin
          FullName:= FullName + Comma + TypeParam.FindNode(ntType).Attribute[anName];
          Comma:= ',';
        end; {for}
        Fullname:= Fullname + '>';
      end; {ntTypeParams:}
    end; {case}
  end; {for ChildNode}
  NameNode.Attribute[anName]:= FullName;
  if NameParts=1 then DeclareLocal(LastName,True);
  if Lexer.Lexer.FPCSyntax then Lexer.Lexer.CurrentRoutine:=LastName;
  for ChildNode in NameNode.ChildNodes do
    if ChildNode.Typ=ntName then NameNode.SelectionSpan:=ChildNode.SelectionSpan;
  FStack.Peek.SelectionSpan:=NameNode.SelectionSpan;
end;
procedure TPasSyntaxTreeBuilder.GotoStatement;
begin
  FStack.Push(ntGoto);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.Identifier;
begin
  FStack.AddChild(ntIdentifier).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.TernaryOp;
begin
  FStack.Push(ntTernaryOp);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.IfStatement;
begin
  FStack.Push(ntIf);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ImplementationSection;
begin
  FStack.PushCompoundSyntaxNode(ntImplementation);
  try
    inherited;
    SetCurrentCompoundNodesEndPosition;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ImplementsSpecifier;
begin
  FStack.Push(ntImplements);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.IndexOp;
begin
  FStack.Push(ntIndexed);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.IndexSpecifier;
begin
  FStack.Push(ntIndex);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.InheritedStatement;
begin
  FStack.Push(ntInherited);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.InheritedVariableReference;
begin
  FStack.Push(ntInherited);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.InitializationSection;
begin
  FStack.PushCompoundSyntaxNode(ntInitialization);
  try
    inherited;
    SetCurrentCompoundNodesEndPosition;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.InlineVarDeclaration;
begin
  FStack.Push(ntVariables);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.InlineVarSection;
var
  VarSect, Variables, Expression: TSyntaxNode;
begin
  VarSect := TSyntaxNode.Create(ntUnknown);
  try
    Variables := FStack.Push(ntVariables);

    FStack.Push(VarSect);
    try
      inherited InlineVarSection;
    finally
      FStack.Pop;
    end;
    RearrangeVarSection(VarSect);
    Expression := VarSect.FindNode(ntExpression);
    if Assigned(Expression) then
      Variables.AddChild(ntAssign).AddChild(Expression.Clone);

    FStack.Pop;
  finally
    VarSect.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.InterfaceForward;
begin
  FStack.Peek.Attribute[anForwarded]:= AttributeValues[atTrue];
  inherited InterfaceForward;
end;

procedure TPasSyntaxTreeBuilder.InterfaceGUID;
begin
  FStack.Push(ntGuid);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.InterfaceSection;
begin
  FStack.PushCompoundSyntaxNode(ntInterface);
  try
    inherited;
    SetCurrentCompoundNodesEndPosition;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.InterfaceType;
begin
  EnterDeclarationScope;
  try
    case TokenID of
      ptInterface: FStack.Push(ntType).SetAttribute(anType, AttributeValues[atInterface]);
      ptDispInterface: FStack.Push(ntType).SetAttribute(anType, AttributeValues[atDispInterface]);
    end; {case}
    try
      inherited;
    finally
      FStack.Pop;
    end;
  finally LeaveDeclarationScope; end;
end;

procedure TPasSyntaxTreeBuilder.IsNotOp;
begin
  FStack.AddChild(ntIsNot);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.LabeledStatement;
var
  Node, Name: TSyntaxNode;
begin
  Node:= FStack.Push(ntLabeledStatement);
  Name:= Node.AddChild(ntName);
  Name.Attribute[anName]:= Lexer.Token;
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.LabelDeclarationSection;
begin
  FStack.Push(ntLabel);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;


procedure TPasSyntaxTreeBuilder.LabelId;
begin
  FStack.Push(ntName).Attribute[anName]:= Lexer.Token;
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.LibraryFile;
begin
  //Assert(FStack.Peek.ParentNode = nil);
  FStack.Peek.Typ := ntLibrary;
  AssignLexerPositionToNode(Lexer, FStack.Peek);
  inherited;
  //Stack.pop is done in `Run`
end;

procedure TPasSyntaxTreeBuilder.MainUsedUnitStatement;
var
  NameNode, PathNode, PathLiteralNode, Temp: TSyntaxNode;
begin
  FStack.Push(ntUnit);
  try
    inherited;

    NameNode := FStack.Peek.FindNode(ntUnit);

    if Assigned(NameNode) then
    begin
      Temp := FStack.Peek;
      Temp.Attribute[anName]:= NameNode.Attribute[anName];
      Temp.DeleteChild(NameNode);
    end;

    PathNode := FStack.Peek.FindNode(ntExpression);
    if Assigned(PathNode) then
    begin
      FStack.Peek.ExtractChild(PathNode);
      try
        PathLiteralNode := PathNode.FindNode(ntLiteral);

        if PathLiteralNode is TValuedSyntaxNode then
          FStack.Peek.Attribute[anPath]:= TValuedSyntaxNode(PathLiteralNode).Value;
      finally
        PathNode.Free;
      end;
    end;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.MainUsesClause;
begin
  FStack.PushCompoundSyntaxNode(ntUses);
  try
    inherited;
    SetCurrentCompoundNodesEndPosition;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.MethodKind;
var
  Value: string;
begin
  Value := LowerCase(Lexer.Token);
  DoHandleString(Value);
  FStack.Peek.Attribute[anKind] := Value;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.MultiplicativeOperator;
var Node:TSyntaxNode; Span:TSourceSpan; IsShift:Boolean;
begin
  IsShift:=IsFPCShift; Span:=Lexer.SourceTracker.Current;
  Node:=nil;
  if IsShift then
  begin
    if TokenID=ptLower then Node:=FStack.AddChild(ntShl) else Node:=FStack.AddChild(ntShr);
  end
  else case TokenID of
    ptAnd:
      FStack.AddChild(ntAnd);
    ptDiv:
      FStack.AddChild(ntDiv);
    ptMod:
      FStack.AddChild(ntMod);
    ptShl:
      FStack.AddChild(ntShl);
    ptShr:
      FStack.AddChild(ntShr);
    ptSlash:
      FStack.AddChild(ntFDiv);
    ptStar:
      FStack.AddChild(ntMul);
    else
      FStack.AddChild(ntUnknown);
  end;

  inherited;
  if IsShift and Span.IsValid then
  begin
    Inc(Span.EndOffset); Inc(Span.EndCharacter); Inc(Span.EndSequence);
    Node.SetSourceSpans([Span],srToken); Node.SelectionSpan:=Span;
  end;
end;

procedure TPasSyntaxTreeBuilder.NamedArgument;
begin
  FStack.Push(ntNamedArgument);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.NameSpecifier;
begin
  FStack.Push(ntExternalName);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.NilToken;
var
  Node: TSyntaxNode;
begin
  Node:= FStack.AddValuedChild(ntLiteral, AttributeValues[atNil]);
  Node.Attribute[anType]:= AttributeValues[atNil];
  inherited;
end;

procedure TPasSyntaxTreeBuilder.NotInOp;
begin
  FStack.AddChild(ntNotIn);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.NotOp;
begin
  FStack.AddChild(ntNot);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.Number;
var
  Node: TSyntaxNode;
begin
  Node := FStack.AddValuedChild(ntLiteral, Lexer.Token);
  Node.Attribute[anType]:= AttributeValues[atNumeric];
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ObjectForward;
begin
  FStack.Peek.Attribute[anForwarded]:= AttributeValues[atTrue];
  FStack.Peek.Attribute[anType]:= AttributeValues[atObject];
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ObjectNameOfMethod;
begin
  //FStack.AddValuedChild(ntName, Lexer.Token);
  FStack.AddChild(ntName).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ObjectType;
begin
  EnterDeclarationScope;
  try
    FStack.Push(ntType).Attribute[anType]:= AttributeValues[atObject];
    try
      inherited;
    finally
      MoveMembersToVisibilityNodes(FStack.Pop);
    end;
  finally LeaveDeclarationScope; end;
end;

procedure TPasSyntaxTreeBuilder.ObjectMethodHeading;
begin
  FStack.PushCompoundSyntaxNode(ntMethod);
  try
    case TokenID of
      ptFunction: FStack.Peek.Attribute[anKind]:=AttributeValues[atFunction];
      ptProcedure: FStack.Peek.Attribute[anKind]:=AttributeValues[atProcedure];
    end;
    inherited;
    SetCurrentCompoundNodesEndPosition;
  finally FStack.Pop; end;
end;

procedure TPasSyntaxTreeBuilder.ObjectProperty;
begin
  FStack.Push(ntProperty);
  try inherited;
  finally FStack.Pop; end;
end;

procedure TPasSyntaxTreeBuilder.ProcedureMethodName;
begin
  FStack.Peek.SelectionSpan:=Lexer.SourceTracker.Current;
  FStack.AddChild(ntName).Attribute[anName]:=Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.DoOnComment(Sender: TObject; const Text: string);
var
  Node: TCommentNode;
begin
  case TokenID of
    ptAnsiComment: Node := TCommentNode.Create(ntAnsiComment);
    ptBorComment: Node := TCommentNode.Create(ntBorComment);
    ptSlashesComment: Node := TCommentNode.Create(ntSlashesComment);
  else
    raise EParserException.Create(Lexer.PosXY.Y, Lexer.PosXY.X, Lexer.FileName, 'Invalid comment type');
  end;

  AssignLexerPositionToNode(Lexer, Node);
  Node.Text := Text;

  FComments.Add(Node);
end;

procedure TPasSyntaxTreeBuilder.ParserMessage(Sender: TObject;
  const Typ: TMessageEventType; const Msg: string; X, Y: Integer);
begin
  if Typ = TMessageEventType.meError then
    raise EParserException.Create(Y, X, Lexer.FileName, Msg);
end;

procedure TPasSyntaxTreeBuilder.OutParameter;
begin
  FStack.Push(ntParameters).Attribute[anKind]:= AttributeValues[atOut];
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ParseFile;
begin
  if FFragmentKind = pfNone then
  begin
    // The AST API requires a module in its default mode. Reject a fragment
    // before building and discarding its entire tree through IncludeFile.
    SkipJunk;
    if not (GenID in [ptLibrary, ptPackage, ptProgram, ptUnit]) then
      raise EParserException.Create(Lexer.PosXY.Y, Lexer.PosXY.X,
        Lexer.FileName, 'Expected unit, program, library or package declaration');
    inherited;
    Exit;
  end;
  SkipJunk;
  case FFragmentKind of
    pfInterfaceDeclarations, pfImplementationDeclarations:
      begin
        if TokenID = ptUses then UsesClause;
        while TokenID <> ptNull do
          if FFragmentKind = pfInterfaceDeclarations then InterfaceDeclaration
          else DeclarationSection;
      end;
    pfStatements:
      begin
        Statements;
        if TokenID <> ptNull then
          raise EParserException.Create(Lexer.PosXY.Y, Lexer.PosXY.X,
            Lexer.FileName, 'Unexpected token after statement fragment');
      end;
  end;
end;

procedure TPasSyntaxTreeBuilder.Semicolon;
begin
  // The end of a standalone statement fragment is its enclosing boundary.
  if (FFragmentKind = pfStatements) and (TokenID = ptNull) then Exit;
  if Assigned(FDeclarationScopes) and (FDeclarationScopes.Count>0) and
    FDeclarationScopes.Last.Prototype and (FStack.Count>0) and (FStack.Peek.Typ=ntMethod) then
    LeaveDeclarationScope;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.PackageFile;
begin
  //Assert(FStack.Peek.ParentNode = nil);
  FStack.Peek.Typ := ntPackage;
  AssignLexerPositionToNode(Lexer, FStack.Peek);
  inherited;
  //Stack.pop is done in `Run`
end;

procedure TPasSyntaxTreeBuilder.ParameterFormal;
begin
  FStack.Push(ntParameters);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ParameterName;
begin
  DeclareLocal(Lexer.Token);
  //FStack.AddValuedChild(ntName, Lexer.Token);
  FStack.AddChild(ntname).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.PointerSymbol;
begin
  FStack.AddChild(ntDeref);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.PointerType;
begin
  FStack.Push(ntType).Attribute[anType]:= AttributeValues[atPointer];
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.PositionalArgument;
begin
  FStack.Push(ntPositionalArgument);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ProceduralDirectiveOf;
begin
  //anType is already used for set/enum/subrange/class/record/interface/object.
  //It could be reused for this data, but it's a directive, not a type as such.
  //And it's to close to `object` proper.
  //It should not be a subnode, because only 'of object' is allowed.
  FStack.Peek.Attribute[anKind]:= AttributeValues[atOf_Object];
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ProceduralType;
begin
  //procedure/function is a reserved word, so it cannot be the same as an identifier.
  FStack.Push(ntType).Attribute[anType]:= Lexer.Token;
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ProcedureDeclarationSection;
var PreviousRoutine:string; ScopeDepth:Integer;
begin
  ScopeDepth:=0;
  if Assigned(FDeclarationScopes) then ScopeDepth:=FDeclarationScopes.Count;
  EnterDeclarationScope(False,True);
  try
    PreviousRoutine:=Lexer.Lexer.CurrentRoutine;
    FStack.PushCompoundSyntaxNode(ntMethod);
    try
      inherited;
      SetCurrentCompoundNodesEndPosition;
    finally
      FStack.Pop;
      Lexer.Lexer.CurrentRoutine:=PreviousRoutine;
    end;
  finally
    if Assigned(FDeclarationScopes) and (FDeclarationScopes.Count>ScopeDepth) then LeaveDeclarationScope;
  end;
end;

procedure TPasSyntaxTreeBuilder.RoutineBodyEnd;
begin
  // The final semicolon advances the lexer into the enclosing scope, where
  // conditional directives must no longer see this routine's parameters/locals.
  if Assigned(FDeclarationScopes) and (FDeclarationScopes.Count>0) and
    FDeclarationScopes.Last.Routine then LeaveDeclarationScope;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ProcedureHeading;
begin
  FStack.Peek.Attribute[anKind]:= AttributeValues[atProcedure];
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ProcedureProcedureName;
begin
  //FStack.Peek.Attribute[anName, Lexer.Token);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.ProgramFile;
begin
  if Lexer.Lexer.FPCSyntax then Lexer.Lexer.CurrentRoutine:='$main';
  //Assert(FStack.Peek.ParentNode = nil);
  FStack.Peek.Typ := ntProgram;
  AssignLexerPositionToNode(Lexer, FStack.Peek);
  inherited;
  //Stack.pop is done in `Run`
end;

procedure TPasSyntaxTreeBuilder.PropertyName;
begin
  FStack.Peek.SelectionSpan:=Lexer.SourceTracker.Current;
  FStack.Peek.Attribute[anName]:= Lexer.Token;
  inherited PropertyName;
end;

procedure TPasSyntaxTreeBuilder.PropertyParameterList;
var
  TreeBuilderMethod: TTreeBuilderMethod;
begin
  TreeBuilderMethod := CallInheritedPropertyParameterList;
  BuildParametersList(TreeBuilderMethod);
end;

procedure TPasSyntaxTreeBuilder.RaiseStatement;
begin
  FStack.Push(ntRaise);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.RecordFieldConstant;
begin
  //A field in a record constant should have exactly the same layout
  //as a field in a class.
  //ntField (class)
  //+-- ntName (anName = name)
  //+-- ntType
  //Recordconstant
  //ntField (recordconstant)
  //+-- ntName
  //+-- ntExpression.
  FStack.Push(ntField).AddChild(ntName).Attribute[anName]:= Lexer.Token;
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.RecordType;
var SavedClassPrefix:Boolean;
begin
  EnterDeclarationScope;
  try
    SavedClassPrefix := FClassPrefix;
    FClassPrefix := False;
    try
      inherited RecordType;
      MoveMembersToVisibilityNodes(FStack.Peek);
    finally
      FClassPrefix := SavedClassPrefix;
    end;
  finally LeaveDeclarationScope; end;
end;

procedure TPasSyntaxTreeBuilder.RelativeOperator;
begin
  case TokenID of
    ptAs:
      FStack.AddChild(ntAs);
    ptEqual:
      FStack.AddChild(ntEqual);
    ptGreater:
      FStack.AddChild(ntGreater);
    ptGreaterEqual:
      FStack.AddChild(ntGreaterEqual);
    ptIn:
      FStack.AddChild(ntIn);
    ptIs:
      FStack.AddChild(ntIs);
    ptLower:
      FStack.AddChild(ntLower);
    ptLowerEqual:
      FStack.AddChild(ntLowerEqual);
    ptNotEqual:
      FStack.AddChild(ntNotEqual);
    else
      FStack.AddChild(ntUnknown);
  end;

  inherited;
end;

procedure TPasSyntaxTreeBuilder.RepeatStatement;
begin
  FStack.Push(ntRepeat);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.RequiresClause;
begin
  FStack.Push(ntRequires);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.RequiresIdentifier;
var
  NamesNode: TSyntaxNode;
begin
  NamesNode := TSyntaxNode.Create(ntUnknown);
  try
    FStack.Push(NamesNode);
    try
      inherited;
    finally
      FStack.Pop;
    end;

    FStack.AddChild(ntPackage).Attribute[anName]:= NodeListToString(NamesNode);
  finally
    NamesNode.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.RequiresIdentifierId;
begin
  FStack.AddChild(ntUnknown).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.Resident;
begin
  FStack.Push(ntResident);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ResourceDeclaration;
begin
  FStack.Push(ntResourceString);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ResourceValue;
begin
  FStack.Push(ntValue);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ReturnType;
begin
  FStack.Push(ntReturnType);
  try
    inherited;
  finally
    FStack.Pop
  end;
end;

procedure TPasSyntaxTreeBuilder.RoundClose;
begin
  FStack.AddChild(ntRoundClose);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.RoundOpen;
begin
  FStack.AddChild(ntRoundOpen);
  inherited;
end;

class function TPasSyntaxTreeBuilder.Run(const FileName: string;
  InterfaceOnly: Boolean; IncludeHandler: IIncludeHandler;
  OnHandleString: TStringEvent): TSyntaxNode;
begin
  Result := Run(FileName, InterfaceOnly, IncludeHandler, 0, OnHandleString);
end;

class function TPasSyntaxTreeBuilder.Run(const FileName: string;
  InterfaceOnly: Boolean; IncludeHandler: IIncludeHandler;
  ACompilerVersion: Double; OnHandleString: TStringEvent): TSyntaxNode;
var
  Stream: TStringStream;
  Builder: TPasSyntaxTreeBuilder;
begin
  Stream := TStringStream.Create;
  try
    Stream.LoadFromFile(FileName);
    Builder := TPasSyntaxTreeBuilder.Create;
    Builder.InterfaceOnly := InterfaceOnly;
    Builder.OnHandleString := OnHandleString;
    try
      if ACompilerVersion = 0 then
        Builder.InitDefinesDefinedByCompiler
      else
        Builder.InitDefinesForCompilerVersion(ACompilerVersion);
      Builder.IncludeHandler := IncludeHandler;
      Result := Builder.Run(Stream, FileName);
    finally
      Builder.Free;
    end;
  finally
    Stream.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.InitDefinesForCompilerVersion(AVersion: Double);
begin
  Lexer.Lexer.InitDefinesForCompilerVersion(AVersion);
end;

function TPasSyntaxTreeBuilder.Run(SourceStream: TStream): TSyntaxNode;
begin
  Result := Run(SourceStream, '');
end;

function TPasSyntaxTreeBuilder.Run(SourceStream: TStream; const SourceFileName: string): TSyntaxNode;
var Complete: Boolean; Spans: TSourceSpans;
begin
  if (FFragmentKind <> pfNone) and (ParseMode <> pmFull) then
    raise EArgumentException.Create('Fragment parsing requires full parse mode');
  if FTrackDeclarations then
  begin
    FDeclarationScopes:=TDeclarationScopes.Create(True);
    EnterDeclarationScope; FExternalResolver:=Lexer.Lexer.OnResolveDeclaration;
    Lexer.Lexer.OnResolveDeclaration:=ResolveLocalDeclaration;
  end;
  try
    Complete := False;
    Lexer.SourceTracker.Reset;
    Lexer.StringPool.Reset;
    FClassPrefix := False;
    FComments.Clear;
    Result := TSyntaxNode.Create(ntUnknown);
    try
      FStack.Clear;
      FStack.Push(Result);
      try
        self.OnMessage := ParserMessage;
        inherited Run(SourceFileName, SourceStream);
        if (Result.Typ = ntUnknown) and (FFragmentKind = pfNone) then
          raise ESyntaxTreeException.Create(1, 1, Lexer.FileName,
            'Expected unit, program, library or package declaration', nil);
        Complete := True;
      finally
        FinalizeSourceRanges(Result);
        if not Complete or Lexer.Lexer.UsedExpansion then MarkPartialSourceRanges(Result);
        Lexer.SourceTracker.Finish;
        Spans := Lexer.SourceTracker.Ranges(0);
        if (Length(Spans)>0) and (Spans[0].SourceId=1) then
        begin Spans[0].StartOffset:=0; Spans[0].StartLine:=0; Spans[0].StartCharacter:=0; end;
        if Complete and (ParseMode=pmFull) and not Lexer.Lexer.UsedExpansion then Result.SetSourceSpans(Spans,srExact)
        else Result.SetSourceSpans(Spans,srPartial);
        FStack.Clear;
      end;
    except
      on E: EConditionalExpressionError do
        raise ESyntaxTreeException.Create(Lexer.PosXY.Y, Lexer.PosXY.X,
          Lexer.FileName, E.Message, Result);
      on E: EIncludeError do
        raise ESyntaxTreeException.Create(Lexer.PosXY.Y, Lexer.PosXY.X,
          Lexer.FileName, E.Message, Result);
      on E: EParserException do
        if E.FileName<>'' then
          raise ESyntaxTreeException.Create(E.Line, E.Col, E.FileName, E.Message, Result)
        else
          raise ESyntaxTreeException.Create(E.Line, E.Col, Lexer.FileName, E.Message, Result);
      on E: ESyntaxError do
        raise ESyntaxTreeException.Create(E.PosXY.Y, E.PosXY.X, Lexer.FileName, E.Message, Result);
      else
        FreeAndNil(Result);
        raise;
    end;

    Assert(FStack.Count = 0);
  finally
    Lexer.StringPool.Release;
    Lexer.SourceTracker.Release;
    if FTrackDeclarations then
    begin
      Lexer.Lexer.OnResolveDeclaration:=FExternalResolver;
      FreeAndNil(FDeclarationScopes); FExternalResolver:=nil;
    end;
  end;
end;

function TPasSyntaxTreeBuilder.NodeListToString(NamesNode: TSyntaxNode): string;
var
  NamePartNode: TSyntaxNode;
begin
  Result := '';
  for NamePartNode in NamesNode.ChildNodes do
  begin
    //do not add empty parts (in case non-name and name node are mixed.
    if (Result <> '') then
      Result := Result + '.';
    Result:= Result + NamePartNode.Attribute[anName];
  end;
  DoHandleString(Result);
end;

procedure TPasSyntaxTreeBuilder.SetConstructor;
begin
  FStack.Push(ntSet);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.SetElement;
begin
  FStack.Push(ntElement);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.SimpleStatement;
var
  RawStatement, Temp: TSyntaxNode;
  Node, LHS, RHS: TSyntaxNode;
  NodeList: TList<TSyntaxNode>;
  I, AssignIdx: Integer;
  Position: TTokenPoint;
  FileName: string;
  LineSeq: Integer;
begin
  LineSeq := Lexer.PosXY.LineSeq;
  Position := Lexer.PosXY;
  FileName := Lexer.FileName;

  RawStatement := TSyntaxNode.Create(ntStatement);
  try
    FStack.Push(RawStatement);
    try
      inherited;
    finally
      FStack.Pop;
    end;

    if not RawStatement.HasChildren then
      Exit;

    if RawStatement.FindNode(ntAssign) <> nil then
    begin
      Temp := FStack.Push(ntAssign);
      try
        Temp.LineSeq := LineSeq;
        Temp.Col := Position.X;
        Temp.Line := Position.Y;
        Temp.FileName := FileName;

        NodeList := TList<TSyntaxNode>.Create;
        try
          AssignIdx := -1;
          for I := 0 to Length(RawStatement.ChildNodes) - 1 do
          begin
            if RawStatement.ChildNodes[I].Typ = ntAssign then
            begin
              AssignIdx := I;
              Break;
            end;
            NodeList.Add(RawStatement.ChildNodes[I]);
          end;

          if NodeList.Count = 0 then
            raise EParserException.Create(Position.Y, Position.X, Lexer.FileName, 'Illegal expression');

          LHS := FStack.AddChild(ntLHS);
          LHS.AssignPositionFrom(NodeList[0]);

          TExpressionTools.RawNodeListToTree(RawStatement, NodeList, LHS);

          NodeList.Clear;

          for I := AssignIdx + 1 to Length(RawStatement.ChildNodes) - 1 do
            NodeList.Add(RawStatement.ChildNodes[I]);

          if NodeList.Count = 0 then
            raise EParserException.Create(Position.Y, Position.X, Lexer.FileName, 'Illegal expression');

          RHS := FStack.AddChild(ntRHS);
          RHS.AssignPositionFrom(NodeList[0]);

          TExpressionTools.RawNodeListToTree(RawStatement, NodeList, RHS);
        finally
          NodeList.Free;
        end;
      finally
        FStack.Pop;
      end;
    end else
    begin
      Temp := FStack.Push(ntCall);
      try
        Temp.Col := Position.X;
        Temp.Line := Position.Y;

        NodeList := TList<TSyntaxNode>.Create;
        try
          for Node in RawStatement.ChildNodes do
            NodeList.Add(Node);
          TExpressionTools.RawNodeListToTree(RawStatement, NodeList, FStack.Peek);
        finally
          NodeList.Free;
        end;
      finally
        FStack.Pop;
      end;
    end;
  finally
    RawStatement.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.SimpleType;
begin
  FStack.Push(ntType).Attribute[anName]:= Lexer.Token;
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.StatementList;
begin
  FStack.PushCompoundSyntaxNode(ntStatements);
  try
    inherited;
    SetCurrentCompoundNodesEndPosition;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.StorageDefault;
begin
  FStack.Push(ntDefault);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.StringConst;
var
  StrConst: TSyntaxNode;
  Literal, Node: TSyntaxNode;
  Str: string;
begin
  StrConst := TSyntaxNode.Create(ntUnknown);
  try
    FStack.Push(StrConst);
    try
      inherited;
    finally
      FStack.Pop;
    end;

    Str := '';
    for Literal in StrConst.ChildNodes do
      Str := Str + TValuedSyntaxNode(Literal).Value;
  finally
    StrConst.Free;
  end;

  DoHandleString(Str);
  Node := FStack.AddValuedChild(ntLiteral, Str);
  Node.Attribute[anType]:= AttributeValues[atString];
end;

procedure TPasSyntaxTreeBuilder.StringConstSimple;
begin
  //TODO support ptAsciiChar
  FStack.AddValuedChild(ntLiteral, DequoteString(Lexer.Token));
  inherited;
end;

procedure TPasSyntaxTreeBuilder.StringStatement;
begin
  FStack.AddChild(ntType).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.StructuredType;
begin
  FStack.Push(ntType).Attribute[anType]:= Lexer.Token;
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.SubrangeType;
begin
  FStack.Push(ntType).Attribute[anType]:= AttributeValues[atSubRange];
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.TagField;
var
  TagNode: TSyntaxNode;
  TypeNode: TSyntaxNode;
begin
  TagNode:= FStack.Push(ntCaseSelector);
  TagNode.Attribute[anKind]:= Lexer.Token;
  try
    inherited;
    TypeNode:= FStack.Peek.FindNode(ntIdentifier);
    if (Assigned(TypeNode)) then begin
      //move the name to the correct pos.
      TagNode.Attribute[anName]:= TagNode.Attribute[anKind];
      //Fill in the type of te node
      TagNode.Attribute[anKind]:= TypeNode.Attribute[anKind];
      TagNode.DeleteChild(TypeNode);
    end;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.TagFieldTypeName;
begin
  FStack.Push(ntIdentifier).Attribute[anKind]:= Lexer.Token;
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ThenExpression;
begin
  FStack.Push(ntThen);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.ThenStatement;
begin
  FStack.Push(ntThen);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.TryStatement;
begin
  FStack.Push(ntTry);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.TypeArgs;
begin
  FStack.Push(ntTypeArgs);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.TypeDeclaration;
begin
  FStack.PushCompoundSyntaxNode(ntTypeDecl);
  try
    if IsFPCPrefix('generic',ptIdentifier) then
    begin NextToken; FStack.Peek.SelectionSpan:=Lexer.SourceTracker.Current; end;
    FStack.Peek.Attribute[anName]:=Lexer.Token;
    DeclareLocal(Lexer.Token);
    inherited;
    SetCurrentCompoundNodesEndPosition;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.TypeId;
var
  TypeNode, InnerTypeNode, SubNode: TSyntaxNode;
  TypeName, InnerTypeName: string;
  i: integer;
begin
  TypeNode := FStack.Push(ntType);
  try
    if IsFPCPrefix('specialize',ptIdentifier) then
    begin NextToken; TypeNode.SelectionSpan:=Lexer.SourceTracker.Current; end;
    inherited;

    InnerTypeName := '';
    InnerTypeNode := TypeNode.FindNode(ntType);
    if Assigned(InnerTypeNode) then
    begin
      InnerTypeName := InnerTypeNode.GetAttribute(anName);
      for SubNode in InnerTypeNode.ChildNodes do
        TypeNode.AddChild(SubNode.Clone);

      TypeNode.DeleteChild(InnerTypeNode);
    end;

    TypeName := '';
    for i := Length(TypeNode.ChildNodes) - 1 downto 0 do
    begin
      SubNode := TypeNode.ChildNodes[i];
      if SubNode.Typ = ntType then
      begin
        if TypeName <> '' then
          TypeName := '.' + TypeName;

        TypeName := SubNode.GetAttribute(anName) + TypeName;
        TypeNode.DeleteChild(SubNode);
      end;
    end;

    if TypeName <> '' then
      TypeName := '.' + TypeName;
    TypeName := InnerTypeName + TypeName;

    DoHandleString(TypeName);
    TypeNode.Attribute[anName]:= TypeName;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.TypeParamDecl;
var
  OriginTypeParamNode, NewTypeParamNode, Constraints, TypeNode: TSyntaxNode;
  TypeNodeCount: integer;
  TypeNodesToDelete: TList<TSyntaxNode>;
begin
  OriginTypeParamNode := FStack.Push(ntTypeParam);
  try
    inherited;
  finally
    FStack.Pop;
  end;

  Constraints := OriginTypeParamNode.FindNode(ntConstraints);
  TypeNodeCount := 0;
  TypeNodesToDelete := TList<TSyntaxNode>.Create;
  try
    for TypeNode in OriginTypeParamNode.ChildNodes do
    begin
      if TypeNode.Typ = ntType then
      begin
        inc(TypeNodeCount);
        if TypeNodeCount > 1 then
        begin
          NewTypeParamNode := FStack.Push(ntTypeParam);
          try
            NewTypeParamNode.AddChild(TypeNode.Clone);
            if Assigned(Constraints) then
              NewTypeParamNode.AddChild(Constraints.Clone);
            TypeNodesToDelete.Add(TypeNode);
          finally
            FStack.Pop;
          end;
        end;
      end;
    end;

    for TypeNode in TypeNodesToDelete do
      OriginTypeParamNode.DeleteChild(TypeNode);
  finally
    TypeNodesToDelete.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.TypeParams;
begin
  FStack.Push(ntTypeParams);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.TypeSection;
begin
  FStack.Push(ntTypeSection);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.TypeSimple;
begin
  FStack.Push(ntType).Attribute[anName]:= Lexer.Token;
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.UnaryMinus;
begin
  FStack.AddChild(ntUnaryMinus);
  inherited;
end;

procedure TPasSyntaxTreeBuilder.UnitFile;
begin
  //Assert(FStack.Peek.ParentNode = nil);
  FStack.Peek.Typ := ntUnit;
  AssignLexerPositionToNode(Lexer, FStack.Peek);
  inherited;
  //Stack.pop is done in `Run`
end;

procedure TPasSyntaxTreeBuilder.UnitId;
begin
  FStack.AddChild(ntUnknown).Attribute[anName]:= Lexer.Token;
  inherited;
end;

procedure TPasSyntaxTreeBuilder.UnitName;
var
  NamesNode: TSyntaxNode;
  Spans: TSourceSpans;
begin
  NamesNode := TSyntaxNode.Create(ntUnknown);
  try
    FStack.Push(NamesNode);
    try
      inherited;
    finally
      FStack.Pop;
    end;

    FStack.Peek.Attribute[anName]:= NodeListToString(NamesNode);
    Spans:=NamesNode.SourceSpans;
    if Length(Spans)=1 then FStack.Peek.SelectionSpan:=Spans[0]
    else FStack.Peek.SelectionSpan:=NamesNode.SelectionSpan;
  finally
    NamesNode.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.UsedUnitName;
var
  NamesNode, UnitNode: TSyntaxNode;
  Position: TTokenPoint;
  FileName: string;
  LineSeq: Integer;
begin
  LineSeq := Lexer.PosXY.LineSeq;
  Position := Lexer.PosXY;
  FileName := Lexer.FileName;

  NamesNode:= TSyntaxNode.Create(ntUnit);
  try
    FStack.Push(NamesNode);
    try
      inherited;
    finally
      FStack.Pop;
    end;

    UnitNode := FStack.AddChild(ntUnit);
    UnitNode.Attribute[anName]:= NodeListToString(NamesNode);
    UnitNode.Col  := Position.X;
    UnitNode.Line := Position.Y;
    UnitNode.FileName := FileName;
    UnitNode.LineSeq := LineSeq;
    UnitNode.SetSourceSpans(NamesNode.SourceSpans,NamesNode.SourceRangeKind);
    UnitNode.SelectionSpan:=NamesNode.SelectionSpan;
  finally
    NamesNode.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.UsesClause;
begin
  FStack.PushCompoundSyntaxNode(ntUses);
  try
    inherited;
    SetCurrentCompoundNodesEndPosition;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.VarAbsolute;
begin
  FStack.Push(ntAbsolute);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.VarDeclaration;
begin
  FStack.Push(ntVariables);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.RecordVariantSection;
begin
  FStack.Push(ntVariantSection);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.RecordVariantTag;
var
  Temp, NameNode, TypeNode: TSyntaxNode;
begin
  Temp:= FStack.Push(ntVariantTag);
  try
    Lexer.Lexer.InitAhead;
    if Lexer.Lexer.AheadTokenID=ptColon then
      Temp.SelectionSpan:=Lexer.SourceTracker.Current;
    inherited;
    NameNode:=Temp.FindNode(ntIdentifier);
    TypeNode:=Temp.FindNode(ntType);
    if Assigned(NameNode) then
    begin
      Temp.Attribute[anName]:=NameNode.Attribute[anName];
      Temp.DeleteChild(NameNode);
    end;
    if Assigned(TypeNode) then
    begin
      if TypeNode.HasAttribute(anName) then
      begin
        Temp.Attribute[anType]:=TypeNode.Attribute[anName];
        Temp.DeleteChild(TypeNode);
      end
      else
        // Anonymous ordinal definitions carry real syntax, not a type name.
        Temp.Attribute[anType]:=TypeNode.Attribute[anType];
    end;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.VarName;
begin
  DeclareLocal(Lexer.Token);
  //FStack.AddValuedChild(ntName, Lexer.Token);
  FStack.AddChild(ntName).Attribute[anName]:= Lexer.Token; //#222
  inherited;
end;

procedure TPasSyntaxTreeBuilder.VarParameter;
begin
  FStack.Push(ntParameters).Attribute[anKind]:= AttributeValues[atVar];
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.VarSection;
var
  VarSect: TSyntaxNode;
begin
  VarSect := TSyntaxNode.Create(ntUnknown);
  try
    FStack.Push(ntVariables);

    FStack.Push(VarSect);
    try
      inherited VarSection;
    finally
      FStack.Pop;
    end;

    RearrangeVarSection(VarSect);
    FStack.Pop;
  finally
    VarSect.Free;
  end;
end;

procedure TPasSyntaxTreeBuilder.RearrangeVarSection(const VarSect: TSyntaxNode);
var
  Temp: TSyntaxNode;
  VarList, Variable, TypeInfo, ValueInfo: TSyntaxNode;
begin
  for VarList in VarSect.ChildNodes do
  begin
    TypeInfo := VarList.FindNode(ntType);
    ValueInfo := VarList.FindNode(ntValue);
    for Variable in VarList.ChildNodes do
    begin
      if Variable.Typ <> ntName then
        Continue;
      Temp := FStack.Push(ntVariable);
      try
        Temp.AssignPositionFrom(Variable);
        Temp.SetSourceSpans(VarList.SourceSpans,VarList.SourceRangeKind);
        FStack.AddChild(Variable.Clone);
        if Assigned(TypeInfo) then
          FStack.AddChild(TypeInfo.Clone);
        if Assigned(ValueInfo) then
          FStack.AddChild(ValueInfo.Clone)
        else
        begin
          Temp := VarList.FindNode(ntAbsolute);
          if Assigned(Temp) then
            FStack.AddChild(Temp.Clone);
        end;
      finally
        FStack.Pop;
      end;
    end;
  end;
end;

procedure TPasSyntaxTreeBuilder.VisibilityStrictPrivate;
var
  Temp: TSyntaxNode;
begin
  Temp := FStack.Push(ntStrictPrivate);
  try
    Temp.Attribute[anVisibility]:= AttributeValues[atTrue];
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.VisibilityPrivate;
var
  Temp: TSyntaxNode;
begin
  Temp := FStack.Push(ntPrivate);
  try
    Temp.Attribute[anVisibility]:= AttributeValues[atTrue];
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.VisibilityStrictProtected;
var
  Temp: TSyntaxNode;
begin
  Temp := FStack.Push(ntStrictProtected);
  try
    Temp.Attribute[anVisibility]:= AttributeValues[atTrue];
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.VisibilityProtected;
var
  Temp: TSyntaxNode;
begin
  Temp := FStack.Push(ntProtected);
  try
    Temp.Attribute[anVisibility]:= AttributeValues[atTrue];
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.VisibilityPublic;
var
  Temp: TSyntaxNode;
begin
  Temp := FStack.Push(ntPublic);
  try
    Temp.Attribute[anVisibility]:= AttributeValues[atTrue];
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.VisibilityPublished;
var
  Temp: TSyntaxNode;
begin
  Temp := FStack.Push(ntPublished);
  try
    Temp.Attribute[anVisibility]:= AttributeValues[atTrue];
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.VisibilityAutomated;
var
  Temp: TSyntaxNode;
begin
  Temp := FStack.Push(ntAutomated);
  try
    Temp.Attribute[anVisibility]:= AttributeValues[atTrue];
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.WhileStatement;
begin
  FStack.Push(ntWhile);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.WithExpressionList;
begin
  FStack.Push(ntExpressions);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

procedure TPasSyntaxTreeBuilder.WithStatement;
begin
  FStack.Push(ntWith);
  try
    inherited;
  finally
    FStack.Pop;
  end;
end;

{ ESyntaxTreeException }

constructor ESyntaxTreeException.Create(Line, Col: Integer; const FileName, Msg: string;
  SyntaxTree: TSyntaxNode);
begin
  inherited Create(Line, Col, FileName, Msg);
  FSyntaxTree := SyntaxTree;
end;

destructor ESyntaxTreeException.Destroy;
begin
  FSyntaxTree.Free;
  inherited;
end;

initialization
  InitAttributeValues;
end.

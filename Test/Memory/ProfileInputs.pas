unit ProfileInputs;
interface
uses SysUtils, Classes, System.JSON, DelphiAST.Context, SimpleParser.Lexer.Types;

function LoadProfileContext(const FileName: string): TPasParserContext;

type
  TProfileIncludes = class(TInterfacedObject, IIncludeHandler)
  private
    FContext: TPasParserContext;
  public
    constructor Create(Context: TPasParserContext);
    function GetIncludeFileContent(const ParentFileName, IncludeName: string;
      out Content, FileName: string): Boolean;
  end;

implementation
uses System.IOUtils, DelphiAST.Source;

function LoadProfileContext(const FileName: string): TPasParserContext;
var Parsed: TJSONValue; Obj: TJSONObject;
  function Strings(const Name: string): TArray<string>;
  var Items: TJSONArray; I: Integer;
  begin
    Items:=Obj.GetValue<TJSONArray>(Name); SetLength(Result,Items.Count);
    for I:=0 to Items.Count-1 do Result[I]:=Items.Items[I].Value;
  end;
begin
  Parsed:=TJSONObject.ParseJSONValue(TFile.ReadAllText(FileName,TEncoding.UTF8));
  try
    if not (Parsed is TJSONObject) then raise Exception.Create('Invalid compiler context');
    Obj:=TJSONObject(Parsed);
    if Obj.GetValue<Integer>('schemaVersion')<>1 then raise Exception.Create('Unsupported compiler context');
    Result:=TPasParserContext.Create(Obj.GetValue<Double>('compilerVersion'),Obj.GetValue<Double>('rtlVersion'),
      Strings('defines'),Strings('includePaths'),Strings('searchPaths')+Strings('browsingPaths'));
  finally Parsed.Free; end;
end;

constructor TProfileIncludes.Create(Context: TPasParserContext);
begin inherited Create; FContext:=Context; end;

function TProfileIncludes.GetIncludeFileContent(const ParentFileName, IncludeName: string;
  out Content, FileName: string): Boolean;
var Directory, Candidate, Name: string; Directories: TArray<string>;
begin
  Result:=False; FileName:=''; Content:='';
  Name:=IncludeName.Replace('*',TPath.GetFileNameWithoutExtension(ParentFileName));
  Directories:=[ExtractFilePath(ParentFileName)];
  if FContext<>nil then Directories:=Directories+FContext.IncludePaths+FContext.SearchPaths;
  for Directory in Directories do
  begin
    Candidate:=ExpandFileName(TPath.Combine(Directory,Name));
    if not TFile.Exists(Candidate) then Continue;
    Content:=ReadSourceFile(Candidate); FileName:=Candidate; Exit(True);
  end;
end;
end.

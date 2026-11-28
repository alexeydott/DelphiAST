unit ContextUnit;
{$I Target.inc}
interface
{$IF CompilerVersion = 37}
{$IF RTLVersion = 36}
{$IFDEF PROJECT_CONTEXT}
{$IFDEF INCLUDED_CONTEXT}
type TContextSelected = class end;
{$ENDIF}
{$ENDIF}
{$IFEND}
{$IFEND}
implementation
end.

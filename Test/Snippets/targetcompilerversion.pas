unit TargetCompilerVersion;

interface

{$IF CompilerVersion >= 37.0}
const FutureSelected = 1;
{$ELSE}
const HostSelected = 1;
{$ENDIF}

implementation

end.

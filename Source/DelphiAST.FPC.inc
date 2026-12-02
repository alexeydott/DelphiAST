{ Kept in an FPC-only include: Delphi 11 evaluates the unknown version
  identifier even inside a skipped nested conditional in a Pascal unit. }
{$IF FPC_FULLVERSION < 30301}
{$DEFINE AST_CONSTREF_COMPARER}
{$ENDIF}

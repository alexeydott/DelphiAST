# Physical source ranges

Every parsed node can expose `SourceSpans`, `SourceRangeKind` and
`SelectionSpan`. These are independent of the legacy `Line`, `Col`, `LineSeq`
and compound-node end fields. No base-class end fields shadow existing fields.

## Coordinates and identity

`TSourceSpan` contains a `FileName`, `SourceId`, half-open `StartOffset` and
`EndOffset`, and zero-based `StartLine`/`StartCharacter` and
`EndLine`/`EndCharacter`. Offsets and characters count **UTF-16 code units** in
decoded source text, excluding a byte-order mark. They are not byte offsets or
Unicode scalar counts. CRLF, LF, CR and the absence of a final newline are
preserved. Synthetic newlines added internally around includes are excluded.

`FileName` identifies the source snapshot supplied by the caller. An empty name
represents an in-memory source. `SourceId` distinguishes include occurrences
within one parsed tree, including repeated inclusion of the same filename.
`StartSequence` and `EndSequence` preserve parse order across physical source
transitions. These IDs and sequence values are local to the tree, not persistent
filesystem identities or editor coordinates.

A node crossing an include boundary has an ordered array of physical segments.
Returning to the parent source creates a new segment; offsets from separate
files are never combined into one fictitious range. Include-directive text
belongs to its parent-source segment. Empty includes may contribute zero-width
segments. Lookahead alone cannot extend the preceding declaration into an include.

## Extents and selection

Ranges cover the syntax contributed to the node, including internal trivia and
terminating declaration semicolons. Declaration nodes within a `type`, `const`
or `var` section do not include the section keyword. Declarators sharing one
declaration, such as `A, B: Integer;`, share its full range and retain distinct
name selections. A complete root covers the provided source through EOF;
interface/dependency-only parsing exposes a partial root.

`SelectionSpan` identifies the declaration name where available. Structural
nodes can instead retain their initiating token. Check `IsValid` before using
it. Full extents and name selections serve different purposes.

`SourceRangeKind` describes the available extent:

| Kind | Meaning |
| --- | --- |
| `srUnknown` | No trustworthy source extent; the segment array is empty. |
| `srToken` | A token's physical extent. |
| `srExact` | A grammar production's extent, including preserved shared declaration extents. |
| `srDerived` | A structural extent assembled from contributed child/token ranges. |
| `srPartial` | A parsed prefix or an error-tree extent; it does not assert a complete production. |

Ranges use consumed tokens rather than the lexer's next-token cursor. Synthetic
expression and visibility nodes derive ranges from their contributions.
Manually created nodes and legacy caches may have unknown ranges; no positions
are fabricated for them. `SourceSpans` returns a copy of the array.

For a single physical segment, extract its text from the matching decoded
snapshot. Delphi strings already use UTF-16. FPC parser strings use UTF-8:

```pascal
{$IFDEF FPC}
Decoded := UTF8Decode(SourceText);
{$ELSE}
Decoded := SourceText;
{$ENDIF}
Snippet := Copy(Decoded, Span.StartOffset + 1, Span.EndOffset - Span.StartOffset);
```

Include handlers must preserve the source text they identify, including line
endings. `DelphiAST.Source.ReadSourceFile` and `ReadSourceText` preserve decoded
text, detect BOM encodings, accept valid UTF-8 without a BOM and retain a default
encoding fallback. The project indexer uses these readers. A handler that
rewrites text produces ranges for that rewritten snapshot, not the original file.

## Cloning and serialization

`Clone` and `AssignPositionFrom` preserve source segments, range kind and
selection independently of the original node or parser lifetime.

Binary format **1.0.2** writes filenames and all source-range metadata. The reader
also accepts **1.0.1**, retaining its legacy coordinates and leaving new ranges
unknown. Format **1.0.0** remains rejected because its node ordinals are ambiguous.
Malformed ranges, invalid numeric encodings and truncated metadata are rejected;
an unsuccessful read leaves the caller's root unchanged.

XML output remains compatible by default. Opt in to range/selection elements:

```pascal
XML := TSyntaxTreeWriter.ToXML(Root, True, True, True);
```

Source ranges describe syntax, not identifier binding, visibility or overload
resolution. Consumers retain responsibility for matching snapshot/configuration
identity and for mapping physical filenames to client URIs.

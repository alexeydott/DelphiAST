# Optional AST scope and import graph

`DelphiAST.Scopes.TScopeGraph` builds a portable snapshot directly from syntax
nodes. It has no XML, COM, IDE, global configuration or AST ownership dependency.
Creating a graph is optional; ordinary parser calls do not build one.

```pascal
Graph := TScopeGraph.Create(Root, ConfigurationFingerprint);
try
  Declarations := Graph.Declarations;
  Scopes := Graph.Scopes;
  Imports := Graph.Imports;
  MatchingScopes := Graph.ScopeIdsAt(FileName, Line, Character);
finally
  Graph.Free;
end;
```

The caller supplies an opaque configuration key from its selected parsing job.
The graph describes only the AST's active conditional branches. It neither reads
project files nor substitutes compiler settings. `Complete` follows the root's
source-range completeness; partial and legacy ASTs must not be assumed complete.

## Identity, ownership and coordinates

Declaration and scope IDs are sequential and local to one graph/configuration.
Overloads, forward declarations, implementations and repeated include occurrences
retain separate identities, including declarations on the same physical line.
These IDs are not persistent compiler symbol IDs.

The snapshot copies managed strings, arrays and physical spans. It remains valid
after the AST and parser are freed. Array getters return independent arrays,
including nested ranges and ancestor-name lists. Build a new graph after source
or configuration changes. Cloned and binary-restored ASTs can produce the same
graph structure; the AST binary format is unchanged by this optional layer.

Positions are zero-based UTF-16 and ranges are half-open. `ScopeIdsAt` returns
all containing scopes; it does not silently select one include occurrence.
Pass an optional `SourceId` to restrict physical occurrences. `OwnerFile` is the
root source snapshot, distinct from physical include filenames. See
[SOURCE-RANGES.md](SOURCE-RANGES.md).

## Represented relationships

- Unit, interface/implementation section, named type, routine and block scopes
  have explicit parent IDs. Named type/routine declarations link to their member
  scopes. Qualified implementation routines retain their syntactic owner-type name.
- Declarations preserve qualified names, kinds, sections, explicit member
  visibility, name selections and full physical segments. Parameters, generic
  parameters, fields, locals and nested routines belong to their lexical scope.
- Imports retain unit names, explicit `in` paths when present, section, source
  spans and original uses order. Implementation imports remain distinguishable
  from interface imports.
- Value/return/alias type names and available ancestor/interface names are
  syntactic edges. Consumers can find candidate type/member targets without
  asserting compiler binding.

## Semantic boundary

This graph supplies candidates and explanations. It does not implement overload
selection, generic specialization, inference through arbitrary expressions,
helpers, `with`, access checks for every Delphi construct, implicit declarations,
complete reference binding or semantic rename. Nested type-name lookup and
namespace/unit aliases can require compiler context beyond the available edges.
Native DelphiLSP remains the semantic authority when integrated by a consumer.

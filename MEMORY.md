# Memory ownership and profiling

DelphiAST reuses short token/name strings in an exact, case-sensitive pool owned
by one parser wrapper. Each `Run` starts a fresh pool and releases its dictionary
on success or failure. There is no process-wide string cache, string-ID storage,
global pool lifetime or cross-job mutable dictionary. Each concurrent job uses
its own builder; a caller-owned immutable target context may be shared read-only.

Completed source-marker entries are removed while parsing rather than accumulating
until the end of a large input. Temporary section lookup suspends and restores its
original marker. Typed constant type/value subtrees transfer to their final owner
instead of briefly retaining a deep copy; the returned AST remains complete.
Large include expansions and a caller retaining large trees can still dominate
the peak. Scope graph traversal uses a heap work stack for deep expression chains.

## Pool policy and ownership

`Builder.Lexer.StringPoolBudget` defaults to **262144** accounting bytes. Set it
to `0` to disable string reuse. Admission is also capped at 4096 entries and 128
native string characters per value. Previously admitted strings remain reusable
when admission is full. Budgets cannot be negative.

The budget uses payload/header/dictionary estimates per entry; it is not a hard
allocator or process-memory limit. Delphi strings use UTF-16 and FPC strings use
UTF-8. The pool compares exact values without case folding or normalization and
runs after the existing name/string callback.

Returned strings retain ordinary managed ownership. ASTs, clones and serialized
values stay valid after the pool, parser or another job is freed. Mutating a
managed string detaches its storage normally. No AST node retains a pool pointer
or needs a live string table to resolve its attributes.

`StringPoolStatistics` reports hits, misses, bypasses, live entries, estimated
live bytes and peak estimated bytes for the last run. Live entries/bytes return
to zero at the end of `Run`; counters and the peak remain readable until the next
run or budget change. These counters describe admission, not measured heap size.

## Temporary parsing memory

Source ranges are merged directly from the already ordered consumed-token stream.
The tracker avoids full-token copies and sorting when only physical segments are
needed. General synthetic-node range merging retains its ordering behavior.

Delphi source offsets already use UTF-16, so source documents do not allocate
identity offset maps. FPC retains its UTF-8-to-UTF-16 map. Line indexes grow with
the actual line count instead of preallocating one entry per source character.
Consumed-token buffers, source-document maps and node-marker capacity are
released after the tree's ranges have been finalized, including failure paths.
The builder still owns its current lexer buffer, comments and other public
parser state until it is reused or freed. The comment list is cleared at the
start of a new run; copy comments that must survive that boundary.

Private node source-span arrays can share immutable storage during positional
assignment/cloning. Public getters and setters still copy at the ownership
boundary, so replacing a clone's ranges or modifying a returned array cannot
alter another tree. AST strings, node kinds, coordinates and binary format 1.0.2
remain unchanged by these storage choices.

## Reproducible profiling

The Windows command-line profiler uses a generated anonymous corpus by default:

```powershell
powershell -ExecutionPolicy Bypass -File Test/Memory/Run-Profile.ps1 `
  -Workers 4 -Declarations 1200 -RetainedTrees 2
```

Select the actual IDE using `-DelphiRoot`, choose `-Platform Win32` or `Win64`,
and compare `-StringPoolBudget 0` with the default. `-Identifiers unique` supplies
a high-cardinality corpus. Use a fresh process for each comparison and repeat
runs; elapsed time and sampled peaks vary with scheduling and allocator behavior.

`profile.json` separates:

- allocator-reported live heap after parsing while builders remain alive;
- heap after builders are freed, retained-tree disposal cost and residual live
  allocations after those trees are disposed;
- sampled parsing-phase heap peak, including concurrent workers;
- absolute process private bytes, clone heap cost and parsing time;
- attribute/value-string references, distinct storage payload and unique values;
- pool admission counters and binary round-trip fingerprints of retained trees.

Heap allocation totals come from `GetMemoryManagerState` for the Windows Delphi
runtime memory manager. Sampling defaults to 50 ms (`-SampleIntervalMilliseconds`) and is not an exact
high-water allocator hook. Heap inspection locks allocator state and can perturb
concurrent parsing; the report also records the OS process peak commit after
parsing. Timing includes profiling overhead. Private bytes include allocator reservations and other process
memory; they need not fall when live AST allocations are freed. String payload
statistics exclude headers, dictionary capacity and non-attribute metadata.
Clone/serialization/statistics phases are outside the sampled parsing phase.
Retained-tree cost is measured by disposing the retained roots; the residual heap
can include runtime/allocator state and other allocations, so it is reported
separately. Baseline-relative deltas are signed.
This profiles the DelphiAST executable; a native DelphiLSP process has a separate
compiler model and memory budget.

The profiler can read an explicit UTF-8 source manifest with one absolute path per
line using `-SourceList`, together with `-IndexContext` produced for the selected
IDE/project. It does not guess defines or source/include paths; the context is reapplied
before every manifest file so file-local defines cannot contaminate later units. Manifest mode
assigns files deterministically to workers and retains at most `-RetainedTrees`
ASTs per worker; `0` selects streaming disposal. Parse failures are reported and
released while other files continue. Per-worker source progress is written for
manifest runs. Contexts, source manifests, progress and reports may contain source
paths/diagnostics: keep them in private ignored artifacts or outside version control.
The default output directory is under `%LOCALAPPDATA%/DelphiAST/memory-profile`.

Run the anonymous profiler checks after building:

```powershell
python Test/Memory/test-profile.py --exe '<output>/MemoryProfile.exe'
```

The shared Delphi/FPC suite covers pool limits and managed ownership, surviving
ASTs/clones, binary equivalence, error cleanup and concurrent independent jobs.

### Comparer ownership in repeated runs

Source-span merging and project unit/include sorting retain their comparers in
local interface variables. Short or empty list sorts may return without retaining
a temporary comparer passed as a const interface argument. Explicit local
ownership releases that object on every exit and prevents accumulation during
repeated parsing. Comparers are per call; no global cache is introduced.

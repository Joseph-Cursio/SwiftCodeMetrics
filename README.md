# SwiftCodeMetrics

Swift-specific complexity metrics computed from syntax alone, with no build, type checker or index store. Meant to be shared by SwiftStats and SwiftProjectLint, so that both tools report the same numbers. SwiftStats uses it today. SwiftProjectLint doesn't yet, though it is planned.

For every function in a file or declaration, it gives:

- **Cognitive complexity (C)**: SonarSource's specification (v1.7), extended with explicit rules for Swift constructs such as `guard`, condition lists, `if case`, `try`/`await`, result builders and `#if`.
- **Decision count (D)**: McCabe-style branch points, including `&&`, `||`, `??` and ternaries; `mccabe = D + 1`.
- **SwiftLint-compatible count (SL)**: identical to SwiftLint 0.65.1's `cyclomatic_complexity`. The test suite checks this against SwiftLint itself on about 16,500 functions.

Every score has an itemised breakdown that sums to it, with the line and column of each contributing construct.

Given every file of a module, v0.2 adds each function's coupling:

- **Fan-out**: distinct callees, keyed by receiver (`self.touch()`, `Date.init()`, `free.max(_:_:)`, `?.append(_:)`), with implicit-member calls (`.alert(...)`) and chained calls (SwiftUI modifiers) counted separately.
- **Common coupling**: the module globals, statics and singletons it reads.
- **Parameter counts**: defaulted, variadic, `inout` and closure parameters, with closures found through module typealiases.
- **Type references**: each type name in its signature and body, resolved to a module type, a platform type (standard library, Foundation, Dispatch, XCTest) or an external one.

Names are resolved by swift-syntax's lexical lookup and a symbol table that merges every type with its extensions across files.

v0.3 adds a record for every type, merged with its extensions, and the module level:

- **Sizes**: members (NOM, split into instance and static), stored properties (NOA) with their facts, enum cases, conformances and protocol requirements.
- **WMC**: the summed cognitive complexity and decision count of a type's functions; for a protocol, of its default implementations.
- **Cohesion (LCOM4)**: the number of disconnected member groups, with the groups listed, attribute-free members set aside, and a reason whenever it is not defined.
- **Type coupling**: Ce split into protocols, SwiftUI views, namespace enums and concrete types, Ce of the nesting family, Ca within the module, protocol conformer counts, and the type graph's edges and cycles.
- **Module coupling** (`analyzePackage`): each module's imports within the scan, the modules importing it, re-exports, and instability.

```swift
import SwiftCodeMetrics
import SwiftParser

let tree = Parser.parse(source: source)
let analysis = SwiftCodeMetrics.functionMetrics(of: SourceFileInput(path: "File.swift", tree: tree), module: "MyModule")
for function in analysis.functions {
    print(function.key, function.complexity.cognitive, function.complexity.decisionCount)
}

// Coupling needs the whole module.
let module = SwiftCodeMetrics.analyzeModule(ModuleInput(name: "MyModule", files: inputs, isTest: false))
for function in module.functions {
    print(function.key, function.fanOut?.fanOut ?? 0, function.commonCoupling?.globals ?? [])
}
for type in module.types {
    print(type.key, type.sizes.nom, type.cohesion.lcom4 as Any, type.coupling.ceTotal)
}

// Module coupling needs every module of the scan.
let package = SwiftCodeMetrics.analyzePackage([module, otherModule])
```

The definitions, worked examples, API and milestones are in [Docs/Spec.md](Docs/Spec.md). Examples of what it does, which run as tests, are in [Specs/](Specs/README.md). What a tool can rely on, and where the numbers are known to be wrong, is in [Specs/OUTCOMES.md](Specs/OUTCOMES.md). The platform table is generated from the SDK by `swift run -c release PlatformTableGenerator`.

A command-line tool must ship `SwiftCodeMetrics_SwiftCodeMetrics.bundle`, from the build's products folder, beside its executable. Without it the analysis still runs, but most standard library and Foundation names count as external, and `version.platformTable` is `missing`.

Requires swift-syntax 603.0.2 (pinned exactly), Swift 6 language mode and macOS 14 or later.

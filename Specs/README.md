# Specs: what the library does, as examples that run

Each scenario gives some Swift code, and says exactly what the library answers about it. The scenarios run as tests, so they can't quietly become wrong.

**Looking for what a tool can rely on, and where the numbers are wrong?** [OUTCOMES.md](OUTCOMES.md) says that. The full definitions are in [Docs/Spec.md](../Docs/Spec.md).

**Status: run by `swift test`.** A feature file that doesn't parse fails the run, rather than being left out.

## Running them

```
swift test --filter '^SwiftCodeMetricsSpecs\.'
```

They need neither SwiftLint nor any other project. A scenario's test is named by its file, line and title. A failure shows the rows that were expected beside the ones that came back, and points at the line in the `.feature` file.

## Layout

```
Specs/
  README.md                this file
  OUTCOMES.md              what a tool can rely on, and what falls short
  STEPS.md                 the phrases and table columns that a scenario may use
  Features/
    complexity/            the three scores of a function, and the lines they come from
    coupling/              what functions, types and modules use
    types/                 how large a type is, and whether it is really two
    results/               missing numbers, versions, and code that doesn't compile
  SwiftCodeMetricsSpecs/   the test target that runs them, and the tests of these documents
```

[construct_table](Features/complexity/construct_table.feature) shows every row of the table in [section 3.2](../Docs/Spec.md#3-swift-cognitive-complexity) of the specification, except row 64. That row is `then`, an experiment in Swift that the parser doesn't read. [worked_examples](Features/complexity/worked_examples.feature) has the code and the scores of [section 6](../Docs/Spec.md#6-worked-examples-complexity).

Tests compare them with the specification:

- **The worked examples:** the code and the scores have to be the same.
- **The construct table:** every row has to be here. For most rows, the kind of cost and whether it nests what is inside it have to agree too. *Hybrid* and *fundamental* cost the same, so a change from one to the other isn't noticed. The other rows are listed with a reason in `ConstructTableTests`. If one of those changes in the specification, it has to be changed here by hand.

## Reading a feature

- A `Rule:` is one statement about what the library does, and the scenarios under it show it.
- A table lists everything there is, in order. An extra row in the result fails the scenario.
- `@wip` marks a scenario that isn't expected to pass yet. It says what **should** happen, and the comment above it says what happens today and links the issue. Once it passes, the test fails until the tag is taken off.
- `@undecided` marks a scenario that says what happens **today**, where nobody has decided what should. It runs like any other.

## Why a test target, and not a package of its own

The scenarios are read and run by [SwiftGherkin](https://github.com/Joseph-Cursio/SwiftGherkin), which has no dependencies. Only the test target here uses it. When another package depends on this one, Swift Package Manager leaves out what only our tests need, so that package doesn't fetch SwiftGherkin and has no entry for it in its `Package.resolved`. This was tried with a small package on 1 January 2027, with Swift 6.4.4.

A package of its own in `Specs/` would also keep it away from others, but a plain `swift test` wouldn't run the scenarios.

## What is left out

- **SwiftLint itself.** The scenarios say what SwiftLint's number should be. That SwiftLint agrees is checked by `SwiftLintParityTests`, which needs SwiftLint 0.65.1 and is skipped without it.
- **Finding the resource bundle.** The scenarios give the library an empty table of platform names, as it has when the bundle is missing. `PlatformTableLoaderTests` checks the search for it.
- **The order of ties, speed, and the exact keys of functions and types.** The first isn't a promise, and the other two have unit tests.
- **Some of what the README names:** how many types adopt a protocol, the facts about each stored property, and the count that takes a type and those nested in it as one. These have unit tests too.

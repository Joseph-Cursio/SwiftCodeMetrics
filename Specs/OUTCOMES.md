# Desired outcomes

What a tool can rely on when it uses SwiftCodeMetrics, the features that show it, and where its numbers are known to be wrong. **In code without mistakes, the scores for complexity are known to go wrong in one way: recursion is sometimes counted where there is none, or missed. The counts of what a type uses go wrong in more ways: some names lead to the wrong type, or to none.** One outcome has no features: adding the library to a tool and handing that tool on.

SwiftCodeMetrics is for people who write a tool that reports on Swift code, and who want numbers that they can explain. It is mainly for two tools. SwiftStats uses it. SwiftProjectLint is meant to, and on 1 January 2027 [it didn't yet](https://github.com/Joseph-Cursio/SwiftProjectLint/blob/ec9f54ebcee7e0c8ea52588f0c2eb78eb4090aeb/Package.swift), so for now there is nothing to compare between them.

A *feature* is a file of examples that [run as tests](README.md#reading-a-feature). Each is listed once, under the outcome it mainly serves. What falls short has one of these names:

- A **gap** is something the README promises that no scenario shows. It may work, and may have unit tests.
- A **mismatch** is something the docs promise that the library doesn't do.
- **Not met** is where the library does what its docs say, and that isn't enough.
- An **open question** is one that nobody has decided yet.

**How the gaps were found:** by going through the README, the specification and the open issues on 1 January 2027, and trying each claim on small made-up files. How often the faults happen in real code isn't known, as nobody has counted. This page is about `main`, which is ahead of the newest version, 0.3.2.

## What to work on next

The most serious first, as judged from this page on 1 January 2027. The order is a suggestion.

1. **The newest version has faults that are already fixed on `main`.** A tool built with 0.3.2 stops when it is copied without its resource bundle, and the README says that it carries on. 0.3.2 also links some types that don't use each other. SwiftStats uses that version. *A release, small: the code is there. The version names have to change with it.* [Issue 44](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/44), [outcome 9](#9-i-can-add-it-to-my-tool-and-hand-the-tool-to-others).
2. **A type can seem to use one that it has nothing to do with.** Code that follows Swift's own protocols and says `Element` is linked to the module's `Element`, if there is one. The person who reads the report has no sign of it. *Fix, for which the issue has a suggestion.* [Issue 14](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/14), [outcome 4](#4-i-can-see-what-a-function-or-type-depends-on).
3. **One missing brace can make a file's numbers wrong, and nothing says so.** *Decision first:* should the result say that a file couldn't be read as written? [Issue 43](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/43), [outcome 6](#6-when-a-number-cant-be-worked-out-im-told-why-and-dont-get-a-wrong-one).
4. **Nothing runs the tests on a pull request.** A change that makes a number wrong is found only if someone runs them by hand. *New work, small to start with: the scenarios need no other project.* [Issue 45](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/45), [outcome 7](#7-i-notice-when-a-new-release-counts-differently).

## 1. I get a number for how hard a function is to follow, and it fits Swift

- **Features:** [worked_examples](Features/complexity/worked_examples.feature) and [construct_table](Features/complexity/construct_table.feature).
- **Not met:** recursion is found by a function's name and labels only, as [the specification says](../Docs/Spec.md#34-recursion-detection).
  - A function that calls another one with the same name and labels gets a point for calling itself, as `process(_ x: Int)` does for `process(String(x))`.
  - A function that calls itself on another value, or through a second function, gets none.
- **Not met:** nobody has checked that people find the functions with a high number harder to follow. The rules for Swift are this library's own, on top of a published definition, and the specification still lists some of them [for the owner to confirm](../Docs/Spec.md#decisions-for-review).

## 2. I can show which lines a number comes from

- **Features:** [breakdown](Features/complexity/breakdown.feature).

## 3. My numbers agree with SwiftLint's, and I know where the other count differs and why

- **Features:** [decision_count_vs_swiftlint](Features/complexity/decision_count_vs_swiftlint.feature).
- **Evidence:** on 1 January 2027, SwiftLint 0.65.1 itself gave the same numbers for the 12,796 functions of SwiftStats and SwiftProjectLint that the tests compare. The README's [16,500](../README.md) also takes in a third project, which wasn't tried again.
- **Not met:** the agreement is with SwiftLint 0.65.1 only. The tests are skipped if another version is installed.

## 4. I can see what a function or type depends on

- **Features:** [fan_out](Features/coupling/fan_out.feature), [parameters](Features/coupling/parameters.feature), [shared_state](Features/coupling/shared_state.feature), [type_coupling](Features/coupling/type_coupling.feature) and [modules](Features/coupling/modules.feature).
  - Six scenarios in type_coupling and one in shared_state are unfinished. They show the mismatches that have an issue of their own, and two from issue 14.
- **Mismatches:** the README says that each type name is [resolved](../README.md). These aren't, or not to the right type:
  - `Element` and the like, which a type has from one of Swift's protocols, lead to [the module's type of that name](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/14).
  - In an extension of a nested type such as `Facts.Record`, a name leads to the type of that name [inside `Facts`](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/37), where Swift takes the module's.
  - In an expression, a nested type is taken for one around it if its name [starts with a small letter](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/39), as in `Odd.even.one`, or if it comes [after a later part in angle brackets](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/41), as in `Shop.Shelf<Int>.Item()`. Where a type is written, as for a property, both are right.
  - A type is missed if it is used only [through its static subscript](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/38), or only as [the default of an associated type](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/40).
  - A singleton written as `.shared` [isn't counted](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/14).
  - [Issue 32](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/32) has rarer ones, such as `(Item).Part.self`, which leads to `Item` and not to `Item.Part`. They have no scenario.
- **Not met:** a type that isn't written down isn't found, as in `let item = make()`. So a type may use more others than its number says. That follows from reading only the source.
- **Gaps:** how many types adopt a protocol, and the count that takes a type and those nested in it as one.

## 5. I can see when a type is really two types

- **Features:** [lcom4](Features/types/lcom4.feature) and [sizes](Features/types/sizes.feature).
- **Not met:** a type can seem to be two when it isn't. A call to something that a protocol's extension provides, or that is inherited from outside the module, doesn't join two groups, and what a macro adds isn't seen. [The specification](../Docs/Spec.md#93-lcom4-cohesion-as-connected-member-groups) lists these. Only the first was tried.
- **Gap:** the facts about each stored property.

## 6. When a number can't be worked out, I'm told why, and don't get a wrong one

- **Features:** [no_number](Features/results/no_number.feature).
- **Open question:** should the result say when a file [can't be read as written](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/43)? Today only a function says so, and only if the mistake is inside it. After one missing brace, a type was counted as part of the one before it, and no function was marked.

## 7. I notice when a new release counts differently

- **Features:** [versions](Features/results/versions.feature).
- **Mismatch:** the specification says that a definition's name changes [with any change that alters a value](../Docs/Spec.md#134-versions-and-provenance), and its list of changes says that it changes [with the next release](../Docs/Spec.md#changes-after-032). The library goes by the second. So `main` gives other numbers than 0.3.2 for some code [under the same names](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/44), and a tool that is built from `main` can't tell.
- **Not met:** remembering to change a name is up to whoever makes the release, and [nothing runs the tests](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/45) on a pull request.

## 8. I can use it without building the project that I measure

- **Features:** [without_building](Features/results/without_building.feature).

## 9. I can add it to my tool and hand the tool to others

- **Features:** none. The README's example was tried on 1 January 2027, and it works on `main`.
- **Mismatch:** the README says that without its resource bundle [the analysis still runs](../README.md). On `main` it does. A tool built with the newest version, 0.3.2, [stops](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/44) when it measures a module. Both were tried.
- **Not met:**
  - A tool can't use another version of swift-syntax than 603.0.2, because the library asks for exactly that one. With 602 or 604, Swift Package Manager refuses. This is on purpose, as another parser could change the numbers.
  - The README doesn't say how to add the package, or which version to ask for.

## Decided for now

These answers were suggested in [issue 42](https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/42), and the page goes by them until the owner says otherwise:

- The library is mainly for SwiftStats and SwiftProjectLint, so this page is short.
- SwiftProjectLint is still going to use it.

# Step vocabulary

The phrases that the features in `Features/` may use, and what each one means to a reader. Before you write a scenario, look here for a phrase that already says it. A test fails if a phrase or a column is missing here, or is here and isn't defined.

The definitions are in `SwiftCodeMetricsSpecs/MetricsSteps.swift` and the files beside it. They call only the library's public functions. A phrase is literal text with parameters: `{int}` is a whole number, `{word}` is anything up to a space, and `{string}` is text in quotes. It matches a step's whole text, whatever its keyword.

## Given

The code is parsed by swift-syntax. Code with a mistake in it fails the step, unless the phrase says that there is one.

| Phrase | Means |
|---|---|
| `the Swift file:` | The code under it is a file, `File.swift`, of the module `App`. |
| `the Swift file {string}:` | The same, with the file's name. Use it where a module has several files. |
| `the Swift file, which has a mistake in it:` | Code that can't be read as Swift as it stands. The step fails if it can. |
| `the module {word}, whose file is:` | A module of that name with one file. |
| `the test module {word}, whose file is:` | The same, for a module of tests. |
| `the option {word} is on` | One of the two options `decisionCountIgnoresTrivialSwitches` and `swiftLintIgnoresCaseStatements` of `ComplexityOptions`. Both are off otherwise. |
| `the code:` | A piece of code to put inside a function. A `…` in it stands for the place where other code can go, and is left empty otherwise. |

## When

| Phrase | Means |
|---|---|
| `the file is measured` | The file by itself: `functionMetrics(of:)`. This gives the scores, and nothing about what a function uses. |
| `the module is measured` | All the files together, as one module: `analyzeModule(_:)`. |
| `the module is measured without the table of platform names` | The same with an empty table, which is what the library uses when it can't find its resource bundle. |
| `the modules are measured together` | Each module, and then all of them: `analyzePackage(_:)`. |

## Then

A table lists everything there is, in order, so one row too many fails as well. Its first row names the columns, and you choose which to show. A `-` stands for no value, or an empty list.

| Phrase | Means |
|---|---|
| `the functions are:` | Every function that was measured, with a file's in the order of their place in it. |
| `the cognitive points of {string} are:` | Where the function's cognitive complexity comes from. |
| `the decision points of {string} are:` | Where its decision count comes from. |
| `the SwiftLint points of {string} are:` | Where its SwiftLint number comes from. |
| `the points of every function add up to its three scores` | For each function, the points for each of the three scores have that score as their sum. |
| `it costs {int} by itself` | The cognitive complexity of a function that holds only the code. |
| `it costs {int} inside a closure` | The same with a closure around the code. The closure itself costs nothing. |
| `an if in the place of … costs {int}` | How much an `if` adds when it is put where the `…` is: 2 if that place is nested, and 1 if it isn't. |
| `{string} calls:` | The different calls in the function, in the order of their first place. |
| `{string} names the types:` | Each type name in the function, in the order it is written. |
| `the types use each other as follows:` | Every edge between two types of the module. |
| `the circles of types are:` | Each circle on a row, with its types in alphabetical order. This table has no first row with names. |
| `there is no circle of types` | The list of circles is empty. |
| `the types are:` | Every type of the module. |
| `the groups in {string} are:` | The groups that the type's members fall into. |
| `the members of {string} in no group are:` | The members that were left out, and why. The columns are always `member` and `why`. |
| `the modules are:` | Every module. |
| `the result names the versions:` | All six versions in `MetricsVersion`, each on a row with its name. This table has no first row with names. |
| `the result gives the {word} as {string}` | One of those versions. |

## Columns

### Functions

| Column | Shows | In the library |
|---|---|---|
| `function` | its name | `name` |
| `cognitive` | cognitive complexity | `complexity.cognitive` |
| `decisions` | the decision count | `complexity.decisionCount` |
| `McCabe` | the decision count plus 1 | `complexity.mccabe` |
| `SwiftLint` | SwiftLint's number | `complexity.swiftLintCompatible` |
| `SwiftLint scores it` | whether SwiftLint itself gives this kind of function a number | `complexity.swiftLintScoresKind` |
| `has a mistake` | whether its code can't be read as written | `complexity.hasSyntaxErrors` |
| `coupling` | whether what it uses was worked out | `couplingStatus` |
| `fan-out` | how many different calls it makes | `fanOut.fanOut` |
| `on a context's type` | the calls that begin with a dot, counted apart | `fanOut.fanOutImplicitMember` |
| `on a call's result` | the calls on the result of a call, counted apart | `fanOut.fanOutChained` |
| `parameters` | all its parameters | `parameters.parameterCount` |
| `with a default` | those that a caller can leave out | `parameters.defaultedParameterCount` |
| `variadic` | those that take any number of values | `parameters.variadicParameterCount` |
| `inout` | those that it can change for the caller | `parameters.inoutParameterCount` |
| `closures` | those that are closures | `parameters.closureParameterCount` |
| `escaping` | the closures that it may keep | `parameters.escapingClosureParameterCount` |
| `globals` | the module's global variables and constants that it uses | `commonCoupling.globals` |
| `globals that can change` | the variables among them | `commonCoupling.mutableGlobals` |
| `statics` | the static properties that it uses | `commonCoupling.statics` |
| `statics that can change` | the variables among them | `commonCoupling.mutableStatics` |
| `singletons` | the singletons among them | `commonCoupling.singletons` |

### Points

| Column | Shows | In the library |
|---|---|---|
| `line` | the line in the file | `line` |
| `column` | the column | `column` |
| `what` | what costs something | `rule` |
| `points` | how much | `amount` |
| `for nesting` | how much of that is for nesting | `nesting` |

### Calls

| Column | Shows | In the library |
|---|---|---|
| `call` | the call, with what it is called on and its labels | `key` |
| `kind` | what it is called on | `receiver` |
| `places` | in how many places the function makes it | `siteCount` |

### Type names in a function

| Column | Shows | In the library |
|---|---|---|
| `name` | the name as written | `spelling` |
| `named in` | whether it is in the signature or the body | `edgeKind` |
| `belongs to` | the module, the platform, or something else | `bucket` |

### Edges between types

| Column | Shows | In the library |
|---|---|---|
| `from` | the type that uses the other | `source` |
| `to` | the type that is used | `target` |
| `which is` | what kind of type that is | `targetClass` |
| `named in` | every kind of place where it is named, in alphabetical order | `kinds` |

### Types

| Column | Shows | In the library |
|---|---|---|
| `type` | its name, with the types it is nested in | `key.path` |
| `kind` | a struct, a class and so on | `kind` |
| `members` | its functions, initialisers, subscripts and computed properties | `sizes.nom` |
| `instance` | those that belong to an instance | `sizes.instanceMembers` |
| `static` | those that belong to the type | `sizes.staticMembers` |
| `stored properties` | its stored properties | `sizes.noa` |
| `cases` | an enum's cases | `sizes.caseCount` |
| `conforms to` | the protocols that it names | `conformances` |
| `cognitive` | the sum of its functions' cognitive complexity | `wmc.cognitive` |
| `decisions` | the sum of their decision counts | `wmc.decisions` |
| `requirements` | what a protocol asks for, with its associated types | `protocolFacts.requirementCount` |
| `groups` | the number of groups its members fall into | `cohesion.lcom4` |
| `why not` | why there is no such number | `cohesion.nullReason` |
| `uses` | how many types of the module it uses | `coupling.ceTotal` |
| `used by` | how many types of the module use it | `coupling.caWithinModule` |
| `platform names` | how many names of the platform it uses | `coupling.platformNameCount` |
| `external names` | how many other names from outside the module it uses | `coupling.externalNameCount` |

### Groups of members

| Column | Shows | In the library |
|---|---|---|
| `members` | the members in the group | `members` |
| `stored properties` | the stored properties that they use | `attributes` |

### Modules

| Column | Shows | In the library |
|---|---|---|
| `module` | its name | `module` |
| `imports` | how many modules it imports | `ceAll` |
| `of the package` | how many of those were measured with it | `cePackage` |
| `with re-exports` | the same, and those that they pass on | `ceWithReexports` |
| `imported by` | how many of the modules import it, tests left out | `caDirect` |
| `or through a re-export` | the same, and those that get it from another module | `caWithReexports` |
| `by tests` | how many test modules import it | `caTests` |
| `instability` | `of the package`, divided by itself plus `imported by` | `instability` |

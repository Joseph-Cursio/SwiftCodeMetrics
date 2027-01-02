Feature: Why a number is missing

  Where a number would say nothing, the library gives none, and says why, so that nobody takes it for a 0. Where the
  numbers are there but were made with less than they need, the result should say that too.

  Rule: A type has a number of groups only if its members could fall into groups

    Scenario: Each type without groups says why
      Given the Swift file:
        """swift
        enum Level { case low }
        protocol Store {}
        extension String { func shout() {} }
        struct Tools { func run() {}; func stop() {} }
        struct Point { let x: Int; func show() -> Int { x } }
        struct Label {
            let text: String
            func one() -> Int { 1 }
            func two() -> Int { 2 }
        }
        struct Pair {
            let text: String
            func one() -> String { text }
            func two() -> String { text }
        }
        """
      When the module is measured
      Then the types are:
        | type   | groups | why not             |
        | Level  | -      | notApplicableKind   |
        | Store  | -      | notApplicableKind   |
        | String | -      | notApplicableKind   |
        | Tools  | -      | noStoredProperties  |
        | Point  | -      | fewerThanTwoMembers |
        | Label  | -      | noStateUse          |
        | Pair   | 1      | -                   |

  Rule: What a function uses is worked out only for a whole module

    Scenario: A file that is measured by itself gives scores, and says that the rest needs the module
      Given the Swift file:
        """swift
        func run() { if a { save() } }
        """
      When the file is measured
      Then the functions are:
        | function | cognitive | fan-out | parameters | coupling        |
        | run()    | 1         | -       | -          | needsModulePass |

    Scenario: The same file, measured as a module
      Given the Swift file:
        """swift
        func run() { if a { save() } }
        """
      When the module is measured
      Then the functions are:
        | function | cognitive | fan-out | parameters | coupling |
        | run()    | 1         | 1       | 0          | computed |

  Rule: Without the table of platform names, names of the platform count as external, and the result says so

    The table is in a folder of its own, `SwiftCodeMetrics_SwiftCodeMetrics.bundle`, which a command-line tool has to
    ship beside its program. These scenarios give the library an empty table, which is what it uses when the folder is
    missing. Finding the folder has unit tests.

    Scenario: With the table, Date belongs to the platform
      Given the Swift file:
        """swift
        import Foundation
        struct Shop { var opened: Date }
        """
      When the module is measured
      Then the types are:
        | type | platform names | external names |
        | Shop | 1              | 0              |

    Scenario: Without the table, Date is an external name, and the version of the table is "missing"
      Given the Swift file:
        """swift
        import Foundation
        struct Shop { var opened: Date }
        """
      When the module is measured without the table of platform names
      Then the types are:
        | type | platform names | external names |
        | Shop | 0              | 1              |
      And the result gives the platformTable as "missing"

  Rule: A function that can't be read as written says so

    Scenario: Only the function with the mistake is marked
      Given the Swift file, which has a mistake in it:
        """swift
        func broken() {
            if a { let b = }
        }
        func whole() {
            if a {}
        }
        """
      When the file is measured
      Then the functions are:
        | function | cognitive | has a mistake |
        | broken() | 1         | yes           |
        | whole()  | 1         | no            |

    # The brace that closes the `if` is missing. So `close()` is read as a function inside `open()`, and `Till` as a type
    # inside `Shop`, which makes the numbers wrong. Nothing in the result says so, because the brace is missed only at
    # the end of the file, outside every function. Should the result also say when a file has a mistake?
    # https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/43
    @undecided
    Scenario: A missing brace gives wrong numbers, and no function is marked
      Given the Swift file, which has a mistake in it:
        """swift
        struct Shop {
            func open() {
                if a {
                    run()
            }
            func close() {}
        }
        struct Till {}
        """
      When the module is measured
      Then the functions are:
        | function | has a mistake |
        | open()   | no            |
        | close()  | no            |
      And the types are:
        | type      | members |
        | Shop      | 1       |
        | Shop.Till | 0       |

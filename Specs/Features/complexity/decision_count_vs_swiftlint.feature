Feature: How the decision count differs from SwiftLint's number

  The library counts branches in two ways. SwiftLint's number is the one that SwiftLint 0.65.1 gives for its rule
  `cyclomatic_complexity`, so that a tool can be compared with it. The decision count says at how many places the
  running function can go two ways, which SwiftLint's number sometimes misses and sometimes overstates. McCabe's number
  is the decision count plus 1.

  The rules below are the differences that section 4.4 of the specification, Docs/Spec.md, lists.

  Rule: The two agree on a plain if, guard, loop or catch

    Scenario: An if, an else if, a guard, each kind of loop and a catch count 1 in both, and an else counts nothing
      Given the Swift file:
        """swift
        func branches() { if a {} else if b {} else {} }
        func leaves() { guard a else { return } }
        func loops() { for a in list {}; while a {}; repeat {} while a }
        func handles() { do { try run() } catch {} }
        func nothing() { run() }
        """
      When the file is measured
      Then the functions are:
        | function   | decisions | McCabe | SwiftLint |
        | branches() | 2         | 3      | 2         |
        | leaves()   | 1         | 2      | 1         |
        | loops()    | 3         | 4      | 3         |
        | handles()  | 1         | 2      | 1         |
        | nothing()  | 0         | 1      | 0         |

    Scenario: What is in a closure counts in both for the function around it
      Given the Swift file:
        """swift
        func each() { list.forEach { a in if a {} } }
        """
      When the file is measured
      Then the functions are:
        | function | decisions | SwiftLint |
        | each()   | 1         | 1         |

  Rule: Operators that may skip their right side are decisions, and SwiftLint doesn't count them

    Scenario: && and ||, a ?? and a ternary are a decision each
      Given the Swift file:
        """swift
        func logic() -> Bool { a && b || c }
        func fallback() -> Int { a ?? b }
        func choice() -> Int { a ? 1 : 2 }
        func sum() -> Int { a + b }
        """
      When the file is measured
      Then the functions are:
        | function   | decisions | SwiftLint |
        | logic()    | 2         | 0         |
        | fallback() | 1         | 0         |
        | choice()   | 1         | 0         |
        | sum()      | 0         | 0         |

  Rule: Each condition after the first is a decision, and SwiftLint doesn't count it

    Scenario: A list of three conditions is three decisions, and 1 for SwiftLint
      Given the Swift file:
        """swift
        func one() { if a {} }
        func three() { if a, let b, c > 1 {} }
        """
      When the file is measured
      Then the functions are:
        | function | decisions | SwiftLint |
        | one()    | 1         | 1         |
        | three()  | 3         | 1         |

  Rule: A switch is one decision fewer than its cases, and SwiftLint counts them all

    Scenario: A switch with three cases is two decisions, and 3 for SwiftLint
      Given the Swift file:
        """swift
        func pick() {
            switch a {
            case 1: run()
            case 2, 3: run()
            default: run()
            }
        }
        """
      When the file is measured
      Then the functions are:
        | function | decisions | SwiftLint |
        | pick()   | 2         | 3         |

  Rule: A where is a decision, and SwiftLint doesn't count it

    Scenario: A where on a case, a loop or a catch is one decision more
      Given the Swift file:
        """swift
        func onCase() { switch a { case 1 where b: run(); default: run() } }
        func onLoop() { for a in list where b {} }
        func onCatch() { do { try run() } catch let error where b {} }
        """
      When the file is measured
      Then the functions are:
        | function  | decisions | SwiftLint |
        | onCase()  | 2         | 2         |
        | onLoop()  | 2         | 1         |
        | onCatch() | 2         | 1         |

  Rule: A loop's pattern is a decision if it can skip an element, and SwiftLint doesn't count it

    Scenario: A pattern that leaves out nil is a decision, and one that only takes a pair apart isn't
      Given the Swift file:
        """swift
        func some() { for case let a? in list {} }
        func pairs() { for case let (a, _) in list {} }
        """
      When the file is measured
      Then the functions are:
        | function | decisions | SwiftLint |
        | some()   | 2         | 1         |
        | pairs()  | 1         | 1         |

  Rule: A case that only falls through isn't a decision, and SwiftLint takes off 1 for every fallthrough

    Scenario: A fallthrough after other code makes SwiftLint's number smaller, but not the decision count
      Given the Swift file:
        """swift
        func only() { switch a { case 1: fallthrough; case 2: run(); default: run() } }
        func after() { switch a { case 1: run(); fallthrough; case 2: run(); default: run() } }
        """
      When the file is measured
      Then the functions are:
        | function | decisions | SwiftLint |
        | only()   | 1         | 2         |
        | after()  | 2         | 2         |

  Rule: Of an #if, only the half with the most decisions counts, and SwiftLint adds up all of them

    Scenario: An #if with two decisions in one half and one in the other is two decisions, and 3 for SwiftLint
      Given the Swift file:
        """swift
        func configured() {
            #if DEBUG
            if a {}
            #else
            if a {}
            if b {}
            #endif
        }
        """
      When the file is measured
      Then the functions are:
        | function     | decisions | SwiftLint |
        | configured() | 2         | 3         |

  Rule: SwiftLint looks only at functions and initialisers, and the result says which those are

    Scenario: A getter has both numbers, though SwiftLint itself gives it none
      Given the Swift file:
        """swift
        struct Box {
            init() { if a {} }
            func run() { if a {} }
            var value: Int { if a { 1 } else { 2 } }
            deinit { if a {} }
        }
        """
      When the file is measured
      Then the functions are:
        | function  | decisions | SwiftLint | SwiftLint scores it |
        | init()    | 1         | 1         | yes                 |
        | run()     | 1         | 1         | yes                 |
        | value.get | 1         | 1         | no                  |
        | deinit    | 1         | 1         | no                  |

  Rule: SwiftLint counts the getters inside a function for that function too

    Scenario: A getter declared in a function counts for the function in SwiftLint's number only
      Given the Swift file:
        """swift
        func outer() {
            var value: Int { if a { 1 } else { 2 } }
            func nested() { if a {} }
        }
        """
      When the file is measured
      Then the functions are:
        | function  | decisions | SwiftLint |
        | outer()   | 0         | 1         |
        | value.get | 1         | 1         |
        | nested()  | 1         | 1         |

  Rule: Each number has an option that makes a switch cheap, and it leaves the other number alone

    Scenario: A switch that only looks up a value can count as one decision
      Given the Swift file:
        """swift
        func name() -> String {
            switch a {
            case 1: "one"
            case 2: "two"
            default: "many"
            }
        }
        """
      And the option decisionCountIgnoresTrivialSwitches is on
      When the file is measured
      Then the functions are:
        | function | decisions | SwiftLint |
        | name()   | 1         | 3         |

    Scenario: SwiftLint's own option ignores_case_statements leaves every case out
      Given the Swift file:
        """swift
        func name() -> String {
            switch a {
            case 1: "one"
            case 2: "two"
            default: "many"
            }
        }
        """
      And the option swiftLintIgnoresCaseStatements is on
      When the file is measured
      Then the functions are:
        | function | decisions | SwiftLint |
        | name()   | 2         | 0         |

Feature: Which lines a score comes from

  A person who is told that a function scores 7 will ask why. So each score comes with a list of points: the line and
  the column of the code that costs something, what it is, and how much it costs. Cognitive points also say how much of
  the cost is for nesting.

  Rule: Every point names its line, its column and what it is

    Scenario: The points of a loop with an if in it
      Given the Swift file:
        """swift
        func find() {
            for a in list {
                if a, b {}
            }
        }
        """
      When the file is measured
      Then the cognitive points of "find()" are:
        | line | column | what          | points | for nesting |
        | 2    | 5      | loop          | 1      | 0           |
        | 3    | 9      | ifStatement   | 2      | 1           |
        | 3    | 13     | conditionList | 1      | 0           |
      And the decision points of "find()" are:
        | line | column | what             | points |
        | 2    | 5      | loop             | 1      |
        | 3    | 9      | ifStatement      | 1      |
        | 3    | 13     | conditionElement | 1      |
      And the SwiftLint points of "find()" are:
        | line | column | what        | points |
        | 2    | 5      | loop        | 1      |
        | 3    | 9      | ifStatement | 1      |

    Scenario: The lines are those of the file, not of the function
      Given the Swift file:
        """swift
        // A comment.
        struct Box {
            func run() {}

            func find() { if a {} }
        }
        """
      When the file is measured
      Then the cognitive points of "find()" are:
        | line | column | what        | points |
        | 5    | 19     | ifStatement | 1      |

  Rule: The points add up to the score

    Scenario: In a file with a bit of everything, the points of each function add up to each of its scores
      Given the Swift file:
        """swift
        func everything() {
            outer: for a in list where a > 1 {
                switch a {
                case 1: run(); fallthrough
                case 2 where b: break outer
                default: run()
                }
            }
            guard a, b || c else { return }
            #if DEBUG
            if a {}
            #else
            if a {} else if b {} else {}
            #endif
            everything()
        }
        var value: Int { a ?? (b ? 1 : 2) }
        """
      When the file is measured
      Then the functions are:
        | function     | cognitive | decisions | SwiftLint |
        | everything() | 17        | 10        | 7         |
        | value.get    | 1         | 2         | 0         |
      And the points of every function add up to its three scores

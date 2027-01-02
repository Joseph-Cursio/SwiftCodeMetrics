Feature: What each piece of Swift adds to cognitive complexity

  This is a table to look things up in. Its rows, and their numbers, are those of the construct table in section 3.2 of
  the specification, Docs/Spec.md, which gives the reason for each. A test fails if a row of that table isn't here, and
  for most rows also if the table gives it another kind of cost.

  Each piece of code is measured by itself, and again inside a closure, which costs nothing but is one level of nesting.
  Where `…` stands for the code inside, an `if` is put there. An `if` costs 1 where nothing is around it, and 2 where
  something is. Whole functions are in worked_examples.feature.

  Rule: A branch or a loop costs 1, and 1 more for each level around it, and nests what is inside it

    Scenario Outline: Row <row>: <construct> costs <alone>, and <nested> inside a closure, and nests what is in it
      Given the code:
        """swift
        <code>
        """
      Then it costs <alone> by itself
      And it costs <nested> inside a closure
      And an if in the place of … costs 2

      Examples:
        | row | construct           | code                                | alone | nested |
        | 12  | an if               | if a { … }                          | 1     | 2      |
        | 21  | a switch            | switch a { default: run(); … }      | 1     | 2      |
        | 29  | a for loop          | for a in list { … }                 | 1     | 2      |
        | 29  | a for try await     | for try await a in list { … }       | 1     | 2      |
        | 32  | a while             | while a { … }                       | 1     | 2      |
        | 33  | a repeat            | repeat { … } while a                | 1     | 2      |
        | 36  | a catch             | do { try run() } catch { … }        | 1     | 2      |
        | 59  | an #if              | #if DEBUG\n…\n#endif                | 1     | 2      |
        | 68  | a loop without end  | while true { … }                    | 1     | 2      |

    Scenario Outline: Row <row>: <construct> costs <alone>, and <nested> inside a closure
      Given the code:
        """swift
        <code>
        """
      Then it costs <alone> by itself
      And it costs <nested> inside a closure

      Examples:
        | row | construct                       | code                        | alone | nested |
        | 27  | a ternary                       | let b = a ? 1 : 2           | 1     | 2      |
        | 28  | a ternary inside another's else | let b = a ? 1 : c ? 2 : 3   | 3     | 5      |
        | 59  | an #if around a call in a chain | list\n#if DEBUG\n.log()\n#endif | 1 | 2      |

  Rule: An else costs 1 wherever it is, and nests what is inside it

    # Each row costs 1 more than the branch before the else does by itself.
    Scenario Outline: Row <row>: <construct> makes it <alone>, and <nested> inside a closure
      Given the code:
        """swift
        <code>
        """
      Then it costs <alone> by itself
      And it costs <nested> inside a closure
      And an if in the place of … costs 2

      Examples:
        | row | construct                        | code                                | alone | nested |
        | 13  | an else, where the if is a value | let b = if a { 1 } else { … }       | 2     | 3      |
        | 14  | an else if                       | if a {} else if b { … }             | 2     | 3      |
        | 15  | an else                          | if a {} else { … }                  | 2     | 3      |
        | 60  | an #else                         | #if DEBUG\n#else\n…\n#endif         | 2     | 3      |
        | 60  | an #elseif                       | #if DEBUG\n#elseif TEST\n…\n#endif  | 2     | 3      |

  Rule: A guard costs 1 wherever it is, and nests only what is in its else

    Scenario: Row 16: a guard costs 1, also inside a closure, and nests what is in its else
      Given the code:
        """swift
        guard a else {
            …
            return
        }
        """
      Then it costs 1 by itself
      And it costs 1 inside a closure
      And an if in the place of … costs 2

    Scenario: Row 16: the code after a guard isn't nested
      Given the code:
        """swift
        guard a else { return }
        …
        """
      Then it costs 1 by itself
      And an if in the place of … costs 1

  Rule: Closures and defer cost nothing, but nest what is inside them

    Scenario Outline: Row <row>: <construct> costs nothing, and nests what is in it
      Given the code:
        """swift
        <code>
        """
      Then it costs 0 by itself
      And it costs 0 inside a closure
      And an if in the place of … costs 2

      Examples:
        | row | construct            | code                    |
        | 4   | a closure            | run { … }               |
        | 4   | a closure in a value | let b = { … }           |
        | 5   | a Task               | Task { … }              |
        | 8   | a defer              | defer { … }             |
        | 10  | a container view     | VStack { … }            |
        | 11  | a forEach            | list.forEach { _ in … } |

  Rule: An operator, a list of conditions or a jump costs 1 wherever it is

    Scenario Outline: Row <row>: <construct> makes it <alone>, and <nested> inside a closure
      Given the code:
        """swift
        <code>
        """
      Then it costs <alone> by itself
      And it costs <nested> inside a closure

      Examples: With nothing else that costs anything
        | row | construct                         | code                    | alone | nested |
        | 49  | a run of &&                       | let d = a && b && c     | 1     | 1      |
        | 49  | a change from && to \|\|          | let d = a && b \|\| c   | 2     | 2      |
        | 50  | a run that goes on in parentheses | let d = a && (b && c)   | 1     | 1      |
        | 51  | a run after a !                   | let d = a && !(b && c)  | 2     | 2      |
        | 52  | a run that goes on after a ??     | let d = a && b ?? c && e | 1    | 1      |
        | 58  | an = between two runs             | a && b = c && d         | 2     | 2      |

      Examples: In an if or a loop, which costs 1 by itself and 2 inside a closure
        | row | construct                    | code                                   | alone | nested |
        | 17  | a list of two conditions     | if a, b {}                             | 2     | 3      |
        | 17  | a list of three              | if a, b, c {}                          | 2     | 3      |
        | 20  | #available beside another    | if #available(macOS 26, *), a {}       | 2     | 3      |
        | 24  | && in the where of a case    | switch a { case 1 where b && c: run(); default: run() } | 2 | 3 |
        | 25  | a fallthrough after code     | switch a { case 1: run(); fallthrough; default: run() } | 2 | 3 |
        | 31  | && in the where of a loop    | for a in list where b && c {}          | 2     | 3      |
        | 38  | && in the where of a catch   | do { try run() } catch let e where b && c {} | 2 | 3    |
        | 45  | a break out of a named loop  | outer: for a in list { break outer }   | 2     | 3      |
        | 45  | a continue of a named loop   | outer: for a in list { continue outer } | 2    | 3      |

  Rule: Some things add nothing to the branch or loop they are part of

    Scenario Outline: Row <row>: <construct> adds nothing to the 1 of its branch or loop
      Given the code:
        """swift
        <code>
        """
      Then it costs 1 by itself
      And it costs 2 inside a closure

      Examples:
        | row | construct                      | code                                                     |
        | 18  | a value that may be missing    | if let a {}                                              |
        | 19  | a pattern in an if             | if case .some = a {}                                     |
        | 20  | #available by itself           | if #available(macOS 26, *) {}                            |
        | 22  | another case                   | switch a { case 1: run(); case 2: run(); default: run() } |
        | 23  | a case with two patterns       | switch a { case 1, 2: run(); default: run() }            |
        | 24  | a where on a case              | switch a { case 1 where b: run(); default: run() }       |
        | 26  | a fallthrough by itself        | switch a { case 1: fallthrough; default: run() }         |
        | 30  | a pattern in a loop            | for case let a? in list {}                               |
        | 31  | a where on a loop              | for a in list where b {}                                 |
        | 37  | a second pattern in a catch    | do { try run() } catch is A, is B {}                     |
        | 38  | a where on a catch             | do { try run() } catch let e where b {}                  |
        | 44  | a plain break                  | for a in list { break }                                  |
        | 44  | a plain continue               | for a in list { continue }                               |
        | 46  | a loop's name                  | outer: for a in list {}                                  |
        | 54  | a pattern with a ?             | if case let b? = a {}                                    |
        | 61  | && in the condition of an #if  | #if os(iOS) && DEBUG\n#endif                             |

  Rule: What isn't a branch, a loop or a jump costs nothing

    Scenario Outline: Row <row>: <construct> costs nothing
      Given the code:
        """swift
        <code>
        """
      Then it costs 0 by itself
      And it costs 0 inside a closure

      Examples:
        | row | construct                   | code                                          |
        | 6   | an async let                | async let b = run()                           |
        | 7   | an await                    | await run()                                   |
        | 34  | a repeat each               | print(repeat each a)                          |
        | 35  | a do                        | do { run() }                                  |
        | 39  | a try                       | try run()                                     |
        | 40  | a try?                      | let b = try? run()                            |
        | 41  | a try!                      | try! run()                                    |
        | 42  | a throw                     | throw a                                       |
        | 43  | a return                    | return a                                      |
        | 48  | a consume                   | let b = consume a                             |
        | 52  | a ??                        | let c = a ?? b                                |
        | 53  | a chain with ?              | a?.b?.run()                                   |
        | 55  | a cast, a test and a !      | let b = a as? B; let c = a is C; let d = a!   |
        | 56  | a key path with a ?         | let b = \\A.b?.c                              |
        | 57  | a comparison and a sum      | let d = a < b + c                             |
        | 62  | a macro                     | #log(a)                                       |

    Scenario: Row 62: what is passed to a macro costs the same as elsewhere
      Given the code:
        """swift
        #expect(a && b)
        """
      Then it costs 1 by itself
      And it costs 1 inside a closure

  Rule: A function costs nothing for being there, and starts without nesting

    Scenario: Rows 1 and 63: an empty function costs nothing, whatever its attributes
      Given the Swift file:
        """swift
        func one() {}
        @MainActor func two() {}
        """
      When the file is measured
      Then the functions are:
        | function | cognitive |
        | one()    | 0         |
        | two()    | 0         |

    Scenario: Rows 2 and 3: functions and types declared in a function have scores of their own
      Given the Swift file:
        """swift
        func outer() {
            func nested() { if a {} }
            struct Local {
                func run() { if a {} }
            }
            var value: Int {
                if a { return 1 }
                return 0
            }
        }
        """
      When the file is measured
      Then the functions are:
        | function  | cognitive |
        | outer()   | 0         |
        | nested()  | 1         |
        | run()     | 1         |
        | value.get | 1         |

    Scenario: Row 9: an if in a function that builds a view costs what it does elsewhere
      Given the Swift file:
        """swift
        @ViewBuilder func label() -> some View {
            if a { Text("A") } else { Text("B") }
        }
        """
      When the file is measured
      Then the functions are:
        | function | cognitive |
        | label()  | 2         |

    Scenario: Row 47: a yield costs nothing
      Given the Swift file:
        """swift
        struct Box {
            var value: Int {
                _read { yield stored }
            }
        }
        """
      When the file is measured
      Then the functions are:
        | function    | cognitive |
        | value._read | 0         |

  Rule: A function that calls itself costs 1 for it, if the call is on nothing or on self

    Scenario: Row 65: a function that calls itself costs 1, however often it does
      Given the Swift file:
        """swift
        struct Node {
            func once(of node: Node) -> Int { once(of: node) }
            func twice(of node: Node) -> Int { self.twice(of: node) + twice(of: node) }
        }
        """
      When the file is measured
      Then the functions are:
        | function   | cognitive |
        | once(of:)  | 1         |
        | twice(of:) | 1         |

    # It may be another function of the same name, which only the compiler could tell. The result lists the call with 0
    # points, so that a tool can mention it.
    Scenario: Row 66: a call on another value may be recursion, and costs nothing
      Given the Swift file:
        """swift
        func depth(of node: Node) -> Int {
            node.left.depth(of: node)
        }
        """
      When the file is measured
      Then the functions are:
        | function   | cognitive |
        | depth(of:) | 0         |
      And the cognitive points of "depth(of:)" are:
        | line | what              | points |
        | 2    | possibleRecursion | 0      |

    Scenario: Row 67: an initialiser that calls another one costs nothing
      Given the Swift file:
        """swift
        struct Box {
            init() { self.init(size: 1) }
            init(size: Int) {}
        }
        """
      When the file is measured
      Then the functions are:
        | function    | cognitive |
        | init()      | 0         |
        | init(size:) | 0         |

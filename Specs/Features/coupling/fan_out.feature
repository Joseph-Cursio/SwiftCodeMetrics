Feature: What a function calls

  A function that calls many different things is harder to change, and harder to test by itself. Fan-out is the number
  of different calls in it. A call is written with what it is called on, its name and its labels: `self.touch()`,
  `Date.init()`, `free.max(_:_:)` for a function that belongs to no type, and `?.append(_:)` for a call on a value
  whose type the library can't see, as it reads only the source.

  It needs all the files of a module, because what a name means may be written in another file.

  Rule: The same call counts once, and the result says in how many places it is

    Scenario: Two calls of the same function are one, and another label makes another call
      Given the Swift file:
        """swift
        struct Box {
            func run() {
                add(1)
                add(2)
                add(all: [3])
            }
            func add(_ item: Int) {}
            func add(all items: [Int]) {}
        }
        """
      When the module is measured
      Then the functions are:
        | function  | fan-out |
        | run()     | 2       |
        | add(_:)   | 0       |
        | add(all:) | 0       |
      And "run()" calls:
        | call           | kind | places |
        | self.add(_:)   | self | 2      |
        | self.add(all:) | self | 1      |

  Rule: A call says what it is called on, as far as the source tells

    Scenario: A function that makes one call of each kind
      Given the Swift file:
        """swift
        class Base {
            func start() {}
        }
        class Box: Base {
            func run() {
                super.start()
                save()
                Box.make()
                Date()
                helper()
                max(1, 2)
                unknown()
                items.append(1)
            }
            func save() {}
            static func make() {}
        }
        func helper() {}
        """
      When the module is measured
      Then "run()" calls:
        | call               | kind     | places |
        | super.start()      | super    | 1      |
        | self.save()        | self     | 1      |
        | Box.make()         | type     | 1      |
        | Date.init()        | type     | 1      |
        | free.helper()      | free     | 1      |
        | free.max(_:_:)     | free     | 1      |
        | implicit.unknown() | implicit | 1      |
        | ?.append(_:)       | unknown  | 1      |

    Scenario: A method in another file's extension is known to belong to the type
      Given the Swift file "Box.swift":
        """swift
        struct Box {
            func run() { save() }
        }
        """
      And the Swift file "Box+Saving.swift":
        """swift
        extension Box {
            func save() {}
        }
        """
      When the module is measured
      Then "run()" calls:
        | call        | kind | places |
        | self.save() | self | 1      |

    Scenario: Without that file, the same call belongs to nothing that is known
      Given the Swift file "Box.swift":
        """swift
        struct Box {
            func run() { save() }
        }
        """
      When the module is measured
      Then "run()" calls:
        | call            | kind     | places |
        | implicit.save() | implicit | 1      |

  Rule: Calls on the result of a call, and calls that begin with a dot, are counted apart

    # In SwiftUI code nearly every call is one of these, and they would hide the rest.
    Scenario: The modifiers of a view don't count as fan-out
      Given the Swift file:
        """swift
        struct Title {
            func body() -> some View {
                Text("Hello").bold().padding(.all)
            }
            func price() -> String {
                amount.formatted(.currency(code: "EUR"))
            }
        }
        """
      When the module is measured
      Then the functions are:
        | function | fan-out | on a context's type | on a call's result |
        | body()   | 1       | 0                   | 2                  |
        | price()  | 1       | 1                   | 0                  |
      And "body()" calls:
        | call             | kind  | places |
        | Text.init(_:)    | type  | 1      |
        | chain.bold()     | chain | 1      |
        | chain.padding(_:) | chain | 1     |
      And "price()" calls:
        | call               | kind           | places |
        | ?.formatted(_:)    | unknown        | 1      |
        | ..currency(code:)  | implicitMember | 1      |

  Rule: Calls that tell nothing about the design are left out

    Scenario: A call of print, of an operator or of a function's own parameter isn't counted
      Given the Swift file:
        """swift
        func run(_ action: () -> Void) {
            print(1 + 2)
            action()
            save()
        }
        func save() {}
        """
      When the module is measured
      Then "run(_:)" calls:
        | call        | kind | places |
        | free.save() | free | 1      |

    Scenario: A print that the module declares itself is counted
      Given the Swift file:
        """swift
        func run() { print("Hello") }
        func print(_ text: String) {}
        """
      When the module is measured
      Then "run()" calls:
        | call          | kind | places |
        | free.print(_:) | free | 1     |

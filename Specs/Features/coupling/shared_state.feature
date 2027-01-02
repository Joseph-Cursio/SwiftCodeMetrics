Feature: Which shared state a function uses

  A function that reads a global variable, a static property or a singleton depends on something that its parameters
  don't show, and another part of the program may change it. The result names each of these. A singleton is a stored
  `static` property of a class or an actor that holds an instance of it.

  Rule: The result names the globals, the statics and the singletons, and says which of them can change

    Scenario: A function that uses each of them
      Given the Swift file:
        """swift
        var count = 0
        let limit = 30
        final class Client {
            static let shared = Client()
            static var verbose = false
        }
        func load(name: String) {
            count += limit
            if Client.verbose { Client.shared.send(name) }
        }
        """
      When the module is measured
      Then the functions are:
        | function    | globals      | globals that can change | statics                       | statics that can change | singletons    |
        | load(name:) | count, limit | count                   | Client.shared, Client.verbose | Client.verbose          | Client.shared |

    Scenario: A local variable with the name of a global isn't the global
      Given the Swift file:
        """swift
        var count = 0
        func local() { let count = 1; use(count) }
        func global() { use(count) }
        """
      When the module is measured
      Then the functions are:
        | function | globals |
        | local()  | -       |
        | global() | count   |

  Rule: A case of an enum isn't shared state

    Scenario: A static property of an enum is named, and its case isn't
      Given the Swift file:
        """swift
        enum Level {
            case low
            static let usual = 1
        }
        func run() { use(Level.low); use(Level.usual) }
        """
      When the module is measured
      Then the functions are:
        | function | statics     |
        | run()    | Level.usual |

  Rule: A singleton counts however it is reached

    Scenario: A singleton that is written with its type is named
      Given the Swift file:
        """swift
        final class Client {
            static let shared = Client()
        }
        func run() { let client: Client = Client.shared }
        """
      When the module is measured
      Then the functions are:
        | function | singletons    |
        | run()    | Client.shared |

    # Today nothing is named: the library doesn't look for the type that `.shared` belongs to.
    # https://github.com/Joseph-Cursio/SwiftCodeMetrics/issues/14
    @wip
    Scenario: A singleton that is written as .shared is named
      Given the Swift file:
        """swift
        final class Client {
            static let shared = Client()
        }
        func run() { let client: Client = .shared }
        """
      When the module is measured
      Then the functions are:
        | function | singletons    |
        | run()    | Client.shared |

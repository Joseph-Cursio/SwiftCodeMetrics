Feature: Measuring code that doesn't compile

  The library reads only the source. So it can measure code that isn't finished, code whose packages can't be fetched
  any more, or an old commit that today's compiler refuses. What it does with code that can't even be read as Swift is in
  no_number.feature.

  Rule: Code with errors that only a compiler would find is measured like any other

    Scenario: A function that uses names nobody declared, and returns the wrong type
      Given the Swift file:
        """swift
        import NoSuchModule
        struct Shop: NoSuchProtocol {
            var items: [NoSuchType]
            func count() -> Int {
                if nothing.isOpen { return "many" }
                return items.size()
            }
        }
        """
      When the module is measured
      Then the functions are:
        | function | cognitive | decisions | SwiftLint | fan-out | has a mistake |
        | count()  | 1         | 1         | 1         | 1       | no            |
      And the types are:
        | type | members | stored properties |
        | Shop | 1       | 1                 |

  Rule: Every half of an #if is measured, also the ones that this machine can't build

    Scenario: Code for Windows is measured on a Mac
      Given the Swift file:
        """swift
        #if os(Windows)
        func open() { if a {} }
        #else
        func close() {}
        #endif
        """
      When the file is measured
      Then the functions are:
        | function | cognitive |
        | open()   | 1         |
        | close()  | 0         |
